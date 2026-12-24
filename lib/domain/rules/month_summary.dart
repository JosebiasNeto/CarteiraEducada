import 'dart:math';

import '../models/models.dart';
import 'card_rules.dart';

/// Situação de um cartão no mês: meta, gasto e detalhe da fatura.
class CardStatus {
  const CardStatus({required this.entry, required this.detailCents});

  final MonthEntry entry;

  /// Soma das despesas "pagas neste cartão" (detalhe da fatura).
  final int detailCents;

  int get goalCents => entry.goalCents ?? entry.baseCents;
  int? get actualCents => entry.actualCents;

  /// Gasto até agora: só o valor informado da fatura, aberta ou paga.
  int get spentCents => entry.realCents;

  /// Gasto contra a meta.
  GoalProgress get progress =>
      GoalProgress(spentCents: spentCents, goalCents: goalCents);

  bool get detailExceedsInvoice => detailCents > entry.forecastCents;
}

/// Total de uma lista de lançamentos, usado em cada seção e no resumo. Fica
/// fora o que foi removido do mês e a despesa que já está numa fatura.
int totalOf(Iterable<MonthEntry> entries) => entries
    .where((e) => !e.isSkipped && !e.isCardDetail)
    .fold(0, (sum, e) => sum + e.forecastCents);

/// O que estava planejado para o mês: o que vem do mês base (fixas, anuais e
/// cartões) e o avulso que ainda não aconteceu.
bool isPlanned(MonthEntry e) => !e.isMoved && (!_isExtra(e) || !e.isDone);

/// Dinheiro que não estava no Mês base deste mês: o avulso e o que é de outro
/// mês e foi pago ou recebido adiantado neste.
bool isOutsideBase(MonthEntry e) => _isExtra(e) || e.isMoved;

/// Avulso ou ajuste: não estava no mês base.
bool _isExtra(MonthEntry e) =>
    e.source == EntrySource.oneOff || e.source == EntrySource.adjustment;

/// Valor esperado de um lançamento, tenha acontecido ou não. No cartão é a
/// meta ou, se já passou dela, o gasto atual.
int expectedCentsOf(MonthEntry e) => e.kind == EntryKind.card
    ? max(e.goalCents ?? e.baseCents, e.actualCents ?? 0)
    : e.plannedCents;

/// Resumo do mês. Faturas de cartão e despesas são somadas à parte, e só se
/// juntam no gasto do mês. O que foi removido do mês fica fora de tudo.
class MonthSummary {
  const MonthSummary({
    required this.incomesCents,
    required this.expensesCents,
    required this.invoicesCents,
    required this.spentCents,
    required this.cards,
    this.receivedIncomesCents = 0,
    this.paidExpensesCents = 0,
    this.paidInvoicesCents = 0,
    this.expectedIncomesCents = 0,
    this.expectedExpensesCents = 0,
    this.forecastIncomesCents = 0,
    this.unplannedIncomesCents = 0,
    this.fixedExpensesCents = 0,
    this.annualExpensesCents = 0,
    this.unplannedExpensesCents = 0,
    this.expectedCashExpensesCents = 0,
    this.earlyExpensesCents = 0,
  });

  factory MonthSummary.of(List<MonthEntry> entries) {
    int total(EntryKind kind) => totalOf(entries.where((e) => e.kind == kind));

    var receivedIncomes = 0;
    var paidExpenses = 0;
    var paidInvoices = 0;
    final detailByCard = <(int, int), int>{};
    for (final e in entries) {
      if (e.isSkipped) continue;
      if (e.kind == EntryKind.income) {
        receivedIncomes += e.realizedCents;
        continue;
      }
      if (e.kind == EntryKind.card) {
        if (e.isDone) paidInvoices += e.realCents;
        continue;
      }
      if (e.isCardDetail) {
        final key = (e.paidWithCardId!, e.effectiveReferenceMonth.value);
        detailByCard[key] = (detailByCard[key] ?? 0) + e.valueCents;
      } else if (e.isDone) {
        paidExpenses += e.valueCents;
      }
    }

    final active = entries.where((e) => !e.isSkipped && !e.isCardDetail);
    int expected({required bool incomes}) => active
        .where((e) => (e.kind == EntryKind.income) == incomes && isPlanned(e))
        .fold(0, (sum, e) => sum + expectedCentsOf(e));
    // Depósito e saque do investimento são o próprio resultado da previsão.
    int forecast(EntryKind kind, [bool Function(MonthEntry)? test]) => totalOf(
      active.where(
        (e) => e.kind == kind && !e.isInvestmentMove && (test?.call(e) ?? true),
      ),
    );

    final cards = [
      for (final e in entries)
        if (e.kind == EntryKind.card && !e.isSkipped)
          CardStatus(
            entry: e,
            detailCents:
                detailByCard[(e.sourceId, e.effectiveReferenceMonth.value)] ??
                0,
          ),
    ];
    return MonthSummary(
      incomesCents: total(EntryKind.income),
      expensesCents: total(EntryKind.expense),
      invoicesCents: cards.fold(0, (sum, c) => sum + expectedCentsOf(c.entry)),
      spentCents: cards.fold(paidExpenses, (sum, c) => sum + c.spentCents),
      cards: cards,
      receivedIncomesCents: receivedIncomes,
      paidExpensesCents: paidExpenses,
      paidInvoicesCents: paidInvoices,
      expectedIncomesCents: expected(incomes: true),
      expectedExpensesCents: expected(incomes: false),
      expectedCashExpensesCents: active
          .where((e) => e.kind == EntryKind.expense && isPlanned(e))
          .fold(0, (sum, e) => sum + e.plannedCents),
      forecastIncomesCents: forecast(EntryKind.income),
      unplannedIncomesCents: forecast(EntryKind.income, isOutsideBase),
      fixedExpensesCents: forecast(
        EntryKind.expense,
        (e) => !isOutsideBase(e) && e.source != EntrySource.annual,
      ),
      annualExpensesCents: forecast(
        EntryKind.expense,
        (e) => !e.isMoved && e.source == EntrySource.annual,
      ),
      earlyExpensesCents: forecast(EntryKind.expense, (e) => e.isMoved),
      unplannedExpensesCents: forecast(EntryKind.expense, _isExtra),
    );
  }

  /// Receita prevista: todas as receitas do mês, executadas ou não.
  final int incomesCents;

  /// Despesas previstas, sem as faturas dos cartões.
  final int expensesCents;

  /// Cartões na previsão: o maior entre a meta e o gasto de cada um, mesmo com
  /// a fatura paga.
  final int invoicesCents;

  /// Gasto até agora: despesas executadas e o valor atual das faturas.
  final int spentCents;
  final List<CardStatus> cards;

  /// Receitas efetivamente recebidas, inclusive a parte que já entrou de uma
  /// receita ainda incompleta.
  final int receivedIncomesCents;

  /// Despesas efetivamente pagas (`isDone`), sem detalhes de cartão.
  final int paidExpensesCents;

  /// Faturas efetivamente pagas (`isDone`).
  final int paidInvoicesCents;

  /// Receitas planejadas para o mês, mesmo as já recebidas.
  final int expectedIncomesCents;

  /// Despesas planejadas, mesmo as já pagas, com a meta de cada cartão (ou o
  /// gasto atual, se passou da meta).
  final int expectedExpensesCents;

  /// Receitas da previsão do mês: as esperadas e as novas.
  final int forecastIncomesCents;

  /// Receitas que não estavam no mês base.
  final int unplannedIncomesCents;

  /// Despesas fixas do mês, pagas ou não.
  final int fixedExpensesCents;

  /// Despesas anuais que caem neste mês.
  final int annualExpensesCents;

  /// Despesas avulsas: não estavam no mês base.
  final int unplannedExpensesCents;

  /// Despesas planejadas do caixa, sem nada dos cartões.
  final int expectedCashExpensesCents;

  /// Contas de outro mês pagas adiantado neste.
  final int earlyExpensesCents;

  /// O esperado na aba Mês atual: as despesas do caixa e o valor real das
  /// faturas. Nunca inclui a meta de um cartão.
  int get monthExpectedExpensesCents =>
      expectedCashExpensesCents + cardsSpentCents;

  /// Despesas e faturas efetivamente pagas.
  int get realizedExpensesCents => paidExpensesCents + paidInvoicesCents;

  /// O que o mês prevê para os investimentos: depósito (positivo) ou saque
  /// (negativo).
  int get investmentForecastCents =>
      forecastIncomesCents -
      fixedExpensesCents -
      annualExpensesCents -
      earlyExpensesCents -
      unplannedExpensesCents -
      invoicesCents;

  /// Soma do gasto atual/comprometido dos cartões do mês.
  int get cardsSpentCents => cards.fold(0, (sum, c) => sum + c.spentCents);

  /// Resultado efetivamente realizado no mês.
  int get realizedBalanceCents => receivedIncomesCents - realizedExpensesCents;

  /// Gasto previsto: despesas e faturas.
  int get forecastSpentCents => expensesCents + invoicesCents;

  /// Gasto de todos os cartões do mês contra a soma das metas.
  GoalProgress get cardsProgress =>
      GoalProgress.total(cards.map((c) => c.progress));

  /// Receita prevista − gasto até agora.
  int get availableNowCents => incomesCents - spentCents;

  /// Receita prevista − gasto previsto.
  int get forecastBalanceCents => incomesCents - forecastSpentCents;
}
