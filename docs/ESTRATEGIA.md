# Estratégia de produto e arquitetura — Carteira Educada

> Versão 4 · 2026-12-03 · Incorpora as **decisões definitivas do Neto** (✅), inclusive D1, D2 e D12 a D15, e a leitura da planilha original.
> Este documento não contém código do app. O que está marcado como 🟦 **proposta** só vale depois do OK do Neto (veja a tabela de decisões no `ROADMAP.md`).

## 1. Proposta de valor e público

**Em uma frase:** a organização financeira do mês em um app que já sabe quais são as suas contas. Você só confirma o que aconteceu.

O usuário monta **uma vez** o seu **mês base** (salário, aluguel, escola, assinaturas, cartões com meta). Todo mês o app já abre preenchido. O trabalho do usuário passa a ser **confirmar** ("recebi", "paguei"), **ajustar** o que mudou naquele mês, **atualizar a fatura** de cada cartão para ver se está dentro da meta e **fechar o mês**: a sobra vai para o investimento e o déficit sai dele.

**Diferenciais**

- **Sem conta, sem login, sem internet e sem assinatura.** Os dados nunca saem do aparelho, a não ser que o usuário exporte um backup.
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
| O Patrimônio tem taxa de 10% a.a. e projeções de 1 a 30 anos | Projeções de patrimônio ficam no pós-MVP |
| O catálogo de receitas e despesas é vivo e há seções para itens não previstos | O mês aceita **itens avulsos** sem alterar o mês base |

### 2.2 Conceitos

| Termo | Significado |
|---|---|
| **Relatório** | Uma estrutura completa e isolada do app: configurações, investimento, mês base, meses e lançamentos. As abas mostram o relatório **ativo**. Relatórios nunca se mesclam (D21). |
| **Mês base** | Modelo com as receitas recorrentes, despesas recorrentes e cartões (com meta e dia de pagamento). Vale para todos os meses. |
| **Item anual** | Receita ou despesa que acontece uma vez por ano em um mês fixo (13º salário, IPVA, IPTU, seguro, matrícula). Entra **inteiro** no mês dele. |
| **Mês** | Um mês-calendário (ex.: dezembro de 2026), identificado por `ano*100 + mês` (ex.: `202612`). Fica **aberto** até ser **fechado**. |
| **Lançamento do mês** | Uma linha do mês (receita, despesa ou fatura de cartão), gerada a partir do mês base, de um item anual ou criada à mão (avulsa ou de ajuste). |
| **Pago no cartão** | Despesa que é cobrada na fatura de um cartão. É detalhe da fatura e não soma de novo no caixa. |
| **Depósito / saque** | Depósito no investimento é lançado como **despesa**; saque do investimento, como **receita**. Os dois são marcados como movimento do investimento. |
| **Investimento** | O saldo único do app (não há reserva de emergência): valor inicial, resultado dos meses fechados e rendimentos. Perda entra como despesa extra. |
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
- **Meses passados sem uso:** se o usuário ficou sem abrir o app, os meses entre o último gerado e o atual são gerados ao abrir, com tudo "previsto", para ele conferir e fechar em ordem.
- **Meses futuros (✅ D15):** aparecem calculados a partir do mês base e **podem ser editados** como qualquer outro. A pessoa pode programar receitas e despesas futuras (ex.: "em março o curso sobe", "em julho tem a viagem"). Um mês futuro editado **passa a ser gravado**; até lá, segue o mês base.
- **Primeiro mês:** é o mês da instalação (ou o que o usuário escolher nas Configurações). O valor investido inicial é o saldo no começo dele. Meses anteriores podem ser vistos e editados, mas não contam no investimento nem fecham.

**Virada de mês (✅ D5):** o app abre sempre no mês atual, mesmo com meses anteriores abertos, e avisa no Início ("novembro ainda não foi fechado"). A virada **não fecha** o mês: fechar é uma ação do usuário (seção 3.5).

### 3.2 Estados de um lançamento

O checkbox é **status** (confirmado/pago), como na planilha. Ele **não filtra a soma**.

| Estado | Regra | Na tela | Soma no mês? |
|---|---|---|---|
| **Previsto** | não confirmado, sem alteração | cinza | sim |
| **Alterado** | não confirmado, com previsto ou real diferente do mês base | valor novo e o do mês base riscado | sim |
| **Confirmado** | confirmado com o valor do mês base | ✓ | sim |
| **Ajustado** | confirmado com valor diferente do mês base | ✓ com o valor do mês base riscado | sim |
| **Não ocorreu** | o usuário marcou que não houve neste mês (ex.: férias da escola) | riscado | não |

O **valor de um lançamento** é sempre `actualCents ?? plannedCents`. No banco ficam só `status` (`pending`, `done`, `skipped`) e os valores. "Alterado" e "Ajustado" são **derivados** pela comparação com `baseCents`.

**Interação padrão (Receitas e Despesas):** tocar no item abre um painel com o valor e a data já preenchidos. **Confirmar** com um toque se não mudou; se mudou, edita e confirma. Um deslize para o lado confirma direto. Também dá para só **alterar o previsto** sem confirmar (ex.: "o boleto deste mês veio mais caro, pago dia 20").

**Dia e data (✅):** cada cartão e cada despesa tem o **seu próprio dia**, definido no mês base e alterável em cada mês. Em meses mais curtos, os dias 29, 30 e 31 viram o último dia do mês. Receitas também podem ter um dia (opcional). Itens avulsos têm a data informada na hora.

**Mês em que conta (✅ para a fatura; vale igual para as outras despesas):** o pagamento conta no **mês em que é pago**. Se a data confirmada cair em outro mês, o lançamento passa para esse mês. Ele guarda o mês de origem (`referenceMonthKey`) para não ser gerado de novo, e o mês de destino pode então mostrar dois pagamentos do mesmo item (o atrasado e o dele). Se o destino estiver fechado, ele é reaberto (seção 3.5).

### 3.3 Editar o mês base com meses já gerados (✅ D6)

Toda edição do mês base pergunta **"Aplicar a partir de:"**, com o **mês atual** como padrão (dá para escolher um mês futuro).

- Os valores recorrentes têm **vigência**: editar valor, dia, forma de pagamento ou meta cria uma nova versão com `validFrom = mês escolhido`, e a anterior ganha `validTo = mês anterior`. Assim o histórico e as projeções continuam corretos.
- **Meses fechados nunca mudam.** Se o mês atual já foi fechado, o padrão passa para o primeiro mês aberto.
- **Meses já gerados a partir do mês escolhido:** são atualizados só os lançamentos daquela origem que ainda estão **previstos e não alterados**. Os demais são preservados.
- **Item novo:** entra nos meses gerados a partir do mês escolhido, como previsto.
- **Item encerrado** (ex.: acabou o financiamento): ganha `validTo`. Some dos meses gerados a partir do mês escolhido só se ainda estiver previsto e sem alteração. Itens com histórico não são apagados do banco.
- **Projeções** refletem a mudança automaticamente, porque são recalculadas.

A mesma regra vale para cartões (meta e dia) e itens anuais.

**Na versão 0.2.0:** a edição do mês base vale sempre a partir do mês atual (sem escolher o mês) e altera o próprio item, sem guardar versões. Meses gravados e abertos (o atual e os futuros) recebem a mudança só nos lançamentos intocados; meses anteriores e fechados ficam como estão.

**Itens não previstos:** o catálogo é vivo. Cada mês aceita receitas e despesas **avulsas**, numa seção própria ("Não previstos"), **sem alterar o mês base**.

### 3.4 Resumo do mês (regras em Dart puro)

- **Receitas** = soma do valor de todas as receitas, confirmadas ou não, **incluindo os saques** do investimento.
- **Despesas** = soma do valor das despesas pagas fora do cartão, **incluindo os depósitos** no investimento, **mais as faturas**. Despesas "pagas no cartão X" **não entram**: já estão na fatura.
- **Saldo do mês** = receitas − despesas. Positivo é **sobra**; negativo é **déficit**.
- **Variação do investimento no fechamento** = saldo do mês + depósitos − saques.
- "Não ocorreu" fica fora de tudo.
- O app mostra também o andamento ("recebido" e "pago" até agora), que é só informativo.

Exemplo: salário de R$ 5.000, contas de R$ 3.000 e depósito de R$ 500. Despesas = R$ 3.500, sobra = R$ 1.500 e o investimento sobe R$ 2.000 (o depósito mais a sobra).

**A sobra não passa para o mês seguinte** (✅): toda sobra vai para o investimento e todo déficit sai dele. Cada mês começa do zero.

### 3.5 Fechar o mês

✅ Toda sobra vai para o investimento, todo déficit sai dele e, **se algo não bate, o app não deixa fechar o mês e sugere uma receita ou despesa extra de ajuste**.

✅ **Princípio (D15): o app é o mais livre possível.** Todo mês pode ser editado, inclusive passados, futuros e fechados. Só existem **travas lógicas**, as que impedem um resultado sem sentido:

| Trava lógica (D13) | Se falhar |
|---|---|
| O mês não é futuro (o saldo real dele ainda não existe) | "Feche quando ele chegar" |
| O mês não é anterior ao primeiro mês do app | Indica o primeiro mês, que pode ser mudado nas Configurações |
| O mês anterior (a partir do primeiro mês) está fechado, porque o saldo esperado depende dele | Indica qual mês fechar antes |
| **Conferência:** o app mostra o saldo esperado do investimento depois do fechamento e o usuário confirma, ou informa o saldo que realmente tem | Real **maior**: sugere **receita extra** de ajuste no valor da diferença. Real **menor**: sugere **despesa extra**. **Perda no investimento entra como despesa extra** (✅). Se a diferença for rendimento, lembra do botão "Adicionar rendimento" |
| O saldo do investimento não fica negativo (déficit maior que o saldo) | Sugere **receita extra** no valor que falta (ex.: um empréstimo ou uma receita esquecida) |

- Lançamentos ainda não confirmados e faturas sem valor real **não travam**: aparecem como aviso. Eles já somam no mês pelo previsto.
- O ajuste é **sugerido**, nunca criado sozinho. O usuário pode aceitar (vira um item avulso marcado como "ajuste", sem alterar o mês base) ou corrigir os lançamentos.
- O mês só fecha quando as travas passam. No fechamento, o app grava o resultado levado ao investimento e o saldo final.
- **Mês fechado continua editável.** Editar um mês fechado (ou lançar um rendimento nele) o **reabre**, junto com os meses fechados depois dele, porque o saldo esperado deles muda. O app avisa quais meses foram reabertos, e basta fechá-los de novo. Também há o botão "Reabrir mês" em qualquer mês fechado. Não existe a regra de reabrir só o último mês.
- O mês atual pode ser fechado assim que as travas passarem.

## 4. Fluxo de cada aba

O **mês selecionado** é um estado global compartilhado pelas abas 1 a 4: um cabeçalho com `‹ dezembro de 2026 ›` (setas e deslize lateral) e um atalho "Hoje". Ao abrir o app, ele volta sempre para o mês atual. Meses ainda não gravados mostram a faixa "Projeção · editar grava o mês" e meses fechados, a faixa "Fechado". Todos são editáveis.

### 4.1 Início

- Abre sempre no mês atual.
- **Metas dos cartões (no topo):** barra geral com o gasto de todos os cartões contra a soma das metas e, abaixo, uma barra por cartão (valor real vs. meta: verde, amarelo a partir de 80%, vermelho acima da meta). Tocar no cartão atualiza o valor. Sem cartão ou meta, um convite leva ao cadastro.
- **Cartão de resumo:** receitas, despesas e saldo do mês (sobra ou déficit), com o andamento de recebidos e pagos.
- **Pendências:** itens não confirmados com data já passada e meses anteriores não fechados.
- **Investimentos:** saldo atual e quanto vai entrar ou sair no fechamento.
- **Fechar mês:** abre as verificações da seção 3.5.
- **Mês passado aberto:** pode ser editado e fechado. **Mês fechado:** pode ser editado; a edição o reabre (seção 3.5). **Mês futuro:** editável; a primeira alteração grava o mês.

### 4.2 Receitas

- Lista do mês: recorrentes (do mês base), anuais do mês, saques do investimento e uma seção "Não previstos", com o estado de cada uma e o total no topo.
- Ações: confirmar, ajustar e confirmar, alterar o previsto, marcar "não ocorreu", desfazer confirmação.
- **+ Receita avulsa** (só neste mês, ex.: um freela). Pode ser marcada como **saque do investimento**.
- Atalho "Editar no mês base", que leva para Configurações.

### 4.3 Despesas

- Mesma estrutura das Receitas, com as seções **Cartões de crédito**, **Contas** (recorrentes, anuais e depósitos) e **Não previstos**, ordenáveis por dia.
- **Fatura do cartão:** é um pagamento como os outros (seção 5).
- Despesas **pagas no cartão** aparecem dentro do cartão, identificadas como detalhe da fatura.
- **+ Despesa avulsa** (ex.: conserto do carro). Pode ser paga no caixa, **paga no cartão X** ou marcada como **depósito no investimento**.

### 4.4 Investimentos

✅ Um valor inicial, informado nas Configurações. Depois disso, a aba **só muda por receitas e despesas** (sobra/déficit e depósitos/saques) e pelo botão **"Adicionar rendimento"**.

- **Topo:** saldo atual.
- **Previsão do mês aberto:** depósitos, saques, sobra ou déficit e o saldo esperado após o fechamento.
- **Extrato:** valor inicial, resultado de cada mês fechado (separando depósitos, saques e sobra/déficit) e rendimentos.
- **"Adicionar rendimento":** valor e data. Soma direto no saldo e **não** entra nas receitas nem no saldo do mês. Em mês fechado, reabre o mês. **Perda não é rendimento negativo:** entra como despesa extra no mês.
- Não há edição direta do saldo, cotação automática nem cadastro de vários investimentos.

**Saldo atual** = valor inicial + variação dos meses fechados + rendimentos.

✅ **D12:** um **saldo único chamado "Investimento"**. A planilha separa reserva de emergência e patrimônio investido; o app **não tem reserva de emergência**, nem como subdivisão.

### 4.5 Configurações

- **Mês base:** receitas e despesas recorrentes, com valor, dia, forma de pagamento (caixa ou **paga no cartão X**) e a marca de depósito ou saque. Criar, editar com "aplicar a partir de", encerrar e reordenar.
- **Cartões:** apelido, final, cor, **dia de pagamento** e meta mensal. Sem limite de quantidade. O conjunto pode mudar durante o ano: adicionar e encerrar com vigência. Ao encerrar um cartão, o app pede para trocar a forma de pagamento das despesas ligadas a ele.
- **Itens anuais:** nome, receita/despesa, mês, dia, valor e forma de pagamento.
- **Investimento:** **valor investido inicial** (o que existia no começo do primeiro mês). Mudar esse valor recalcula o saldo e reabre os meses fechados para conferir de novo.
- **Primeiro mês do app:** padrão é o mês da instalação; pode voltar até 2 anos.
- **Relatórios (✅ D21):** lista com o ativo marcado. Tocar escolhe o ativo; as ações são renomear e excluir. Qualquer um pode ser excluído; se era o ativo, o primeiro dos outros passa a ser. Excluir o único avisa que apaga todos os dados do app e deixa um "Relatório padrão" novo e vazio. O Início mostra o nome do ativo.
- **Backup e conversa com IA:** exportar o relatório ativo, importar um arquivo como relatório novo e data do último backup.
- **Sobre:** versão, política de privacidade (também offline) e ajuda rápida do método.

### 4.6 Onboarding (primeira abertura)

Pede **só o valor investido inicial** (pode ficar em branco) e abre o app no Início. O primeiro mês é o atual, editável em Configurações. Receitas, despesas e cartões são cadastrados depois, em Configurações.

## 5. Cartão de crédito (✅)

**A fatura é um pagamento como qualquer outro:** paga **uma vez no mês**, na **data que o usuário escolhe**, e **conta no mês em que é paga**, junto com os outros pagamentos.

- Cada cartão tem o **seu dia de pagamento**, que preenche a data de cada mês e pode ser trocado.
- O app **não controla fechamento nem ciclo de fatura**.
- Cada cartão tem, por mês, **meta**, **real** e **saldo = meta − real** (negativo quando estoura).
- **Valor da fatura no caixa:** enquanto o real não é informado (mês planejado), vale a **meta** (ou o previsto, se alterado); depois, vale o **real**, como na planilha.
- O usuário atualiza o **total real** quantas vezes quiser. O botão **"+ Somar compra"** soma um valor ao total sem guardar a compra. Informar o real não marca a fatura como paga.
- ✅ **D14 · Fatura abaixo da meta:** vale o **valor real**, e a diferença para a meta vira **sobra** do mês (vai para o investimento no fechamento).
- **Total das faturas:** soma calculada dos cartões (a "Fatura máxima" da planilha). Não é um lançamento extra.
- **Despesa "paga no cartão X":** recorrente, anual ou avulsa. Aparece como detalhe da fatura, **não soma no caixa** e não precisa de confirmação própria. Ela não aumenta a previsão da fatura: o valor já está dentro da meta ou do real. O app avisa quando a soma dessas despesas passa do valor da fatura. Depósito no investimento não pode ser pago no cartão.

## 6. Compras parceladas (✅ D4)

**MVP: sem controle de parcelas.** O usuário atualiza o total da fatura, que já inclui as parcelas daquele mês. Nada a modelar, e funciona.

**Pós-MVP (v1.1):** "Compromissos parcelados" por cartão (descrição, valor da parcela, primeiro mês e número de parcelas). Eles **não somam na fatura** (o usuário continua informando o total); servem para mostrar, em cada mês, quanto da meta **já está comprometido**, e para que a projeção dos meses futuros use `max(meta, parcelas)`. É uma tabela nova e não muda o resto do modelo.

## 7. Modelo de dados

Regras gerais: **dinheiro em centavos (`int`)**; mês como `int` no formato `yyyymm`; nada é apagado de verdade quando tem histórico (usa `archivedAt` ou `validTo`); ids inteiros autoincrementais.

Esquema v3 implementado (`lib/data/db/tables.dart`). Todas as tabelas têm `reportId` (as `*_versions`, pelo item), e excluir um relatório apaga tudo dele em cascata:

```
Report        1──N todas as outras
Month         1──N MonthEntry            (receitas, despesas, faturas)
AnnualItem, Card, RecurringItem ──(origem)── MonthEntry
Card          1──N MonthEntry             (despesas "pagas no cartão")
InvestmentMove                            (rendimentos, por mês)
```

| Tabela | Campos principais |
|---|---|
| `reports` | id (1 = padrão), name, isActive (só um por vez) |
| `recurring_items` | id, kind (`income`/`expense`), name, amountCents, day (obrigatório em despesa na interface), paidWithCardId, isInvestmentMove, validFrom, validTo, sortOrder |
| `annual_items` | id, kind, name, monthOfYear (1–12), day, amountCents, paidWithCardId, isInvestmentMove, validFrom, validTo |
| `cards` | id, nickname, lastDigits, goalCents, paymentDay, validFrom, validTo, sortOrder |
| `recurring_versions`, `annual_versions`, `card_versions` | valores por vigência de cada item (D6) |
| `months` | reportId + monthKey (PK, `yyyymm`), generatedAt, closedAt, investmentDeltaCents, closingBalanceCents |
| `month_entries` | id, monthKey, referenceMonthKey (mês de origem), kind (`income`/`expense`/`card`), source (`recurring`/`annual`/`card`/`oneOff`/`adjustment`), sourceId, name (cópia), baseCents, plannedCents, actualCents, goalCents (só cartão), paidWithCardId, isInvestmentMove, status (`pending`/`done`/`skipped`), day, note, updatedAt |
| `investment_moves` | id, monthKey, day, amountCents, note (no MVP, só rendimentos) |
| `settings_entries` | chave/valor por relatório: `firstMonth`, `initialInvestmentCents`, `onboardingCompleted`, `lastBackupAt`, `installedAt` |

`validFrom` nulo significa "desde sempre"; encerrar um item grava `validTo` = mês anterior ao atual.

Ainda não implementado: cor do cartão.

`isInvestmentMove` numa despesa é um **depósito**; numa receita, um **saque**.

Notas:

- Só os últimos 4 dígitos do cartão (`lastDigits`) são guardados, nunca o número completo.
- `month_entries.name` é **cópia**: renomear um item do mês base não reescreve o histórico.
- Índice único em `(source, sourceId, referenceMonthKey)` evita lançamento duplicado ao gerar o mês duas vezes (avulsos e ajustes têm `sourceId` nulo e não são bloqueados).
- "Paga no cartão não soma no caixa" é regra de domínio.
- `investmentDeltaCents` e `closingBalanceCents` são o retrato do fechamento. Mudar o valor inicial recalcula os saldos.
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
- Stores atuais: `BaseStore` (relatórios, mês base, cartões, anuais, configurações e avisos), `InvestmentStore` (meses gravados, rendimentos, saldo e extrato) e `MonthStore` (mês selecionado, compartilhado pelas abas, lançamentos, resumo e fechamento).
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
                  # month_summary, month_closing, investment_balance, card_rules
  data/
    db/           # tabelas Drift e banco (código gerado em *.g.dart)
    repositories/ # converte Drift ↔ domínio; transações
    backup/       # exportar e importar o arquivo único (JSON)
  features/
    home/  incomes/  expenses/  investments/  settings/  shared/
                  # cada uma com screens/, widgets/ e store/
test/
  domain/         # testes unitários das regras (a maior parte dos testes)
  data/           # repositório com banco em memória
  features/       # stores e widget tests dos fluxos
```

Codegen do Drift: `dart run build_runner build --force-jit` (o `--force-jit` é necessário porque o `sqlite3` 3.x usa build hooks).

### 8.5 Testes

- **Domínio (prioridade máxima):** geração do mês, propagação de edições do mês base (cada combinação de estado), resumo do mês (despesa paga no cartão não duplica; depósitos e saques), fechamento (cada verificação e ajuste sugerido), dias 29–31 e fevereiro, pagamento em outro mês, saldo de investimento e conversões de dinheiro.
- **Dados:** repositórios com `NativeDatabase.memory()`, idempotência da geração do mês, transações e **testes de migração** a cada mudança de esquema.
- **Backup:** exportar → importar → comparar (ida e volta sem perda).
- **Widget:** confirmar um item, atualizar a fatura, fechar o mês, navegar entre meses e onboarding.
- `flutter analyze` e `flutter test` antes de cada commit (já é regra do `AGENTS.md`).

### 8.6 Dependências previstas (todas offline)

Em uso: `drift`, `drift_flutter`, `path_provider`, `signals`, `get_it` e `flutter_localizations` (SDK). Dev: `drift_dev` e `build_runner`. Previstas: `share_plus` (exportar backup pela folha de compartilhamento do sistema), `file_picker` (restaurar). Fontes no próprio app, sem download em tempo de execução. Nenhuma exige a permissão `INTERNET`. Confira isso em cada dependência nova.

## 9. Backup e exportação (✅ D8)

- **Um arquivo só (✅ D20):** o mesmo JSON serve de backup, de restauração e de conversa com a IA que a pessoa já usa. O arquivo leva o nome do relatório ativo, no formato v2 (`versaoFormato`), com instruções para a IA e todas as seções descritas, mesmo vazias.
- **Exportar:** pela folha de compartilhamento do sistema. O usuário escolhe onde salvar ou para qual app enviar. O app não usa a rede: quem envia é o sistema.
- **Importar (✅ D21):** escolher o arquivo → validar → mostrar o **resumo do relatório** (itens por seção e avisos) → confirmar → criar um **relatório novo** numa transação → perguntar se ele passa a ser o ativo. Arquivo inválido nunca é aplicado: os erros podem ser copiados para a IA.
- **Regras da importação:** o arquivo é o relatório inteiro, sem mescla. Seção ausente fica vazia, com aviso. Os lançamentos do arquivo prevalecem, e o app só cria os que faltam do mês atual em diante. Mês fechado que não bate é reaberto. O formato antigo (v1, `schemaVersion`) continua aceito.
- **Catálogo:** campo novo no app entra em `lib/domain/rules/backup_schema.dart`, que gera as descrições, a validação e o resumo da importação.
- **Lembrete:** se o último backup tiver mais de 30 dias, um aviso discreto no Início.
- **Backup do sistema:** o banco fica na pasta de dados do app e entra no backup do iCloud e no Auto Backup do Android. Manter isso ativo e explicar na ajuda. É uma rede de segurança que não depende do app.
- **Sem criptografia no MVP**: o arquivo fica sob controle do usuário. Pós-MVP: exportação **CSV** por mês (para planilha) e bloqueio do app com biometria ou PIN.

## 10. Monetização nas lojas (✅ D7)

**App pago direto na loja, por cerca de R$ 19,90, sem teste grátis e sem compras dentro do app.**

- Alinhado com o 100% offline: sem biblioteca de compras, sem validação de recibo e sem tela de bloqueio. A loja cuida do pagamento, do reembolso e da reinstalação.
- A comissão da loja costuma ser de 15% para quem fatura pouco (programas de pequenas empresas da Apple e do Google, mediante inscrição). Ainda incidem impostos. Vale confirmar com um contador.
- No iOS, ativar o **Compartilhamento Familiar** é um bom argumento de venda.
- **Risco aceito:** app pago sem teste converte menos, e no Android o APK pode ser copiado.
- Ficha da loja: "Dados não coletados" (Apple) e "nenhum dado coletado nem compartilhado" (Google), que viram argumento de venda.

**Identificadores (🔶 D9):** ainda não há domínio. Android e iOS usam o identificador **provisório** `com.example.carteiraeducada`. O Google Play não aceita o prefixo `com.example`, o que impede publicar com ele por engano. O definitivo precisa ser escolhido antes de registrar o app nas lojas, porque não muda depois de publicado.

## 11. Escopo: MVP vs. depois

**MVP (1.0)**

- Onboarding; 5 abas; seletor de mês com passado e futuro, todos editáveis.
- Mês base com vigência; itens anuais inteiros no mês; geração automática; estados previsto/alterado/confirmado/ajustado/não ocorreu; itens avulsos ("Não previstos").
- Dia próprio para cada cartão e cada despesa; o pagamento conta no mês em que é feito.
- Cartões sem limite de quantidade (apelido e final, com mudança ao longo do ano), com meta, real, saldo, dia de pagamento e "+ Somar compra".
- Despesas "pagas no cartão X", sem duplicar no caixa.
- **Fechamento do mês** com conferência e ajuste sugerido; sobra e déficit vão para o investimento.
- Investimento: saldo único, valor inicial nas Configurações, depósitos e saques via Despesas e Receitas, "Adicionar rendimento" e extrato.
- Resumo do mês e pendências.
- Backup e restauração em JSON; lembrete de backup.
- pt-BR, R$, tema claro e escuro seguindo o sistema.

**Depois (por prioridade sugerida)**

1. Compromissos parcelados por cartão (v1.1).
2. Notificações locais (dias de pagamento, itens a confirmar, mês a fechar). Offline, via agendamento local.
3. Exportação CSV e relatório anual (gráfico de sobra e de faturas vs. meta).
4. Projeções de patrimônio de 1 a 30 anos, com taxa anual (a planilha usa 10% a.a.).
5. Bloqueio com biometria ou PIN.
6. Categorias e lançamento detalhado de compras na fatura.
7. Widget na tela inicial do celular.

## 12. Riscos

| Risco | Mitigação |
|---|---|
| A propagação de edições do mês base gera inconsistência | Regra única em Dart puro, coberta por testes de cada estado; vigência em vez de sobrescrever |
| O fechamento obrigatório trava o usuário | Só travas lógicas; pendências viram aviso; sugerir o ajuste com um toque; todo mês segue editável |
| Ajustes viram um jeito de esconder erros | Ajustes identificados no mês e no extrato |
| Despesa no cartão contada duas vezes | Marca "paga no cartão X", excluída do caixa por regra de domínio testada |
| Perda de dados (sem nuvem) | Backup JSON, lembrete, backup do sistema e testes de migração |
| Migração de banco quebra em produção | Esquema versionado no Drift e teste de migração de todas as versões publicadas |
| App pago sem teste, com pouca venda e pouca descoberta | Ficha forte (privacidade, sem assinatura) e público da planilha Carteira Educada |
| Aumento de escopo (virar um app de lançamentos) | Manter o "+ Somar compra" sem itemizar no MVP |
| Datas: dias 29–31, fevereiro e fuso | Mês como `yyyymm` inteiro, datas sem hora e testes de borda |
| Recusa na loja | Política de privacidade simples, sem coleta e sem permissões desnecessárias |

## 13. Perguntas para o Neto

Resolvidas: fatura, dia de cada cartão, sobra, anuais, investimentos, planilha, venda, **D1** (signals, como no dpa), **D2** (Drift), **D4** (sem parcelas no MVP; compromissos parcelados na v1.1), **D5** (virada de mês abre no mês atual e avisa sobre anteriores abertos), **D6** ("aplicar a partir de" com vigência), **D8** (backup JSON pela folha de compartilhamento), **D12** (saldo único "Investimento", sem reserva de emergência), **D13** (só travas lógicas; perda entra como despesa extra), **D14** (fatura abaixo da meta vale o real; a diferença vira sobra) e **D15** (todo mês é editável, inclusive passados, futuros e fechados). Falta:

1. **D9 · Identificador:** qual domínio e qual identificador definitivo?
