# Reorganização 0.7.0

> Plano escrito em 2026-12-03 a partir do pedido do Neto. Onde este documento diverge de textos anteriores, vale este. Atualizado em 2026-12-03 com os ajustes da 0.7.1 (seção 6) e da 0.7.2 (seção 7).

## 1. Telas

| Aba | Conteúdo | O que dá para editar |
|---|---|---|
| **Início** | Metas dos cartões, despesas gerais e receitas totais (só o valor) e resumo do mês | Só a fatura de cada cartão: valor atual, paga ou removida do mês |
| **Mês atual** | Receitas previstas, receitas avulsas, despesas previstas e despesas avulsas, sem cartões | Tudo do mês selecionado: ajustar, marcar como executada, remover só deste mês e lançar avulsas |
| **Mês base** | Cartões com meta, despesas fixas, receitas fixas. A meta de investimento é a sobra, calculada | O modelo que gera os meses, com "Aplicar a partir de" |
| **Investimentos** | Valor no mês, rendimentos e prejuízos, e projeção | Rendimento, prejuízo e taxa da projeção. O valor investido nunca |
| **Configurações** | Valor investido inicial (com mês e ano), despesas e receitas anuais, relatórios e arquivo | Tudo da seção |

Início, Mês atual e Investimentos dividem o mesmo mês selecionado. A navegação não tem limite no passado nem no futuro.

## 2. Regras de cálculo (Dart puro, com testes)

**Valor de um lançamento:** o real, se informado; senão, o previsto. Removidos do mês ficam fora de tudo. Despesa paga no cartão é detalhe da fatura e não soma de novo.

**Fatura em aberto:** o valor informado é parcial (o gasto até agora). Por isso, até ser paga, a fatura conta no gasto previsto pelo **maior** entre a meta e o valor atual. Depois de paga, vale o real, mesmo abaixo da meta.

**Resumo do mês**

- Receita prevista = todas as receitas do mês, inclusive avulsas, executadas ou não.
- Gasto até agora = despesas executadas + valor atual das faturas.
- Gasto previsto = todas as despesas + faturas. As duas partes aparecem separadas.
- O card mostra `receita prevista − gasto até agora` e `receita prevista − gasto previsto`.

**Valor investido no fim do mês M**

```
valor inicial
+ receitas executadas − despesas executadas − faturas pagas   (do mês inicial até M)
+ rendimentos − prejuízos                                     (do mês inicial até M)
```

O valor inicial é o que existia no **começo** do mês informado. Meses antes dele não contam. Depósitos e saques antigos (`isInvestmentMove`) são neutros: o dinheiro só muda de lugar.

**Não existe mais fechamento do mês.** O valor investido é sempre calculado, então não há o que fechar, conferir ou reabrir.

**Projeção:** taxa mensal = `(1 + taxa anual)^(1/12) − 1`. A cada mês, o saldo rende, é arredondado para centavos e recebe a sobra do Mês base (receitas − cartões − despesas; zero se negativa). Renda passiva mensal = patrimônio × taxa mensal. Horizontes: 1, 5, 10, 20 e 30 anos, a partir do valor no mês selecionado.

**Selic:** o botão "Atualizar Selic" lê a série 432 do SGS (Banco Central) só quando tocado. Sem internet, mostra um aviso e mantém a última taxa. O app vem com 13,75% (Selic de 2026-12-03).

## 3. Modelo de dados e migração (Drift v3 → v4)

As tabelas não mudam. Configurações novas, por relatório: `monthlyInvestmentGoalCents`, `annualRateBps` (13,75% = 1375) e `selicUpdatedAt`. `firstMonth` passa a ser o mês do valor inicial. `investment_moves.amountCents` aceita negativo (prejuízo).

A migração marca como **executados** os lançamentos ainda previstos de meses fechados. Eles já tinham entrado no investimento pelo fechamento, então o resultado desses meses não muda. As colunas de fechamento da tabela `months` ficam no banco, sem uso, para não apagar nada.

## 4. Arquivo v3

Mantém a ideia do v2: um JSON com todas as seções, mesmo vazias, cada uma com descrição, como cadastrar e campos.

| Seção | Conteúdo |
|---|---|
| `investimentoInicial` | valor e mês (AAAA-MM) |
| `metaInvestimento` | legado: ignorado, a meta é a sobra do mês base |
| `projecao` | taxa anual e data da última Selic |
| `cartoes`, `receitasFixas`, `despesasFixas` | mês base |
| `itensAnuais` | receitas e despesas anuais |
| `receitasDosMeses`, `despesasDosMeses` | por mês: previstas e avulsas, com situação `previsto`, `executado` ou `removido` |
| `faturasDosMeses` | por mês e cartão: meta, valor atual e situação |
| `rendimentosEPrejuizos` | por mês |

- Vão todos os meses gravados e os **próximos 12**, mesmo que ainda sejam projeção.
- Na importação, do mês atual em diante, lançamento previsto e sem alteração **segue o mês base do arquivo**. Assim, a IA muda um item fixo num lugar só.
- v1 e v2 continuam aceitos: são convertidos para v3 na leitura, e o que estava previsto em mês fechado vira executado.
- Importar continua criando um relatório novo, sem mesclar.

## 5. Ordem de execução

1. Regras de domínio e testes.
2. Repositório, migração e stores.
3. Arquivo v3 e conversão de v1 e v2.
4. Telas.
5. Documentação, versão 0.7.0, `flutter analyze` e `flutter test`.

## 6. Ajustes da 0.7.1

**Cartão não é despesa fixa.** O banco já guardava os dois em tabelas separadas; a mistura estava nas listas, nos totais e no que era cadastrado como despesa fixa.

- **Cálculos:** `MonthSummary.expensesCents` são só as despesas, e `invoicesCents`, as faturas. A soma é `forecastSpentCents` (gasto previsto). Investimentos também separa despesas executadas de faturas pagas.
- **Telas:** cartões têm seção própria em Mês base (e, até a 0.7.2, em Mês atual), e "Despesas gerais" (Início) não lista mais faturas.
- **Migração (Drift v4 → v5):** despesa fixa com nome de cartão ("Cartão X", "Fatura do cartão X" ou "Fatura X", se X for um cartão cadastrado) vira cartão. A meta é o valor da despesa, e as versões e os lançamentos dos meses vão junto. Fica de fora a despesa paga em outro cartão, que já é detalhe da fatura. Nenhum item é juntado a outro nem apagado.
- **Arquivo v3:** o formato não muda. A importação faz a mesma separação, com aviso no resumo, e as instruções para a IA explicam a diferença.

**Totais das seções:** valor esperado de cada item, sem o que foi removido do mês e sem a despesa que já está na fatura. Em Mês base, vale o que o modelo gera no mês de hoje; item que só começa depois aparece na lista, mas ainda não soma.

## 7. Ajustes da 0.7.2

**Os cartões do mês só aparecem no Início.** Como só o que é pago muda o valor investido, marcar a fatura como paga, desfazer e remover do mês passaram para o painel que abre ao tocar no cartão. Fatura removida continua na lista, para poder voltar.

**Mês atual não faz referência a cartões.** A despesa paga no cartão já está na fatura e nunca somou ali; agora também não aparece. Ela continua no Mês base. Despesa avulsa não tem mais a opção de pagar no cartão.

## 8. Ajustes da 0.7.4

**Sem dia nem data de pagamento.** Cada conta está amarrada ao mês. Saíram os campos de dia (despesas e receitas fixas, itens anuais, cartões, despesas e receitas avulsas, rendimentos e prejuízos) e o painel de mover pagamento deixou de pedir dia. O alerta de "data passada" foi removido, junto com `lib/domain/rules/month_pendencies.dart`. Os itens ficam na ordem em que foram cadastrados (mês base) e lançados (avulsos). A descrição do item (o nome) tem uma dica: quem quiser anota o vencimento ali, e isso não entra nas contas.

**Banco:** sem migração. As colunas `day` e `paymentDay` continuam nas tabelas, sem uso, para não arriscar os dados já gravados. As que eram obrigatórias (`paymentDay` e o `day` dos rendimentos) passam a receber `1` por padrão (`clientDefault`). A limpeza fica registrada no quadro `carteiraeducada` no Trello.

**Arquivo v3:** continua v3. Não traz mais `dia` nem `diaPagamento`, e as instruções para a IA deixaram de pedir o dia. Arquivos antigos com esses campos são lidos sem aviso, ignorando-os.

