# Estratégia de produto e arquitetura — Carteira Educada

> Versão 5 · 2026-12-03 · Atualizada para a reorganização 0.7.0 (`REORGANIZACAO_0_7.md`). Incorpora as **decisões definitivas do Neto** (✅), inclusive D1, D2 e D12 a D15, e a leitura da planilha original.
> Este documento não contém código do app. O que está marcado como 🟦 **proposta** só vale depois do OK do Neto (veja a tabela de decisões no `ROADMAP.md`).

## 1. Proposta de valor e público

**Em uma frase:** a organização financeira do mês em um app que já sabe quais são as suas contas. Você só confirma o que aconteceu.

O usuário monta **uma vez** o seu **mês base** (salário, aluguel, escola, assinaturas, cartões com meta). Todo mês o app já abre preenchido. O trabalho do usuário passa a ser **marcar o que foi executado** ("recebi", "paguei"), **ajustar** o que mudou naquele mês e **atualizar a fatura** de cada cartão para ver se está dentro da meta. A sobra do que foi executado entra no investimento e a falta sai dele.

**Diferenciais**

- **Sem conta, sem login e sem assinatura.** Funciona sem internet (só o botão "Atualizar Selic" a usa). Os dados nunca saem do aparelho, a não ser que o usuário exporte um backup.
- **Pagamento único** (~R$ 19,90), sem compras no app. A maior parte dos apps de finanças do mercado cobra assinatura, pede cadastro ou conexão com o banco.
- **Método simples (mês base + confirmação)** em vez de anotar cada gasto. Leva poucos minutos por semana.
- **Meta por cartão de crédito**, que é onde o orçamento costuma estourar.
- **Visão de futuro:** os próximos meses aparecem já preenchidos, com as despesas anuais (IPVA, IPTU, matrícula) no mês certo, e podem ser editados para programar receitas e despesas futuras.

**Público principal**

- Pessoas com renda previsível (CLT, servidor, autônomo com receita regular) e um ou mais cartões, que hoje usam planilha (inclusive a própria Carteira Educada), caderno ou nada.
- Quem desistiu de apps que exigem lançar cada gasto ou que pedem acesso ao banco.
- Quem valoriza privacidade e não quer assinatura.

**Fora do público (por enquanto):** controle de empresa, de vários usuários ou de casal com aparelhos sincronizados (exigiria nuvem), e quem quer importação automática de extrato.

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
| **Mês base** | Modelo com as receitas recorrentes, despesas recorrentes e cartões (com meta e dia de pagamento). Vale para todos os meses. |
| **Item anual** | Receita ou despesa que acontece uma vez por ano em um mês fixo (13º salário, IPVA, IPTU, seguro, matrícula). Entra **inteiro** no mês dele. |
| **Mês** | Um mês-calendário (ex.: dezembro de 2026), identificado por `ano*100 + mês` (ex.: `202612`). Sempre editável. |
| **Lançamento do mês** | Uma linha do mês (receita, despesa ou fatura de cartão), gerada a partir do mês base, de um item anual ou criada à mão (avulsa ou de ajuste). |
| **Pago no cartão** | Despesa que é cobrada na fatura de um cartão. É detalhe da fatura e não soma de novo no caixa. |
| **Executado** | O que foi recebido ou pago. Só isso muda o valor investido. |
| **Depósito / saque** | Itens antigos marcados como movimento do investimento. São neutros: o dinheiro só muda de lugar. |
| **Investimento** | O saldo único do app, sempre calculado: valor inicial + receitas executadas − despesas executadas + rendimentos − prejuízos. |
| **Mês gerado** | Mês que já tem lançamentos gravados no banco. |
| **Projeção** | Mês ainda não gerado. É calculado na hora a partir do mês base e é **editável**: a primeira edição grava o mês. |

## 3. O ciclo do mês

### 3.1 Como um mês é gerado

`gerarMes(mês, mês base, anuais, cartões)` é uma **função pura**, sem banco nem widgets, e coberta por testes:

1. Para cada **receita/despesa recorrente** vigente naquele mês, cria um lançamento com o valor, o dia e a forma de pagamento (caixa ou cartão X) da versão vigente.
2. Para cada **item anual** cujo mês do ano bate, cria um lançamento com o **valor inteiro**.
3. Para cada **cartão** vigente, cria **um** lançamento de fatura, com a meta, o dia de pagamento do cartão e o valor real vazio.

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

**Dia e data (✅):** cada cartão e cada despesa tem o **seu próprio dia**, definido no mês base e alterável em cada mês (o da fatura, só no mês base). Em meses mais curtos, os dias 29, 30 e 31 viram o último dia do mês. Receitas também podem ter um dia (opcional). Itens avulsos têm a data informada na hora.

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

### 3.5 Valor investido (✅ D23)

Valor no fim do mês = valor inicial + receitas executadas − despesas executadas − faturas pagas + rendimentos − prejuízos, do mês inicial até ele. **Não existe fechamento do mês:** como o valor é sempre calculado, não há o que conferir ou reabrir.

## 4. Fluxo de cada aba

Início, Mês atual e Investimentos dividem o **mês selecionado**: `‹ dezembro de 2026 ›`, com setas, deslize e atalho "Hoje", sem limite no passado nem no futuro. Ao abrir, o app mostra o mês atual.

### 4.1 Início

Cards expansíveis. **Só o valor atual das faturas é editável.**

- **Metas dos cartões:** barra geral e uma por cartão (verde, amarelo a partir de 80%, vermelho acima da meta).
- **Despesas gerais** (sem as faturas) e **Receitas totais:** o total e, expandido, cada item.
- **Resumo do mês** (seção 3.4).
- Lembrete de backup, depois de 30 dias sem exportar.

### 4.2 Mês atual

Receitas previstas, receitas avulsas, cartões (meta e fatura do mês), despesas previstas e despesas avulsas. É onde se ajusta, executa, remove e adiciona. Cada seção mostra o total e pode ser recolhida; no topo fica o total geral.

### 4.3 Mês base

Cartões (apelido, final, meta e dia de pagamento), despesas fixas, receitas fixas e meta de investimento mensal, com o total de cada seção, como em Mês atual. Toda edição tem "Aplicar a partir de" (seção 3.3).

### 4.4 Investimentos

- **Valor no mês** e de onde ele vem. Não é editável.
- **Rendimentos e prejuízos** do mês.
- **Projeção** de patrimônio e renda passiva em 1, 5, 10, 20 e 30 anos, com juros compostos mensais, a meta de investimento e a taxa anual editável.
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

- O usuário atualiza o **valor atual** quantas vezes quiser, no Início ou em Mês atual. Só em Mês atual ela é marcada como paga.
- **Em aberto**, conta no gasto previsto pelo maior entre a meta e o valor atual. **Paga**, vale o real, mesmo abaixo da meta (D14).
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

### 8.1 Banco local — **Drift (SQLite)** · ✅ D2

- O modelo é **relacional** (versões, origens, meses) e precisa de **transações** (gerar um mês e aplicar a edição do mês base são operações atômicas).
- **Consultas reativas** (`watch`): a tela se atualiza sozinha quando um lançamento muda.
- **Migrações com ferramentas de teste** (dump do esquema e teste de migração entre versões): essencial num app sem servidor, em que o banco do usuário é o único dado que existe.
- Tipagem forte e SQL verificado em tempo de compilação.
- Por que não as outras: `sqflite` exige SQL à mão sem tipagem nem reatividade; Hive CE e similares são chave-valor e não servem bem para consultas por mês com relações e migrações.
- Custo: geração de código (`build_runner`). Aceitável.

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

## 9. Backup e exportação (✅ D8)

- **Um arquivo só (✅ D20):** o mesmo JSON serve de backup, de restauração e de conversa com a IA que a pessoa já usa. O arquivo leva o nome do relatório ativo, no formato v3 (`versaoFormato`), com instruções para a IA e todas as seções descritas, mesmo vazias.
- **Exportar:** pela folha de compartilhamento do sistema. O usuário escolhe onde salvar ou para qual app enviar. Quem envia é o sistema, não o app.
- **Importar (✅ D21):** escolher o arquivo → validar → mostrar o **resumo do relatório** (itens por seção e avisos) → confirmar → criar um **relatório novo** numa transação → perguntar se ele passa a ser o ativo. Arquivo inválido nunca é aplicado: os erros podem ser copiados para a IA.
- **Regras da importação:** o arquivo é o relatório inteiro, sem mescla. Seção ausente fica vazia, com aviso. Do mês atual em diante, o previsto sem alteração segue o mês base do arquivo; o resto prevalece como veio. Os formatos v1 e v2 continuam aceitos e são convertidos.
- **Catálogo:** campo novo no app entra em `lib/domain/rules/backup_schema.dart`, que gera as descrições, a validação e o resumo da importação.
- **Lembrete:** se o último backup tiver mais de 30 dias, um aviso discreto no Início.
- **Backup do sistema:** o banco fica na pasta de dados do app e entra no backup do iCloud e no Auto Backup do Android. Manter isso ativo e explicar na ajuda. É uma rede de segurança que não depende do app.
- **Sem criptografia no MVP**: o arquivo fica sob controle do usuário. Pós-MVP: exportação **CSV** por mês (para planilha) e bloqueio do app com biometria ou PIN.

## 10. Monetização nas lojas (✅ D7)

**App pago direto na loja, por cerca de R$ 19,90, sem teste grátis e sem compras dentro do app.**

- Alinhado com o app offline: sem biblioteca de compras, sem validação de recibo e sem tela de bloqueio. A loja cuida do pagamento, do reembolso e da reinstalação.
- A comissão da loja costuma ser de 15% para quem fatura pouco (programas de pequenas empresas da Apple e do Google, mediante inscrição). Ainda incidem impostos. Vale confirmar com um contador.
- No iOS, ativar o **Compartilhamento Familiar** é um bom argumento de venda.
- **Risco aceito:** app pago sem teste converte menos, e no Android o APK pode ser copiado.
- Ficha da loja: "Dados não coletados" (Apple) e "nenhum dado coletado nem compartilhado" (Google), que viram argumento de venda. A busca da Selic não envia dados da pessoa.

**Identificadores (🔶 D9):** ainda não há domínio. Android e iOS usam o identificador **provisório** `com.example.carteiraeducada`. O Google Play não aceita o prefixo `com.example`, o que impede publicar com ele por engano. O definitivo precisa ser escolhido antes de registrar o app nas lojas, porque não muda depois de publicado.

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
