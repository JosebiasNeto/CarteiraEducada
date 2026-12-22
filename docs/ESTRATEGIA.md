# Estratégia de produto e arquitetura — Carteira Educada

> Versão 6 · 2026-12-17 · Atualizada para a virada **AI-First via MCP + Cloud Firestore Read-Only** (`docs/ARQUITETURA_MCP.md`). Incorpora as **decisões definitivas do Neto** (✅), inclusive **D33–D35**, mantendo as regras financeiras fundamentais do Carteira Educada.
> Este documento descreve o produto e suas regras. O detalhe técnico de coleções Firestore, tools MCP e Undo em cascata fica em `docs/ARQUITETURA_MCP.md`.

## 1. Proposta de valor e público

**Em uma frase:** um organizador financeiro **AI-first**: você conversa com sua IA favorita (ChatGPT, Claude ou Gemini) conectada via **MCP**, e o app Carteira Educada mostra seus dados financeiros organizados em tempo real com múltiplas visualizações — sem você precisar preencher formulários.

Na prática:
- **Entrada 100% pela IA (MCP):** a IA conduz perguntas curtas para montar o **mês base** junto com você, orienta sobre **Open Finance** (você pode conectar seu **Belvo** por conta própria na sua IA, se quiser) ou pede **extratos bancários e faturas de cartão dos últimos meses**, atualizando tudo direto no seu painel.
- **App 100% visual e somente leitura nos dados financeiros:** você acompanha metas dos cartões, mês atual, mês base, patrimônio, projeção e insights em múltiplas interfaces e paletas de cores personalizáveis.
- **Controle e segurança com Histórico da IA + Desfazer em cascata:** cada item alterado pela IA aparece separado no histórico do app, onde você pode **desfazer de forma ordenada** (ex.: ao desfazer a criação de um cartão, todas as faturas/lançamentos vinculados a ele são desfeitos automaticamente em ordem).

**Diferenciais**

- **Visualizador de alta clareza para quem usa IA no dia a dia:** a IA conversa e estrutura os dados; o Carteira Educada entrega a parte visual, os cálculos exatos em centavos e a organização mensal que o chat não consegue manter sozinho.
- **Conexão universal via MCP (OAuth 2.1):** funciona direto no ChatGPT, Claude e Gemini com login da mesma conta Firebase do aplicativo.
- **Sem acesso direto nosso a senhas bancárias:** não contratamos nem operamos Open Finance em nome do usuário; orientamos o uso próprio (Belvo) ou envio de extratos e faturas na conversa.
- **Método simples (mês base + metas por cartão + confirmação)** herdado da planilha Carteira Educada.
- **Visão de futuro:** os próximos meses aparecem já preenchidos, com as despesas anuais (IPVA, IPTU, matrícula) no mês certo.

**Público principal**

- Pessoas com renda previsível ou variável acompanhada por IA, com um ou mais cartões, que já usam ChatGPT/Claude/Gemini e querem ver suas finanças organizadas em um painel vivo sem digitação manual.
- Quem quer flexibilidade de conversar (mandar PDF de fatura, extrato ou conversar por voz/texto) sem perder o rigor das regras de mês base, fatura única e projeção patrimonial.

**Fora do público (por enquanto):** controle contábil/fiscal de empresa e agregação bancária direta dentro do app.

## 2. A planilha original e os conceitos

### 2.1 O que a planilha "Carteira Educada 2026" ensina

A planilha (Google Sheets) tem 14 abas: Meta, Patrimônio e Janeiro a Dezembro.

| Na planilha | No app |
|---|---|
| Não existe mês base: cada mês é uma cópia manual da mesma grade | O **mês base** gera os meses. É a principal melhoria do app |
| O checkbox é status (confirmado/pago) e não filtra a soma | Os totais somam todos os itens, confirmados ou não |
| A "Fatura máxima" é um pagamento único no mês, igual à soma das faturas reais (ou das metas, quando o mês ainda é planejado) | Cada fatura é um pagamento no mês; o **total das faturas** é calculado e não vira um lançamento a mais |
| Despesas recorrentes no cartão são detalhe da fatura e não entram de novo no caixa | Despesa marcada como **"paga no cartão X"** não soma no caixa |
| Cada cartão tem meta, real e saldo = meta − real | Igual |
| O conjunto de cartões muda durante o ano (apelido + final) | Cartões com apelido, final e vigência |
| Saldo do mês = receitas − despesas | Igual |
| Reserva de emergência e patrimônio investido são separados | ✅ Um **saldo único chamado "Investimento"**. Não existe reserva de emergência no app (D12) |
| Despesas anuais (IPTU, IPVA) ficam só no Patrimônio | **Itens anuais** entram inteiros no mês deles |
| O Patrimônio tem taxa de 10% a.a. e projeções de 1 a 30 anos | **Projeção** em Investimentos, com a Selic como taxa padrão |
| O catálogo de receitas e despesas é vivo e há seções para itens não previstos | O mês aceita **itens avulsos** sem alterar o mês base |

### 2.2 Conceitos

| Termo | Significado |
|---|---|
| **Relatório** | Uma estrutura completa e isolada do app: configurações, investimento, mês base, meses e lançamentos. As abas mostram o relatório **ativo**. Relatórios nunca se mesclam (D21). |
| **Mês base** | Modelo com as receitas recorrentes, despesas recorrentes e cartões (com meta). Vale para todos os meses. |
| **Item anual** | Receita ou despesa que acontece uma vez por ano em um mês fixo (13º salário, IPVA, IPTU, seguro, matrícula). Entra **inteiro** no mês dele. |
| **Mês** | Um mês-calendário (ex.: dezembro de 2026), identificado por `ano*100 + mês` (ex.: `202612`). Sempre editável. |
| **Lançamento do mês** | Uma linha do mês (receita, despesa ou fatura de cartão), gerada a partir do mês base, de um item anual ou criada à mão (avulsa ou de ajuste). |
| **Pago no cartão** | Despesa que é cobrada na fatura de um cartão. É detalhe da fatura e não soma de novo no caixa. |
| **Executado** | O que foi recebido ou pago. Forma o saldo atual do mês. |
| **Depósito / saque** | Itens antigos marcados como movimento do investimento. São neutros: o dinheiro só muda de lugar. |
| **Investimento** | O valor atual investido, total e por banco, sempre o último que a pessoa informou à IA (D36). A projeção é mostrada à parte. |
| **Mês gerado** | Mês que já tem lançamentos gravados no banco. |
| **Projeção** | Mês ainda não gerado. É calculado na hora a partir do mês base e é **editável**: a primeira edição grava o mês. |

## 3. O ciclo do mês

### 3.1 Como um mês é gerado

`gerarMes(mês, mês base, anuais, cartões)` é uma **função pura**, sem banco nem widgets, e coberta por testes:

1. Para cada **receita/despesa recorrente** vigente naquele mês, cria um lançamento com o valor e a forma de pagamento (caixa ou cartão X) da versão vigente.
2. Para cada **item anual** cujo mês do ano bate, cria um lançamento com o **valor inteiro**.
3. Para cada **cartão** vigente, cria **um** lançamento de fatura, com a meta e o valor real vazio.

Cada lançamento guarda o **valor do mês base** (`baseCents`), o **valor previsto daquele mês** (`plannedCents`, começa igual ao base) e o **valor real** (`actualCents`, vazio até ser informado), além da origem (`sourceType` + `sourceId`).

**Quando o mês é gravado**

- **Mês atual:** gerado na primeira abertura do app no mês.
- **Meses passados sem uso:** se o usuário ficou sem abrir o app, os meses entre o último gerado e o atual são gerados ao abrir, com tudo "previsto", para ele conferir.
- **Meses futuros (✅ D15):** aparecem calculados a partir do mês base e **podem ser editados** como qualquer outro. A pessoa pode programar receitas e despesas futuras (ex.: "em março o curso sobe", "em julho tem a viagem"). Um mês futuro editado **passa a ser gravado**; até lá, segue o mês base.
- **Primeiro mês:** é o mês da instalação (ou o que o usuário escolher nas Configurações). O valor investido inicial é o saldo no começo dele. Meses anteriores podem ser vistos e editados, mas não contam no investimento.

**Virada de mês (✅ D5):** o app abre sempre no mês atual.

### 3.2 Estados de um lançamento

O checkbox é **status** (executado), como na planilha. Ele **não filtra a soma** do mês, mas é o que muda o valor investido.

| Estado | Regra | Soma no mês? | Muda o investido? |
|---|---|---|---|
| **Previsto** | não executado, sem alteração | sim | não |
| **Alterado** | não executado, com valor diferente do mês base | sim | não |
| **Executado** | recebido ou pago | sim | sim |
| **Removido deste mês** | não acontece neste mês (ex.: férias da escola) | não | não |

O **valor de um lançamento** é `actualCents ?? plannedCents`. No banco ficam só `status` (`pending`, `done`, `skipped`) e os valores.

**Interação (aba Mês atual):** tocar no ícone ou deslizar marca como executado. Tocar no item abre o painel para ajustar, mover para o mês seguinte ou remover só daquele mês. Avulsos podem ser excluídos.

**Dia e data (removidos na 0.7.4):** não há dia nem data de pagamento em nenhum item. Cada conta pertence ao mês, e o dia em que a pessoa paga não entra nos cálculos nem aparece como alerta. Quem quiser anota o vencimento no nome ou na descrição.

**Mês em que conta (✅ para a fatura; vale igual para as outras despesas):** o pagamento conta no **mês em que é pago**. Se a data confirmada cair em outro mês, o lançamento passa para esse mês. Ele guarda o mês de origem (`referenceMonthKey`) para não ser gerado de novo, e o mês de destino pode então mostrar dois pagamentos do mesmo item (o atrasado e o dele).

### 3.3 Editar o mês base com meses já gerados (✅ D6)

Toda edição do mês base pergunta **"Aplicar a partir de:"**, com o **mês atual** como padrão (dá para escolher um mês futuro).

- Os valores recorrentes têm **vigência**: editar valor, dia, forma de pagamento ou meta cria uma nova versão com `validFrom = mês escolhido`, e a anterior ganha `validTo = mês anterior`. Assim o histórico e as projeções continuam corretos.
- **Meses anteriores ao escolhido nunca mudam.**
- **Meses já gerados a partir do mês escolhido:** são atualizados só os lançamentos daquela origem que ainda estão **previstos e não alterados**. Os demais são preservados.
- **Item novo:** entra nos meses gerados a partir do mês escolhido, como previsto.
- **Item encerrado** (ex.: acabou o financiamento): ganha `validTo`. Some dos meses gerados a partir do mês escolhido só se ainda estiver previsto e sem alteração. Itens com histórico não são apagados do banco.
- **Projeções** refletem a mudança automaticamente, porque são recalculadas.

A mesma regra vale para cartões (meta e dia) e itens anuais.

**Itens não previstos:** o catálogo é vivo. Cada mês aceita receitas e despesas **avulsas**, em seções próprias, **sem alterar o mês base**.

### 3.4 Resumo do mês (regras em Dart puro)

- **Receita prevista** = todas as receitas do mês, inclusive avulsas, executadas ou não.
- **Gasto até agora** = despesas executadas + valor atual das faturas.
- **Gasto previsto** = todas as despesas fora do cartão + faturas, mostradas separadas (✅ D26: cartão não é despesa fixa). Despesa "paga no cartão X" já está na fatura.
- O resumo mostra **receita prevista − gasto até agora** e **receita prevista − gasto previsto**.
- O que foi removido do mês fica fora de tudo.

### 3.5 Valor investido (✅ D36)

É sempre o último valor informado pela pessoa, total e por banco (✅ D36, substitui a D23). Receitas, despesas, faturas e rendimentos não mudam esse valor. Cada mês guarda o último valor informado nele, e isso forma o histórico.

## 4. Fluxo de cada aba

Início, Mês atual e Investimentos dividem o **mês selecionado**: `‹ dezembro de 2026 ›`, com setas, deslize e atalho "Hoje", sem limite no passado nem no futuro. Ao abrir, o app mostra o mês atual.

### 4.1 Início

**Só as faturas são editáveis.**

- **Metas dos cartões:** barra geral e uma por cartão (verde, amarelo a partir de 80%, vermelho acima da meta). Tocar num cartão abre a fatura: valor atual, marcar como paga e remover do mês.
- **Despesas gerais** (sem as faturas) e **Receitas totais:** só o total.
- **Resumo do mês**, por último: a previsão, que indica depósito ou saque dos investimentos (✅ D36).
- Lembrete de backup, depois de 30 dias sem exportar.

### 4.2 Mês atual

Dois cards, Receitas e Despesas, com realizado e esperado (✅ D36). O esperado vem do Mês base e aparece mesmo sem ter acontecido; os cartões entram nas despesas como uma linha só, já somados. No fim, o Saldo atual.

### 4.3 Mês base

Cartões (apelido, final e meta), despesas fixas e receitas fixas, com o total de cada seção e o total geral no topo. Toda edição tem "Aplicar a partir de" (seção 3.3).

### 4.4 Investimentos

- **Valor investido** atual, total e por banco, e o histórico por mês (✅ D36).
- **Projeção** de patrimônio e renda passiva em 1, 5, 10, 20 e 30 anos, com juros compostos mensais, a sobra do Mês base como aporte mensal e a taxa anual editável.
- **"Atualizar Selic":** busca a taxa no Banco Central só quando tocado. Sem internet, mantém a última.

✅ **D12:** um **saldo único chamado "Investimento"**, sem reserva de emergência.

### 4.5 Configurações

- **Valor investido inicial**, com mês e ano (o que existia no começo dele).
- **Despesas e receitas anuais**, com o mês de pagamento.
- **Relatórios (✅ D21):** lista com o ativo marcado. Tocar escolhe o ativo; as ações são renomear e excluir. Excluir o único avisa que apaga todos os dados do app e deixa um "Relatório padrão" novo e vazio.
- **Backup e conversa com IA:** exportar o relatório ativo e importar um arquivo como relatório novo.

### 4.6 Onboarding (primeira abertura)

Pede **só o valor investido inicial** (pode ficar em branco) e abre o app no Início.

## 5. Cartão de crédito (✅)

**A fatura é um pagamento como qualquer outro:** paga **uma vez no mês**, no dia definido no Mês base, e **conta no mês em que é paga**. O app não controla fechamento nem ciclo de fatura.

- O usuário atualiza o **valor atual** quantas vezes quiser, no Início, onde também a marca como paga.
- **Em aberto**, conta no gasto previsto pelo maior entre a meta e o valor atual. **Paga**, a previsão continua no maior entre a meta e o valor pago (D36, substitui a D14); o realizado usa o valor pago.
- **Despesa "paga no cartão X"** é detalhe da fatura e não soma de novo.

## 6. Compras parceladas (✅ D4)

**MVP: sem controle de parcelas.** O usuário atualiza o total da fatura, que já inclui as parcelas daquele mês. Nada a modelar, e funciona.

**Pós-MVP (v1.1):** "Compromissos parcelados" por cartão (descrição, valor da parcela, primeiro mês e número de parcelas). Eles **não somam na fatura** (o usuário continua informando o total); servem para mostrar, em cada mês, quanto da meta **já está comprometido**, e para que a projeção dos meses futuros use `max(meta, parcelas)`. É uma tabela nova e não muda o resto do modelo.

## 7. Modelo de dados

Regras gerais: **dinheiro em centavos (`int`)**; mês como `int` no formato `yyyymm`; nada é apagado de verdade quando tem histórico (usa `archivedAt` ou `validTo`); ids inteiros autoincrementais.

Esquema v5 implementado (`lib/data/db/tables.dart`). Todas as tabelas têm `reportId` (as `*_versions`, pelo item), e excluir um relatório apaga tudo dele em cascata:

```
Report        1──N todas as outras
Month         1──N MonthEntry            (receitas, despesas, faturas)
AnnualItem, Card, RecurringItem ──(origem)── MonthEntry
Card          1──N MonthEntry             (despesas "pagas no cartão")
InvestmentMove                            (rendimentos e prejuízos, por mês)
```

| Tabela | Campos principais |
|---|---|
| `reports` | id (1 = padrão), name, isActive (só um por vez) |
| `recurring_items` | id, kind (`income`/`expense`), name, amountCents, day (obrigatório em despesa na interface), paidWithCardId, isInvestmentMove, validFrom, validTo, sortOrder |
| `annual_items` | id, kind, name, monthOfYear (1–12), day, amountCents, paidWithCardId, isInvestmentMove, validFrom, validTo |
| `cards` | id, nickname, lastDigits, goalCents, paymentDay, validFrom, validTo, sortOrder |
| `recurring_versions`, `annual_versions`, `card_versions` | valores por vigência de cada item (D6) |
| `months` | reportId + monthKey (PK, `yyyymm`), generatedAt (as colunas de fechamento ficaram sem uso) |
| `month_entries` | id, monthKey, referenceMonthKey (mês de origem), kind (`income`/`expense`/`card`), source (`recurring`/`annual`/`card`/`oneOff`/`adjustment`), sourceId, name (cópia), baseCents, plannedCents, actualCents, goalCents (só cartão), paidWithCardId, isInvestmentMove, status (`pending`/`done`/`skipped`), day, note, updatedAt |
| `investment_moves` | id, monthKey, day, amountCents (negativo = prejuízo), note |
| `settings_entries` | chave/valor por relatório: `firstMonth` (mês do valor inicial), `initialInvestmentCents`, `monthlyInvestmentGoalCents`, `annualRateBps`, `selicUpdatedAt`, `onboardingCompleted`, `lastBackupAt`, `installedAt` |

`validFrom` nulo significa "desde sempre"; encerrar um item grava `validTo` = mês anterior ao atual.

Ainda não implementado: cor do cartão.

`isInvestmentMove` numa despesa é um **depósito**; numa receita, um **saque**.

Notas:

- Só os últimos 4 dígitos do cartão (`lastDigits`) são guardados, nunca o número completo.
- `month_entries.name` é **cópia**: renomear um item do mês base não reescreve o histórico.
- Índice único em `(source, sourceId, referenceMonthKey)` evita lançamento duplicado ao gerar o mês duas vezes (avulsos e ajustes têm `sourceId` nulo e não são bloqueados).
- "Paga no cartão não soma no caixa" é regra de domínio.
- O esquema do banco tem versão e migrações testadas desde a versão 1.

## 8. Arquitetura recomendada

### 8.1 Persistência e sincronização — **Cloud Firestore + MCP (`mcp-server/`)** · ✅ D33

- **Fonte única de verdade na nuvem (Cloud Firestore):** permite que ChatGPT, Claude e Gemini escrevam diretamente via servidor **MCP remoto** (Firebase Functions v2 / Cloud Run + OAuth 2.1 ligado ao Firebase Auth) enquanto o app reflete tudo ao vivo via `snapshots()`, inclusive com cache offline nativo do Firestore.
- **App 100% leitura nos dados financeiros:** as `firestore.rules` bloqueiam escrita do cliente em todas as coleções financeiras; apenas `users/{uid}/preferences/ui` (tema, cores, modo de interface) é gravável pelo cliente.
- **Histórico auditável e Undo ordenado (✅ D35):** toda mutação do MCP grava em `mutations/` com `seq`, `entityKey`, `dependsOnEntities` e snapshots `before`/`after`. O app exibe cada ação da IA e permite desfazer de forma ordenada (com cascata automática de dependentes) via Cloud Function `undoMutation`.
- *(Histórico: entre a 0.1.0 e a 0.9.0, o app usou banco local Drift/SQLite pela D2 e exportação/importação JSON pelas D8/D20/D32, substituídos na v2 pela arquitetura MCP + Firestore.)*

### 8.2 Gerenciamento de estado — **Signals** (`package:signals`), igual ao dpa · ✅ D1

Substitui a proposta anterior de Riverpod. Segue o padrão do app dpa do Neto:

- **Pacote:** `signals: ^6.0.2`, importado como `package:signals/signals_flutter.dart`.
- **Stores** são classes simples (sem `ChangeNotifier`) com campos `Signal<T>`, valores derivados com `computed(...)` e efeitos com `effect(...)` (o retorno é a função de limpeza). Elas assinam os `watch()` do Drift com `StreamSubscription` em `startListening()` e cancelam em `dispose()`.
- **Widgets** leem os signals dentro de `Watch((context) { ... })` e chamam métodos da store. Regras de negócio ficam no domínio, não no widget.
- **Injeção de dependência** com `GetIt` em `lib/app/setup.dart` (`setupDependencies`), que nos testes recebe um banco em memória e um "hoje" fixo.
- Stores atuais: `BaseStore` (relatórios, mês base, cartões, anuais, configurações e avisos), `InvestmentStore` (valor investido, rendimentos, prejuízos, projeção e Selic) e `MonthStore` (mês selecionado, compartilhado pelas abas, lançamentos e resumo).
- Proibido: Riverpod, Provider, Bloc e `ChangeNotifier` para estado global.

### 8.3 Navegação

- `NavigationBar` (Material 3) com 5 destinos e `IndexedStack`, para preservar o estado e a rolagem de cada aba.
- Telas de detalhe e edição com `Navigator.push` e bottom sheets.
- **Sem `go_router`:** não há web nem deep links, então seria uma dependência sem ganho. Dá para adotar se surgirem notificações com destino.

### 8.4 Estrutura de pastas

```
lib/
  main.dart
  app/            # app.dart (MaterialApp, tema, pt-BR), app_shell.dart (5 abas),
                  # setup.dart (GetIt)
  core/
    money/        # centavos: formatação e leitura em R$
    month/        # MonthKey (yyyymm), navegação entre meses, dia dentro do mês
  domain/         # Dart puro, SEM Flutter e SEM Drift
    models/       # entidades imutáveis
    rules/        # month_generator (gerar e reconciliar), entry_state,
                  # month_summary, investment_balance, investment_projection,
                  # card_rules e o formato do arquivo (backup_*)
  data/
    db/           # tabelas Drift e banco (código gerado em *.g.dart)
    repositories/ # converte Drift ↔ domínio; transações
    backup/       # exportar e importar o arquivo único (JSON)
    selic/        # única chamada de rede do app
  features/
    home/  month/  incomes/  expenses/  base/  investments/  settings/  shared/
                  # cada uma com screens/, widgets/ e store/
test/
  domain/         # testes unitários das regras (a maior parte dos testes)
  data/           # repositório com banco em memória
  features/       # stores e widget tests dos fluxos
```

Codegen do Drift: `dart run build_runner build --force-jit` (o `--force-jit` é necessário porque o `sqlite3` 3.x usa build hooks).

### 8.5 Testes

- **Domínio (prioridade máxima):** geração do mês, propagação de edições do mês base (cada combinação de estado), resumo do mês (despesa paga no cartão não duplica), valor investido, projeção, dias 29–31 e fevereiro, pagamento em outro mês, conversões de dinheiro.
- **Dados:** repositórios com `NativeDatabase.memory()`, idempotência da geração do mês, transações e **testes de migração** a cada mudança de esquema.
- **Backup:** exportar → importar → comparar (ida e volta sem perda).
- **Widget:** confirmar um item, atualizar a fatura, navegar entre meses e onboarding.
- `flutter analyze` e `flutter test` antes de cada commit (já é regra do `AGENTS.md`).

### 8.6 Dependências

Em uso: `drift`, `drift_flutter`, `path_provider`, `signals`, `get_it` e `flutter_localizations` (SDK). Dev: `drift_dev` e `build_runner`. Previstas: `share_plus` (exportar backup pela folha de compartilhamento do sistema), `file_picker` (restaurar). Fontes no próprio app, sem download em tempo de execução. Nenhuma usa a internet; confira isso em cada dependência nova. A permissão `INTERNET` do Android existe só para o botão "Atualizar Selic", feito com `dart:io`. No iOS, HTTPS não exige configuração.

## 9. Conversa com IA via MCP e Open Finance orientado (✅ D33, D34, D35)

- **Conexão única por usuário:** o usuário conecta a URL do servidor MCP do Carteira Educada no ChatGPT, Claude ou Gemini e autentica via OAuth 2.1 com a mesma conta Firebase do aplicativo.
- **Entrevista guiada e leitura de documentos:** o MCP fornece tools e prompts que orientam a IA a montar o mês base passo a passo, perguntar sobre **Open Finance** (indicando que o próprio usuário pode usar o **Belvo** por conta própria, se quiser) e, caso não use, solicitar extratos bancários e faturas de cartão dos últimos meses.
- **Regra rígida da fatura:** compras, parcelamentos e assinaturas recorrentes que vêm na fatura ficam 100% no cartão e na fatura (`cards` + `entries` de cartão), nunca em despesas fixas ou do mês.
- **Histórico e Desfazer em cascata:** toda alteração da IA fica registrada no Histórico da IA no app, com prévia e reversão ordenada via `undoMutation`.

## 10. Monetização nas lojas (✅ D7)

**App pago direto na loja, por cerca de R$ 19,90, sem teste grátis e sem compras dentro do app.**

- Alinhado com o app offline: sem biblioteca de compras, sem validação de recibo e sem tela de bloqueio. A loja cuida do pagamento, do reembolso e da reinstalação.
- A comissão da loja costuma ser de 15% para quem fatura pouco (programas de pequenas empresas da Apple e do Google, mediante inscrição). Ainda incidem impostos. Vale confirmar com um contador.
- No iOS, ativar o **Compartilhamento Familiar** é um bom argumento de venda.
- **Risco aceito:** app pago sem teste converte menos, e no Android o APK pode ser copiado.
- Ficha da loja: "Dados não coletados" (Apple) e "nenhum dado coletado nem compartilhado" (Google), que viram argumento de venda. A busca da Selic não envia dados da pessoa.

**Identificadores (✅ D9):** Android e iOS usam `app.web.carteiraeducada`, derivado do domínio do Firebase `carteiraeducada.web.app` (2026-12-11). Não muda depois de publicado.

## 11. Escopo: MVP vs. depois

**MVP (1.0)**

- Onboarding; 5 abas; navegação livre entre meses, todos editáveis.
- Mês base com vigência; itens anuais inteiros no mês; geração automática; itens avulsos.
- Cartões sem limite de quantidade, com meta e valor atual; despesas "pagas no cartão X", sem duplicar.
- Valor investido calculado pelo que foi executado; rendimentos, prejuízos e projeção.
- Relatórios, backup e conversa com IA num arquivo só; lembrete de backup.
- pt-BR, R$, tema claro e escuro seguindo o sistema.

**Depois (por prioridade sugerida)**

1. Compromissos parcelados por cartão (v1.1).
2. Notificações locais (dias de pagamento, itens a executar). Offline, via agendamento local.
3. Exportação CSV e relatório anual (gráfico de sobra e de faturas vs. meta).
4. Bloqueio com biometria ou PIN.
5. Categorias e lançamento detalhado de compras na fatura.
6. Widget na tela inicial do celular.

## 12. Riscos

| Risco | Mitigação |
|---|---|
| A propagação de edições do mês base gera inconsistência | Regra única em Dart puro, coberta por testes de cada estado; vigência em vez de sobrescrever |
| O usuário esquece de marcar o que foi executado, e o valor investido fica errado | Marcar com um toque; itens com data passada ficam em destaque na aba Mês atual |
| Despesa no cartão contada duas vezes | Marca "paga no cartão X", excluída do caixa por regra de domínio testada |
| Perda de dados (sem nuvem) | Backup JSON, lembrete, backup do sistema e testes de migração |
| Migração de banco quebra em produção | Esquema versionado no Drift e teste de migração de todas as versões publicadas |
| App pago sem teste, com pouca venda e pouca descoberta | Ficha forte (privacidade, sem assinatura) e público da planilha Carteira Educada |
| Aumento de escopo (virar um app de lançamentos) | A fatura tem só o total |
| Datas: dias 29–31, fevereiro e fuso | Mês como `yyyymm` inteiro, datas sem hora e testes de borda |
| Recusa na loja | Política de privacidade simples, sem coleta e sem permissões desnecessárias |

## 13. Perguntas para o Neto

Resolvidas: fatura, dia de cada cartão, sobra, anuais, investimentos, planilha, venda, **D1** (signals, como no dpa), **D2** (Drift), **D4** (sem parcelas no MVP; compromissos parcelados na v1.1), **D5** (virada de mês abre no mês atual e avisa sobre anteriores abertos), **D6** ("aplicar a partir de" com vigência), **D8** (backup JSON pela folha de compartilhamento), **D12** (saldo único "Investimento", sem reserva de emergência), **D14** (fatura paga abaixo da meta vale o real) e **D15** (todo mês é editável, inclusive passados e futuros). Falta:

1. **D9 · Identificador:** qual domínio e qual identificador definitivo?
