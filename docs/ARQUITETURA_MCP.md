# Arquitetura v2 — Carteira Educada AI-First via MCP

> Versão 1 · 2026-12-17 · Referência técnica oficial da transição para **MCP + Cloud Firestore (somente leitura no app)**.

---

## 1. Visão Geral e Fluxo Ponta a Ponta

O **Carteira Educada v2** separa radicalmente **entrada/edição de dados** e **visualização**:

```text
┌─────────────────────────────────────┐
│  ChatGPT / Claude / Gemini (Usuário)│
└──────────────────┬──────────────────┘
                   │ HTTPS + OAuth 2.1 (MCP Streamable HTTP)
                   ▼
┌─────────────────────────────────────┐
│   mcp-server/ (Functions v2 / Run)  │
│  • Auth OAuth 2.1 ⇄ Firebase Auth   │
│  • Tools + Prompts (entrevista,     │
│    faturas, extratos, Open Finance) │
│  • Mutation Engine + Undo Cascata   │
└──────────────────┬──────────────────┘
                   │ Firebase Admin SDK (transacional)
                   ▼
┌─────────────────────────────────────┐
│           Cloud Firestore           │
│  • Rules: financeiro 100% read-only │
│  • Único write cliente: preferences │
└──────────┬───────────────▲──────────┘
           │ snapshots()   │ undoMutation (Cloud Function)
           ▼               │
┌─────────────────────────────────────┐
│       App Flutter (Android/iOS)     │
│  • Leitura em tempo real + offline  │
│  • Múltiplas interfaces e paletas   │
│  • Histórico da IA + Desfazer       │
└─────────────────────────────────────┘
```

### Princípios arquiteturais

1. **App 100% somente leitura nos dados financeiros:** não existem formulários de criação/edição manual de contas, cartões, lançamentos ou investimentos no aplicativo. Toda entrada nasce da conversa com a IA via **MCP**.
2. **Únicas mutações iniciadas pelo app:**
   - **Desfazer (Undo) ordenado em cascata** no **Histórico da IA**, executado via Cloud Function autenticada (`undoMutation`).
   - **Preferências visuais do app** (`users/{uid}/preferences/ui`): tema, paleta de cores, modo de interface e densidade.
3. **Open Finance sem agregador próprio:** o Carteira Educada **não** contrata nem acessa Open Finance diretamente. O MCP orienta a IA/usuário a:
   - Usar sua própria conexão (ex.: **Belvo** conectado à IA do usuário), caso tenha; ou
   - Enviar extratos bancários e faturas de cartão dos últimos meses (PDF, imagem, CSV ou texto) na conversa com a IA.
4. **Regra financeira do cartão preservada:** tudo que vem na fatura do cartão de crédito (compras avulsas, parcelamentos e assinaturas recorrentes) fica **100% em `cards` e nas faturas (`entries` com `kind: "card"`)**. Despesas fixas e despesas do mês representam apenas gastos que saem direto da conta/caixa.

---

## 2. Modelo de Dados no Cloud Firestore

### Convenções globais
- **Dinheiro:** sempre número **inteiro em centavos** (`150000` = R\$ 1.500,00), nunca `double`.
- **Mês:** armazenado no Firestore como `monthKey` inteiro `yyyymm` (ex.: `202612`) para manter compatibilidade direta com `MonthKey` em Dart (`lib/core/month/month_key.dart`). Na interface das tools MCP, a IA envia/recebe `"AAAA-MM"` (ex.: `"2026-12"`) e o servidor converte com validação estrita.
- **Vigência por versões (`versions[]`):** preservada em `cards`, `recurring` e `annual` (`validFrom`, `validTo`).

### Estrutura de coleções e documentos

1. **`users/{uid}`** *(somente leitura pelo cliente)*
   - `activeReportId: string` (ex.: `"default"`)
   - `createdAt: timestamp`
   - `updatedAt: timestamp`

2. **`users/{uid}/preferences/ui`** *(único documento gravável pelo cliente)*
   - `themeMode: "system" | "light" | "dark"`
   - `colorPreset: "gold" | "emerald" | "sapphire" | "terracotta" | "violet" | "slate"`
   - `layoutPreset` e `showCategoryBreakdown`: aceitos por causa das versões antigas do app, sem efeito nas novas (D45)
   - `homeAnalyzers: { order, hidden, dismissed } | null`: ordem e analisadores escondidos do Início, e os códigos das perguntas dispensadas
   - `density: "comfortable" | "compact"`
   - `updatedAt: timestamp` (`== request.time` nas rules)

3. **`users/{uid}/reports/{reportId}`** *(somente leitura pelo cliente)*
   - `name: string` (ex.: `"Relatório padrão"`)
   - `createdAt: timestamp`
   - `updatedAt: timestamp`

4. **`users/{uid}/reports/{reportId}/settings/main`** *(somente leitura pelo cliente)*
   - `firstMonth: int` (`yyyymm`, ex.: `202612`)
   - `initialInvestmentCents: int` (legado: só é lido como o valor informado em `firstMonth` quando não há `investmentSnapshots` nesse mês)
   - `annualRateBps: int` (ex.: `1375` = 13,75% a.a.)
   - `selicUpdatedAt: timestamp | null`
   - `onboardingState: "not_started" | "in_progress" | "completed"`
   - `openFinanceGuidanceStatus: "not_asked" | "uses_belvo" | "manual_statements"`

5. **`users/{uid}/reports/{reportId}/cards/{cardId}`** *(somente leitura pelo cliente)*
   - `nickname: string`
   - `lastDigits: string | null` (máximo 4 dígitos; nunca número completo)
   - `bank: string | null` (junta as faturas do mesmo banco, D43)
   - `goalCents: int`
   - `validFrom: int | null` (`yyyymm`)
   - `validTo: int | null` (`yyyymm`)
   - `sortOrder: int`
   - `versions: Array<{ nickname, lastDigits, goalCents, validFrom, validTo }>`

6. **`users/{uid}/reports/{reportId}/recurring/{itemId}`** *(somente leitura pelo cliente)*
   - `kind: "income" | "expense"`
   - `name: string`
   - `amountCents: int`
   - `dueDay: int | null` (1 a 31; só para avisos, D42)
   - `isInvestmentMove: bool`
   - `validFrom: int | null`
   - `validTo: int | null`
   - `sortOrder: int`
   - `versions: Array<{ name, amountCents, isInvestmentMove, validFrom, validTo }>`

7. **`users/{uid}/reports/{reportId}/annual/{itemId}`** *(somente leitura pelo cliente)*
   - `kind: "income" | "expense"`
   - `name: string`
   - `monthOfYear: int` (`1..12`)
   - `amountCents: int`
   - `isInvestmentMove: bool`
   - `validFrom: int | null`
   - `validTo: int | null`
   - `versions: Array<{ kind, name, monthOfYear, amountCents, isInvestmentMove, validFrom, validTo }>`

8. **`users/{uid}/reports/{reportId}/months/{yyyymm}`** *(documento marcador do mês; somente leitura)*
   - `monthKey: int` (`yyyymm`)
   - `generatedAt: timestamp`

9. **`users/{uid}/reports/{reportId}/months/{yyyymm}/entries/{entryId}`** *(somente leitura pelo cliente)*
   - `monthKey: int`
   - `referenceMonthKey: int | null` (mês da conta paga adiantado neste, D41)
   - `paidInMonthKey: int | null` (no mês de referência: onde a conta já foi paga, D41)
   - `incomeReference: { monthKey, description } | null` (só etiqueta, em receitas, D44)
   - `parts: [{ id, cents, paidOn, externalId }] | null` (depósitos de um item fixo, D47; enquanto não completa o previsto, `status` segue `pending` e `actualCents`, `null`)
   - `externalId: string | null` (ID da transação na origem, D49)
   - `kind: "income" | "expense" | "card"`
   - `source: "recurring" | "annual" | "card" | "oneOff" | "adjustment"`
   - `sourceId: string | null` (id do cartão/recorrente/anual)
   - `name: string`
   - `baseCents: int`
   - `plannedCents: int`
   - `actualCents: int | null`
   - `goalCents: int | null` (apenas `kind == "card"`)
   - `isInvestmentMove: bool`
   - `status: "pending" | "done" | "skipped"`
   - `note: string | null`
   - `updatedAt: timestamp`

10. **`users/{uid}/reports/{reportId}/investmentSnapshots/{yyyymm}`** *(último valor investido informado no mês; somente leitura pelo cliente)*
    - `monthKey: int`
    - `totalCents: int`
    - `banks: Array<{ name, amountCents }>` (a soma pode ser menor que o total)
    - `updatedAt: timestamp`
    - A coleção antiga `investmentMoves` (rendimentos e prejuízos) ficou sem uso; os dados não foram apagados.

11. **`users/{uid}/reports/{reportId}/insights/{insightId}`** *(somente leitura pelo cliente)*
    - `title: string`
    - `body: string`
    - `severity: "info" | "warning" | "positive"`
    - `monthKey: int | null`
    - `createdAt: timestamp`
    - `dismissed: bool`

12. **`users/{uid}/reports/{reportId}/mutations/{mutationId}`** *(histórico auditável da IA; somente leitura pelo cliente)*
    - `seq: int` (monotônico crescente por relatório)
    - `createdAt: timestamp`
    - `toolName: string` (ex.: `"upsert_card"`)
    - `clientName: string` (ex.: `"Claude"`, `"ChatGPT"`, `"Gemini"`)
    - `summary: string` (texto curto em pt-BR exibido no app)
    - `entityKey: string` (ex.: `"card:nubank"`, `"entry:202612:card:nubank"`)
    - `dependsOnEntities: Array<string>` (ex.: `["card:nubank"]`)
    - `touches: Array<string>` (opcional; lançamentos e perguntas que a mutação criou ou alterou, para o Desfazer em cascata)
    - `ops: Array<{ path: string, before: map | null, after: map | null }>`
    - `status: "applied" | "undone"`
    - `undoneAt: timestamp | null`
    - `undoneByRootId: string | null`

13. **`users/{uid}/reports/{reportId}/questions/{questionId}`** *(lista fechada de perguntas, D48; só o servidor lê e grava)*
    - `reason: "fixed_paid_again" | "due_day" | "income_reference"`, `status: "open" | "answered" | "dismissed"`
    - `monthKey`, `entryId`, `itemId`, `question`, `options: [{ id, label, needs? }]`, `suggestion`, `answer`, `createdAt`, `answeredAt`
    - `fixedMonthKey`, `fixedEntryId` (a conta fixa de `fixed_paid_again`) e `absorbed` (a transação que a resposta `same_payment` juntou à conta; a importação a trata como já lançada)
    - O `id` vem do lançamento ou do item, então a mesma pergunta nunca é criada duas vezes.

14. **Coleções internas do OAuth 2.1 (`oauthClients/{id}`, `oauthCodes/{id}`, `oauthTokens/{id}`)**
    - Acesso totalmente bloqueado para clientes (`allow read, write: if false`). Apenas Admin SDK no servidor MCP.

---

## 3. Mutation Engine & Desfazer (Undo) Ordenado em Cascata

### Gravação transacional (no servidor MCP)
Toda tool de escrita do MCP executa dentro de `db.runTransaction(...)`:
1. Lê os documentos alvo antes da alteração para montar `ops[].before`.
2. Aplica as alterações de domínio e gera/atualiza os lançamentos mensais derivados quando aplicável.
3. Obtém o próximo `seq` do relatório (via contador atômico em `settings/main` ou última mutação) e grava o registro em `mutations/{mutationId}` com `entityKey`, `dependsOnEntities` e `ops`.

### Algoritmo de Undo ordenado em cascata (`undoMutation`)
Quando o usuário toca em **Desfazer** numa mutação `M` dentro do app:
1. O app calcula (ou consulta) o **fechamento transitivo de dependências**:
   - Começa com o conjunto `S = { M }` e o conjunto de entidades afetadas `E = { M.entityKey }` (para mutações que criaram/alteraram uma entidade raiz como `card:nubank`, `recurring:salario`, `annual:ipva`).
   - Percorre todas as mutações `X` com `status == "applied"` e `X.seq >= M.seq` em ordem crescente de `seq`:
     - Se `X.entityKey ∈ E` **ou** `X.dependsOnEntities ∩ E != ∅`: inclui `X` em `S` e adiciona `X.entityKey` em `E`.
2. Ordena `S` por **`seq` decrescente** (do mais recente para o mais antigo).
3. O app exibe o **preview explícito da cascata** ao usuário antes de confirmar (ex.: *"Desfazer 'Adicionou cartão Nubank' também desfará, em ordem: 1. Fatura jan/2027 · 2. Fatura dez/2026 · 3. Cartão Nubank"*).
4. Ao confirmar, o app chama a Cloud Function autenticada `undoMutation({ reportId, mutationId })`.
5. A Cloud Function recalcula a cascata no servidor dentro de `db.runTransaction(...)`, reverte cada operação em ordem reversa (`before == null` → `delete(path)`, senão `set(path, before)`), e marca cada mutação revertida com `status: "undone"`, `undoneAt` e `undoneByRootId: mutationId`.

---

## 4. Catálogo de Tools e Prompts MCP (`mcp-server/`)

### Tools de leitura e diagnóstico
| Tool | Finalidade |
|---|---|
| `get_onboarding_status` | Verifica se já existe valor investido informado, mês base, cartões, faturas recentes e orientação Open Finance. |
| `get_financial_overview` | Retorna resumo consolidado de um mês (receitas, despesas, faturas vs. metas, valor investido informado e, à parte, a projeção). |
| `list_base_month` | Lista cartões, receitas fixas, despesas fixas e itens anuais vigentes. |
| `get_month_details` | Lista lançamentos, faturas e observações de um mês (`AAAA-MM`). `oneOffExpenses` soma as despesas avulsas como uma só (elas também estão em `expenses`). |
| `list_recent_mutations` | Lista as últimas mutações aplicadas/desfeitas no relatório. |

### Tools de escrita transacional (todas gravam em `mutations/`)
| Tool | `entityKey` / Dependências | Finalidade |
|---|---|---|
| `update_investment_balance` | `investment:{yyyymm}` | Grava o valor atual investido, total e por banco (posição completa). Um por mês: o último informado vira o histórico. |
| `upsert_card` | `card:{cardId}` | Cria ou atualiza cartão (`apelido`, `ultimosDigitos`, `metaCentavos`, vigência) e reconcilia meses abertos. |
| `archive_card` | `card:{cardId}` | Encerra cartão a partir de `validTo` sem perder histórico. |
| `update_card_invoice` | `entry:{yyyymm}:card:{cardId}` → `["card:{cardId}"]` | Atualiza `valorAtualCentavos`, `situacao` (`previsto`/`executado`) e `observacao` da fatura. |
| `upsert_recurring_item` | `recurring:{itemId}` | Cria/atualiza receita ou despesa fixa do caixa (com vigência). |
| `archive_recurring_item` | `recurring:{itemId}` | Encerra item fixo sem perder histórico. |
| `upsert_annual_item` | `annual:{itemId}` | Cria/atualiza item anual (`mesDoAno` 1..12, valor inteiro). |
| `archive_annual_item` | `annual:{itemId}` | Encerra item anual. |
| `upsert_month_entry` | `entry:{yyyymm}:{entryId}` → `["recurring:{id}" \| "annual:{id}"]` (se derivado) | Cria lançamento avulso ou ajusta previsto/real de um mês. Despesa nova é sempre gravada como avulsa (`oneOff`). Aceita `paidOn` (D39). |
| `mark_entry_status` | `entry:{yyyymm}:{entryId}` → `["entry:{yyyymm}:{entryId}"]` | Marca lançamento/fatura como `executado`, `previsto` ou `removido`. Aceita `paidOn`, o dia do pagamento (`AAAA-MM-DD`), só em lançamento executado (D39). Conta fixa paga de novo em outro dia entra como avulsa e gera uma pergunta; só outro valor exige `correction`. Receita fixa com `paidOn` é um depósito e soma no item (D47). |
| `register_early_payment` | `entry:{yyyymm}:{entryId}` → `["recurring:{id}"]` | Registra a conta fixa paga antes do mês dela, no mês em que foi paga (D41). |
| `import_transactions` | `import:{id}` → itens fixos casados | Recebe todo o caixa do extrato e aplica as regras de lançamento (D47, D49). Devolve `questions`. |
| `answer_question` | `question:{id}` ou `recurring:{id}` | Grava a resposta de uma pergunta da lista fechada (D48). |
| `publish_insight` | `insight:{insightId}` | Publica card de diagnóstico/alerta para o usuário ver no app. |
| `switch_or_create_report` | `report:{reportId}` | Cria novo relatório isolado ou troca o relatório ativo. |

### Prompts MCP embutidos
- **`setup_carteira_educada`:** entrevista guiada passo a passo para montar o mês base:
  1. Pergunta se o usuário já usa **Open Finance** por conta própria (ex.: **Belvo** conectado à IA); se sim, orienta a puxar os dados de lá; se não, pede **extratos bancários e faturas de cartão dos últimos meses** (ou segue por perguntas curtas).
  2. Coleta o valor atual investido (total e por banco), receitas fixas, despesas fixas do caixa (Pix/boleto/débito), cartões com meta e itens anuais.
  3. Mostra resumo em R\$ com a **Sobra para investir** calculada antes de gravar ou finalizar.
- **`importar_fatura_cartao`:** aplica a regra rígida — compras, parcelamentos e **assinaturas recorrentes da fatura** ficam **100% no cartão e na fatura** (nunca em `recurring` de despesa).
- **`importar_extrato_bancario`:** separa entradas, contas fixas/avulsas do caixa e reconhece pagamento de fatura sem duplicar despesa.

---

## 5. App Flutter Read-Only e Customização de UI

- **Autenticação:** Firebase Auth (Google, Apple, Email/Senha) com suporte opcional ao bloqueio local por PIN/biometria (`AppLockStore`).
- **Início com analisadores (D45, somente leitura):** cards com uma leitura curta; cada um abre a sua página, com o botão "Organizar com a IA". A pessoa esconde e muda a ordem. As contas ficam em `lib/domain/rules/home_analysis.dart`.
- **Paletas e tema:** troca em tempo real entre `Ouro clássico` (`gold`), `Esmeralda` (`emerald`), `Safira` (`sapphire`), `Terracota` (`terracotta`), `Violeta` (`violet`) e `Grafite` (`slate`), além de tema `Sistema` / `Claro` / `Escuro` e densidade `Confortável` / `Compacta`.
- **Histórico da IA & Conectar IA:** aba/painel mostrando cada mutação da IA com botão **Desfazer** (preview de cascata), mais tela **Conectar sua IA** com URL do endpoint MCP e instruções rápidas para ChatGPT, Claude e Gemini.
