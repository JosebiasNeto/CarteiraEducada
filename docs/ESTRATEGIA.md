# Estratégia de produto e arquitetura — Carteira Educada

> Versão 1 · 2026-11-30 · Status: **proposta**, aguardando validação do Neto.
> Este documento não contém código do app. As decisões marcadas como "proposta" só valem depois do OK do Neto (veja a tabela de decisões no `ROADMAP.md`).

## 1. Proposta de valor e público

**Em uma frase:** a organização financeira do mês em um app que já sabe quais são as suas contas. Você só confirma o que aconteceu.

O usuário monta **uma vez** o seu **mês base** (salário, aluguel, escola, assinaturas, cartões com meta). Todo mês o app já abre preenchido. O trabalho do usuário passa a ser **confirmar** ("recebi", "paguei"), **ajustar** o que mudou naquele mês e **atualizar a fatura** de cada cartão para ver se está dentro da meta.

**Diferenciais**

- **Sem conta, sem login, sem internet e sem assinatura.** Os dados nunca saem do aparelho, a não ser que o usuário exporte um backup.
- **Pagamento único** (~R$ 19,90). A maior parte dos apps de finanças do mercado cobra assinatura, pede cadastro ou conexão com o banco.
- **Método simples (mês base + confirmação)** em vez de anotar cada gasto. Leva poucos minutos por semana.
- **Meta por cartão de crédito**, que é onde o orçamento costuma estourar.
- **Visão de futuro:** os próximos meses aparecem como projeção, com as despesas anuais (IPVA, IPTU, matrícula) já no mês certo.

**Público principal**

- Pessoas com renda previsível (CLT, servidor, autônomo com receita regular) e de 1 a 5 cartões, que hoje usam planilha (inclusive a própria Carteira Educada), caderno ou nada.
- Quem desistiu de apps que exigem lançar cada gasto ou que pedem acesso ao banco.
- Quem valoriza privacidade e não quer assinatura.

**Fora do público (por enquanto):** controle de empresa, de vários usuários ou de casal com aparelhos sincronizados (exigiria nuvem), e quem quer importação automática de extrato.

## 2. Conceitos

| Termo | Significado |
|---|---|
| **Mês base** | Modelo com as receitas recorrentes, despesas recorrentes, cartões (com meta) e movimentos recorrentes de investimento. Vale para todos os meses. |
| **Item anual** | Receita ou despesa que acontece uma vez por ano em um mês fixo (13º salário, IPVA, IPTU, seguro, matrícula). |
| **Mês** | Um mês-calendário (ex.: dezembro de 2026), identificado por `ano*100 + mês` (ex.: `202612`). |
| **Lançamento do mês** | Uma linha do mês (receita, despesa, fatura de cartão ou movimento de investimento), gerada a partir do mês base, de um item anual ou criada à mão (avulsa). |
| **Mês gerado** | Mês que já tem lançamentos gravados no banco. |
| **Projeção** | Mês futuro ainda não gerado. É calculado na hora, sem gravar nada. |

## 3. O ciclo do mês

### 3.1 Como um mês é gerado

`gerarMes(mês, mês base, anuais, cartões, investimentos)` é uma **função pura**, sem banco nem widgets, e coberta por testes:

1. Para cada **receita/despesa recorrente** vigente naquele mês, cria um lançamento com o valor da versão vigente.
2. Para cada **item anual** cujo mês do ano bate, cria um lançamento.
3. Para cada **cartão** ativo, cria uma linha de fatura com a meta vigente e valor atual zero.
4. Para cada **movimento recorrente de investimento** vigente, cria um movimento previsto (depósito ou saque).

Cada lançamento guarda o **valor do mês base** (`baseCents`), o **valor previsto daquele mês** (`plannedCents`, começa igual ao base) e o **valor realizado** (`actualCents`, vazio até confirmar), além da origem (`sourceType` + `sourceId`).

**Quando o mês é gravado**

- **Mês atual:** gerado na primeira abertura do app no mês.
- **Meses passados sem uso:** se o usuário ficou sem abrir o app, os meses entre o último gerado e o atual são gerados ao abrir, com tudo "previsto", para ele confirmar depois.
- **Meses futuros:** ficam como **projeção** (calculados, não gravados). Viram mês gerado só quando o usuário altera algo neles (ex.: "em março o curso sobe") ou quando chegam.
- **Antes da instalação:** o primeiro mês é o mês do onboarding. Não há meses anteriores a ele.

**Virada de mês (proposta D5):** automática. Não existe "fechar mês". O app sempre abre no mês atual. Se o mês anterior ficou com itens sem confirmar, o Início mostra um aviso ("4 itens de novembro sem confirmação") com atalho.

### 3.2 Estados de um lançamento

| Estado | Regra | Na tela |
|---|---|---|
| **Previsto** | ainda não confirmado, `plannedCents == baseCents` | cinza, valor previsto |
| **Alterado** | ainda não confirmado, `plannedCents != baseCents` (mudou só neste mês) | valor novo e o do mês base riscado |
| **Confirmado** | `actualCents` preenchido e igual ao do mês base | ✓ |
| **Ajustado** | `actualCents` preenchido e diferente do mês base | ✓ com o valor do mês base riscado |
| **Não ocorreu** | o usuário marcou que não houve neste mês (ex.: férias da escola) | riscado, fora dos totais |

No banco ficam só `status` (`pending`, `done`, `skipped`) e os valores. "Alterado" e "Ajustado" são **derivados** pela comparação com `baseCents`, então nunca ficam inconsistentes.

**Interação padrão (Receitas e Despesas):** tocar no item abre um painel com o valor já preenchido. **Confirmar** com um toque se não mudou; se mudou, edita e confirma. Um deslize para o lado confirma direto. Também dá para só **alterar o previsto** sem confirmar (ex.: "o boleto deste mês veio mais caro, pago dia 20").

### 3.3 Editar o mês base com meses já gerados (proposta D6)

Toda edição do mês base pergunta **"Aplicar a partir de:"**, com o **mês atual** como padrão (dá para escolher um mês futuro).

- Os valores recorrentes têm **vigência**: editar o valor cria uma nova versão com `validFrom = mês escolhido`, e a anterior ganha `validTo = mês anterior`. Assim o histórico e as projeções continuam corretos.
- **Meses passados nunca mudam.** O histórico é o que aconteceu.
- **Meses já gerados a partir do mês escolhido:** são atualizados só os lançamentos daquela origem que ainda estão **previstos e não alterados**. Os confirmados, ajustados, alterados e "não ocorreu" são preservados.
- **Item novo:** entra nos meses gerados a partir do mês escolhido, como previsto.
- **Item encerrado** (ex.: acabou o financiamento): ganha `validTo`. Some dos meses gerados a partir do mês escolhido só se ainda estiver previsto e sem alteração. Itens não são apagados do banco, para não quebrar o histórico.
- **Projeções** refletem a mudança automaticamente, porque são recalculadas.

A mesma regra vale para metas de cartão, itens anuais e movimentos recorrentes de investimento.

### 3.4 Resumo do mês (regras em Dart puro)

- **Receitas:** previsto (soma do previsto dos itens não confirmados + realizado dos confirmados) e recebido (só confirmados).
- **Despesas:** mesma lógica. Para **fatura de cartão em aberto**, o previsto é `max(valor atual, meta)`, uma previsão conservadora: enquanto a fatura não chega à meta, o app conta a meta.
- **Investimentos:** aporte líquido = depósitos − saques.
- **Sobra prevista** = receitas previstas − despesas previstas − aporte líquido previsto.
- **Sobra realizada** = receitas recebidas − despesas pagas − aporte líquido confirmado.
- "Não ocorreu" fica fora de tudo.

Cada mês é independente (a sobra não passa para o mês seguinte) até o Neto decidir (pergunta 3, seção 13).

## 4. Fluxo de cada aba

O **mês selecionado** é um estado global compartilhado pelas abas 1 a 4: um cabeçalho com `‹ dezembro de 2026 ›` (setas e deslize lateral) e um atalho "Hoje". Ao abrir o app, ele volta sempre para o mês atual. Meses futuros mostram a faixa "Projeção".

### 4.1 Início

- Abre sempre no mês atual.
- **Cartão de resumo:** sobra prevista e realizada, receitas (recebido/previsto) e despesas (pago/previsto).
- **Cartões de crédito:** uma barra por cartão (fatura atual vs. meta, com verde / amarelo a partir de 80% / vermelho acima da meta), dias até o fechamento e atalho para atualizar o valor.
- **Pendências:** itens previstos com data já passada no mês e itens do mês anterior sem confirmação.
- **Investimentos:** total investido e aporte do mês.
- **Mês passado:** histórico só de leitura por padrão, com botão "Editar" (permite corrigir). **Mês futuro:** projeção, e qualquer alteração gera o mês.

### 4.2 Receitas

- Lista do mês: recorrentes (do mês base), anuais do mês e avulsas, com o estado de cada uma e o total recebido/previsto no topo.
- Ações: confirmar, ajustar e confirmar, alterar previsto, marcar "não ocorreu", desfazer confirmação.
- **+ Receita avulsa** (só neste mês, ex.: um freela).
- Atalho "Editar no mês base", que leva para Configurações.

### 4.3 Despesas

- Mesma estrutura das Receitas, com duas seções: **Cartões de crédito** no topo e **Contas** (recorrentes, anuais e avulsas).
- **Fatura do cartão:** o usuário atualiza o **valor total** quantas vezes quiser durante o ciclo. Há também o botão **"+ Somar compra"**, que soma um valor ao total sem guardar a compra (rápido, sem virar um app de lançamentos). A meta do mês vem do cartão e pode ser alterada só para aquele mês.
- Depois do dia de fechamento, a fatura aparece como **fechada**, e o usuário confirma o valor final (fica "Confirmado" ou "Ajustado" em relação à meta).
- **+ Despesa avulsa** (ex.: conserto do carro).

### 4.4 Investimentos

- **Topo:** total investido (soma do valor atual de cada investimento).
- **Por investimento:** valor atual, movimento previsto no mês (depósito ou saque recorrente), confirmar/ajustar/não ocorreu e **"Atualizar saldo"** (o usuário informa o valor que vê na corretora; sem cotação automática, porque o app é offline).
- **Valor atual** = último saldo informado + depósitos − saques confirmados depois dele. O **rendimento** do período é a diferença entre o saldo informado e o saldo esperado pelos movimentos.
- Depósito ou saque avulso no mês.

### 4.5 Configurações

- **Mês base:** receitas recorrentes, despesas recorrentes e movimentos recorrentes de investimento (criar, editar valor com "aplicar a partir de", encerrar e reordenar).
- **Cartões:** de 1 a 5, com nome, cor, **dia de fechamento**, dia de vencimento e meta mensal.
- **Itens anuais:** nome, receita/despesa, mês do ano e valor.
- **Investimentos:** nome e saldo inicial.
- **Backup:** exportar, restaurar e data do último backup.
- **Sobre:** versão, política de privacidade (também offline) e ajuda rápida do método.

### 4.6 Onboarding (primeira abertura)

Assistente curto, com tudo editável depois: (1) receitas fixas → (2) despesas fixas → (3) cartões com fechamento e meta → (4) investimentos (opcional) → (5) anuais (opcional). No fim, o mês atual é gerado e o app abre no Início.

## 5. Cartão de crédito: fechamento vs. mês-calendário (proposta D3)

**Proposta para o MVP:** o app trabalha com **mês-calendário**. Cada cartão tem o **seu** dia de fechamento, e a **fatura de um mês é a que fecha naquele mês**.

- Ciclo da fatura de dezembro de um cartão que fecha dia 10: de 11/nov a 10/dez. O app mostra "fecha em 3 dias" e, depois do fechamento, "fechada".
- A fatura conta como despesa do **mês em que fecha**, ou seja, do mês em que o gasto foi feito. É o que bate com a ideia de "meta de gastos no cartão por mês" e com "atualizar a fatura ao longo do mês".
- **Dia de fechamento 29, 30 ou 31:** nos meses mais curtos, usa o último dia do mês.
- O dia de vencimento é só informativo no MVP (lembrete visual).

**Alternativa (se o Neto preferir):** a fatura conta no **mês em que vence** (visão de caixa: "o salário de dezembro paga a fatura que vence em dezembro"). Muda pouco no modelo (é só a regra de qual mês recebe a fatura), mas muda o significado da meta. **É a pergunta 1 da seção 13.**

## 6. Compras parceladas (proposta D4)

**MVP: sem controle de parcelas.** O usuário atualiza o total da fatura, que já inclui as parcelas daquele mês. Nada a modelar, e funciona.

**Pós-MVP (v1.1):** "Compromissos parcelados" por cartão (descrição, valor da parcela, primeiro mês e número de parcelas). Eles **não somam na fatura** (o usuário continua informando o total); servem para mostrar, em cada mês, quanto da meta **já está comprometido**, e para que a projeção dos meses futuros use `max(meta, parcelas)`. É uma tabela nova e não muda o resto do modelo.

## 7. Modelo de dados

Regras gerais: **dinheiro em centavos (`int`)**; mês como `int` no formato `yyyymm`; nada é apagado de verdade quando tem histórico (usa `archivedAt` ou `validTo`); ids inteiros autoincrementais.

```
RecurringItem 1──N RecurringItemVersion
Card          1──N CardGoalVersion
Investment    1──N RecurringInvestmentMoveVersion
Month         1──N MonthEntry          (receitas, despesas, faturas)
Month         1──N InvestmentMove
Investment    1──N InvestmentMove
Investment    1──N InvestmentBalance   (saldo informado)
AnnualItem, Card, RecurringItem ──(origem)── MonthEntry
```

| Tabela | Campos principais |
|---|---|
| `recurring_items` | id, kind (`income`/`expense`), name, sortOrder, archivedAt |
| `recurring_item_versions` | id, itemId, amountCents, dueDay (opcional), validFrom, validTo |
| `annual_items` | id, kind, name, monthOfYear (1–12), amountCents, validFromYear, validToYear |
| `cards` | id, name, color, closingDay, dueDay, sortOrder, archivedAt |
| `card_goal_versions` | id, cardId, goalCents, validFrom, validTo |
| `months` | monthKey (PK, `yyyymm`), generatedAt |
| `month_entries` | id, monthKey, kind (`income`/`expense`/`card`), sourceType (`recurring`/`annual`/`card`/`oneOff`), sourceId, name (cópia), baseCents, plannedCents, actualCents, goalCents (só cartão), status (`pending`/`done`/`skipped`), dueDay, updatedAt, note |
| `investments` | id, name, initialBalanceCents, startMonth, sortOrder, archivedAt |
| `recurring_investment_move_versions` | id, investmentId, direction (`deposit`/`withdraw`), amountCents, validFrom, validTo |
| `investment_moves` | id, investmentId, monthKey, direction, sourceType, baseCents, plannedCents, actualCents, status |
| `investment_balances` | id, investmentId, monthKey, balanceCents, informedAt |
| `app_settings` | chave/valor: firstMonth, onboardingDone, lastBackupAt |

Notas:

- `month_entries.name` é **cópia**: renomear um item do mês base não reescreve o histórico.
- Índices únicos em `(monthKey, sourceType, sourceId)` evitam lançamento duplicado ao gerar o mês duas vezes.
- O limite de 5 cartões é regra de domínio, validada no repositório e na interface.
- O esquema do banco tem versão e migrações testadas desde a versão 1.

## 8. Arquitetura recomendada

### 8.1 Banco local — **Drift (SQLite)** · proposta D2

- O modelo é **relacional** (versões, origens, meses) e precisa de **transações** (gerar um mês e aplicar a edição do mês base são operações atômicas).
- **Consultas reativas** (`watch`): a tela se atualiza sozinha quando um lançamento muda.
- **Migrações com ferramentas de teste** (dump do esquema e teste de migração entre versões): essencial num app sem servidor, em que o banco do usuário é o único dado que existe.
- Tipagem forte e SQL verificado em tempo de compilação.
- Por que não as outras: `sqflite` exige SQL à mão sem tipagem nem reatividade; Hive CE e similares são chave-valor e não servem bem para consultas por mês com relações e migrações.
- Custo: geração de código (`build_runner`). Aceitável.

### 8.2 Gerenciamento de estado — **Riverpod** (`flutter_riverpod`) · proposta D1

- **Injeção de dependência** simples: o banco e os repositórios são providers e, nos testes, são trocados por um banco em memória.
- Combina com o Drift: `StreamProvider` sobre as consultas reativas e `family` por mês (`monthSummaryProvider(202612)`).
- O **mês selecionado** vira um provider global, consumido pelas abas 1 a 4.
- Lógica fora dos widgets, testável sem Flutter.
- Sugestão: sem o gerador de código do Riverpod no início (o Drift já usa codegen); dá para adotar depois.
- Alternativa mais enxuta: `ValueNotifier` com injeção manual. Serve no começo, mas a quantidade de telas que dependem do mesmo mês e do mesmo banco favorece o Riverpod.

### 8.3 Navegação

- `NavigationBar` (Material 3) com 5 destinos e `IndexedStack`, para preservar o estado e a rolagem de cada aba.
- Telas de detalhe e edição com `Navigator.push` e bottom sheets.
- **Sem `go_router`:** não há web nem deep links, então seria uma dependência sem ganho. Dá para adotar se surgirem notificações com destino.

### 8.4 Estrutura de pastas

```
lib/
  main.dart
  app/            # MaterialApp, tema, locale pt-BR, shell com as 5 abas
  core/
    money/        # Money (centavos), formatação e parsing em R$
    month/        # MonthKey (yyyymm), navegação entre meses, dias de fechamento
  domain/         # Dart puro, SEM Flutter e SEM Drift
    models/       # entidades imutáveis
    rules/        # month_generator, month_summary, card_cycle,
                  # base_edit_propagation, investment_balance
  data/
    db/           # tabelas Drift, DAOs, migrações
    repositories/ # converte Drift ↔ domínio; transações
    backup/       # exportar e importar JSON
  features/
    home/  incomes/  expenses/  investments/  settings/  onboarding/
                  # cada uma com screens/, widgets/ e providers
test/
  domain/         # testes unitários das regras (a maior parte dos testes)
  data/           # repositórios com banco em memória; migrações
  features/       # widget tests dos fluxos críticos
```

### 8.5 Testes

- **Domínio (prioridade máxima):** geração do mês, propagação de edições do mês base (cada combinação de estado), resumo do mês, ciclo de fatura (incluindo dias 29–31 e fevereiro), saldo de investimento e conversões de dinheiro.
- **Dados:** repositórios com `NativeDatabase.memory()`, idempotência da geração do mês, transações e **testes de migração** a cada mudança de esquema.
- **Backup:** exportar → importar → comparar (ida e volta sem perda).
- **Widget:** confirmar um item, atualizar a fatura, navegar entre meses e onboarding.
- `flutter analyze` e `flutter test` antes de cada commit (já é regra do `AGENTS.md`).

### 8.6 Dependências previstas (todas offline)

`drift`, `drift_flutter`, `path_provider`, `flutter_riverpod`, `intl` (pt-BR e R$), `share_plus` (exportar backup pela folha de compartilhamento do sistema), `file_picker` (restaurar). Fontes no próprio app, sem download em tempo de execução. Nenhuma exige a permissão `INTERNET`. Confira isso em cada dependência nova.

## 9. Backup e exportação (proposta D8)

- **MVP:** backup em **JSON** com tudo (`schemaVersion`, `appVersion`, `exportedAt` e todas as tabelas). Arquivo `carteira-educada-AAAA-MM-DD.json`.
- **Exportar:** pela folha de compartilhamento do sistema. O usuário escolhe onde salvar (Arquivos, Drive, e-mail). O app não usa a rede: quem envia é o sistema.
- **Restaurar:** escolher o arquivo → validar a versão → mostrar um resumo ("3 cartões, 14 meses, …") → confirmar → **backup automático do estado atual** → substituir tudo numa transação.
- **Lembrete:** se o último backup tiver mais de 30 dias, um aviso discreto no Início.
- **Backup do sistema:** o banco fica na pasta de dados do app e entra no backup do iCloud e no Auto Backup do Android. Manter isso ativo e explicar na ajuda. É uma rede de segurança que não depende do app.
- **Sem criptografia no MVP**: o arquivo fica sob controle do usuário. Pós-MVP: exportação **CSV** por mês (para planilha) e bloqueio do app com biometria ou PIN.

## 10. Monetização nas lojas (proposta D7)

**Proposta: app pago na loja (R$ 19,90), sem compras dentro do app.**

- Alinhado com o 100% offline: sem biblioteca de compras, sem validação de recibo e sem tela de bloqueio. A loja cuida do pagamento, do reembolso e da reinstalação.
- A comissão da loja costuma ser de 15% para quem fatura pouco (programas de pequenas empresas da Apple e do Google, mediante inscrição). Ainda incidem impostos. Vale confirmar com um contador.
- No iOS, ativar o **Compartilhamento Familiar** é um bom argumento de venda.
- **Contras:** app pago converte menos que app gratuito (sem teste), e no Android o APK pode ser copiado. É aceitável para a escala inicial.
- **Alternativa (avaliar depois de medir):** download grátis com limite (ex.: só o mês atual e 1 cartão) e desbloqueio único por compra no app. Converte mais, mas exige `in_app_purchase`, restauração de compra e testes nas duas lojas.
- Ficha da loja: "Dados não coletados" (Apple) e "nenhum dado coletado nem compartilhado" (Google), que viram argumento de venda.

## 11. Escopo: MVP vs. depois

**MVP (1.0)**

- Onboarding; 5 abas; seletor de mês com passado e projeção.
- Mês base com vigência; itens anuais; geração automática do mês; estados previsto/alterado/confirmado/ajustado/não ocorreu; lançamentos avulsos.
- 1 a 5 cartões com fechamento, meta, atualização do total e "+ Somar compra".
- Investimentos com movimentos recorrentes, saldo informado e total investido.
- Resumo do mês e pendências.
- Backup e restauração em JSON; lembrete de backup.
- pt-BR, R$, tema claro e escuro seguindo o sistema.

**Depois (por prioridade sugerida)**

1. Compromissos parcelados por cartão (v1.1).
2. Notificações locais (fechamento do cartão, itens a confirmar). Offline, via agendamento local.
3. Exportação CSV e relatório anual (gráfico de sobra e de faturas vs. meta).
4. Bloqueio com biometria ou PIN.
5. Provisão de anuais (guardar 1/12 por mês para o IPVA).
6. Categorias e lançamento detalhado de compras na fatura.
7. Widget na tela inicial do celular.

## 12. Riscos

| Risco | Mitigação |
|---|---|
| A propagação de edições do mês base gera inconsistência | Regra única em Dart puro, coberta por testes de cada estado; vigência em vez de sobrescrever |
| Perda de dados (sem nuvem) | Backup JSON, lembrete, backup do sistema e testes de migração |
| Migração de banco quebra em produção | Esquema versionado no Drift e teste de migração de todas as versões publicadas |
| Ambiguidade de qual mês recebe a fatura | Decisão D3 antes da modelagem; a regra fica isolada em `card_cycle` |
| App pago com pouca venda e pouca descoberta | Ficha forte (privacidade, sem assinatura), público da planilha Carteira Educada e opção de freemium depois |
| A visão nova diverge da planilha original | Revisar a planilha (Fase 1) antes de fechar a modelagem |
| Aumento de escopo (virar um app de lançamentos) | Manter o "+ Somar compra" sem itemizar no MVP |
| Datas: dias 29–31, fevereiro e fuso | Mês como `yyyymm` inteiro, datas sem hora e testes de borda |
| Recusa na loja | Política de privacidade simples, sem coleta e sem permissões desnecessárias |

## 13. Perguntas para o Neto

1. **Fatura:** a fatura de dezembro é a que **fecha** em dezembro (gastos do mês, proposta) ou a que **vence** em dezembro?
2. **Fechamento:** um dia de fechamento **por cartão** (proposta) ou um único para todos?
3. **Sobra:** a sobra de um mês passa para o seguinte (saldo acumulado) ou cada mês é independente (proposta para o MVP)?
4. **Anuais:** entram inteiros no mês (proposta) ou também provisionados em 1/12 por mês?
5. **Investimentos:** o aporte conta como saída no resumo do mês (proposta)? O valor atual informado à mão, sem cotação, atende?
6. **Planilha:** pode enviar a planilha Carteira Educada? Ela pode ter regras que este documento não cobre.
7. **Venda:** pago direto, sem teste grátis (proposta)? Preço de R$ 19,90 nas duas lojas?
8. **Identificadores (D9):** você é dono do domínio `carteiraeducada.com.br`? Os ids do app não mudam depois de publicados.
