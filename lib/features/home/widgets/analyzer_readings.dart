import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/home_analyzers.dart';
import '../../../domain/rules/category_totals.dart';
import '../../../domain/rules/home_analysis.dart';
import '../../../domain/rules/month_summary.dart';
import '../../../domain/rules/one_off_expenses.dart';
import '../../ai/store/ai_history_store.dart';
import '../../investments/store/investment_store.dart';
import '../../settings/store/ui_preferences_store.dart';
import '../store/home_store.dart';
import 'analyzer_card.dart';

/// A pergunta que ainda não foi dispensada, se houver.
MomentQuestion? currentQuestion() {
  final home = getIt<HomeStore>();
  return momentQuestion(
    home.month.entries.value,
    bills: home.bills.value,
    dismissed:
        getIt<UiPreferencesStore>().preferences.value.homeAnalyzers.dismissed,
  );
}

/// A leitura do card, ou `null` se não há dado para mostrar. Chame dentro de
/// um `SignalBuilder`.
AnalyzerReading? readingOf(BuildContext context, HomeAnalyzer analyzer) {
  final home = getIt<HomeStore>();
  final colors = context.appColors;
  final entries = home.month.entries.value;
  final summary = home.month.summary.value;
  final now = home.now.value;

  switch (analyzer) {
    case HomeAnalyzer.momentQuestion:
      final question = currentQuestion();
      if (question == null) return null;
      return AnalyzerReading(
        value: question.title,
        detail: question.body,
        tone: AppBadgeTone.warning,
      );

    case HomeAnalyzer.spendable:
      final s = home.spendable.value;
      if (s.goalsCents <= 0) return null;
      final over = s.leftCents < 0;
      return AnalyzerReading(
        value: over
            ? 'Você passou do planejado em ${formatCents(-s.leftCents)}'
            : formatCents(s.leftCents),
        detail: 'Do planejado de ${formatCents(s.goalsCents)} nos cartões',
        tone: over ? AppBadgeTone.negative : AppBadgeTone.positive,
        chart: ThinBar(
          fraction: (s.cardsCents + s.oneOffsCents) / s.goalsCents,
          color: over ? colors.negative : colors.positive,
        ),
      );

    case HomeAnalyzer.dailySpendable:
      final perDay = home.spendable.value.perDayCents(now);
      if (perDay == null) return null;
      final days = daysLeftIn(now);
      return AnalyzerReading(
        value: '${formatCents(perDay)} por dia',
        detail: days == 1
            ? 'Só falta hoje para o mês acabar'
            : 'Faltam $days dias, contando hoje',
      );

    case HomeAnalyzer.incomes:
      final received = summary.receivedIncomesCents;
      if (received == 0 && summary.expectedIncomesCents == 0) return null;
      final pending = home.month.pendingIncomes.value.fold(
        0,
        (sum, e) => sum + e.forecastCents - e.realizedCents,
      );
      return AnalyzerReading(
        value: '${formatCents(received)} recebidos',
        detail: pending > 0
            ? 'Ainda faltam ${formatCents(pending)}'
            : 'Tudo o que era esperado já entrou',
        tone: AppBadgeTone.positive,
      );

    case HomeAnalyzer.cards:
      final progress = summary.cardsProgress;
      if (summary.cards.isEmpty) return null;
      final over = summary.cards
          .where((c) => c.progress.remainingCents < 0)
          .length;
      return AnalyzerReading(
        value: '${formatCents(progress.spentCents)} gastos',
        detail: over == 0
            ? 'Nenhum cartão passou da meta'
            : over == 1
            ? '1 cartão passou da meta'
            : '$over cartões passaram da meta',
        tone: over == 0 ? AppBadgeTone.gold : AppBadgeTone.negative,
        chart: ThinBar(
          fraction: progress.fraction,
          color: over == 0 ? colors.brandGold : colors.negative,
        ),
      );

    case HomeAnalyzer.bills:
      return _bills(home.bills.value);

    case HomeAnalyzer.oneOffs:
      final oneOffs = entries.where(isOneOffExpense).toList();
      if (oneOffs.isEmpty) return null;
      return AnalyzerReading(
        value: formatCents(totalOf(oneOffs)),
        detail: oneOffs.length == 1
            ? '1 despesa fora do Mês base'
            : '${oneOffs.length} despesas fora do Mês base',
      );

    case HomeAnalyzer.categories:
      final items = computeCategoryBreakdown(entries);
      if (items.isEmpty) return null;
      final total = items.fold(0, (sum, i) => sum + i.cents);
      return AnalyzerReading(
        value: items.first.name,
        detail:
            'Maior gasto: ${formatCents(items.first.cents)}, '
            '${items.first.cents * 100 ~/ total}% do total',
        chart: ThinBar(
          fraction: items.first.cents / total,
          color: colors.brandGold,
        ),
      );

    case HomeAnalyzer.extraIncome:
      final extras = home.extras.value;
      if (extras.isEmpty) return null;
      return AnalyzerReading(
        value: formatCents(totalOf(extras)),
        detail: extras.length == 1
            ? extras.single.name
            : '${extras.length} receitas fora do Mês base',
        tone: AppBadgeTone.positive,
      );

    case HomeAnalyzer.toInvest:
      final invested = getIt<InvestmentStore>().investedIn(home.month.today);
      if (entries.isEmpty && invested == null) return null;
      final forecast = summary.investmentForecastCents;
      return AnalyzerReading(
        value: formatCents(forecast.abs()),
        detail: [
          forecast < 0 ? 'Saque previsto' : 'Depósito previsto',
          if (invested != null)
            '${formatCents(invested.totalCents)} já investidos',
        ].join(' · '),
        tone: forecast < 0 ? AppBadgeTone.negative : AppBadgeTone.positive,
      );

    case HomeAnalyzer.monthComparison:
      final totals = home.monthTotals.value;
      if (totals.length < 2) return null;
      final (last, previous) = (totals.last, totals[totals.length - 2]);
      final diff = last.spentCents - previous.spentCents;
      return AnalyzerReading(
        value: diff == 0
            ? 'Mesmo gasto do mês passado'
            : '${formatCents(diff.abs())} a ${diff > 0 ? 'mais' : 'menos'}',
        detail: 'Gasto até agora contra o mês anterior inteiro',
        chart: MonthBars(totals: totals, height: 28),
      );

    case HomeAnalyzer.recurringSpends:
      final repeated = home.repeated.value;
      if (repeated.isEmpty) return null;
      return AnalyzerReading(
        value: repeated.length == 1
            ? repeated.single.name
            : '${repeated.length} gastos se repetem',
        detail: 'Talvez sejam contas fixas do Mês base',
      );

    case HomeAnalyzer.monthPace:
      final pace = home.pace.value;
      if (pace == null) return null;
      final closing = pace.closingCents;
      return AnalyzerReading(
        value: closing < 0
            ? 'Faltariam ${formatCents(-closing)}'
            : 'Sobrariam ${formatCents(closing)}',
        detail: 'Estimativa se o ritmo de gasto continuar igual',
        tone: closing < 0 ? AppBadgeTone.negative : AppBadgeTone.positive,
      );

    case HomeAnalyzer.aiInsights:
      final insights = getIt<AiHistoryStore>().visibleInsights.value;
      if (insights.isEmpty) return null;
      return AnalyzerReading(
        value: insights.first.title,
        detail: insights.first.body,
      );
  }
}

AnalyzerReading? _bills(List<Bill> bills) {
  if (bills.isEmpty) return null;
  final overdue = bills.where((b) => b.state == BillState.overdue).length;
  if (overdue > 0) {
    return AnalyzerReading(
      value: overdue == 1 ? '1 conta vencida' : '$overdue contas vencidas',
      detail: bills.first.entry.name,
      tone: AppBadgeTone.negative,
    );
  }
  final pending = [
    for (final b in bills)
      if (!b.entry.isDone && !b.entry.isPaidEarly) b,
  ];
  if (pending.isEmpty) {
    return const AnalyzerReading(
      value: 'Tudo pago',
      detail: 'Nenhuma conta fixa em aberto',
      tone: AppBadgeTone.positive,
    );
  }
  final next = pending.first;
  return AnalyzerReading(
    value: '${formatCents(totalOf(pending.map((b) => b.entry)))} a pagar',
    detail: next.dueOn == null
        ? pending.length == 1
              ? next.entry.name
              : '${pending.length} contas em aberto'
        : '${next.entry.name} ${switch (next.daysToDue!) {
            0 => 'vence hoje',
            1 => 'vence amanhã',
            final days => 'vence em $days dias',
          }}',
  );
}

/// Barras do gasto de cada mês, do mais antigo ao atual (em destaque).
class MonthBars extends StatelessWidget {
  const MonthBars({super.key, required this.totals, required this.height});

  final List<MonthTotals> totals;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final top = totals.fold(
      1,
      (max, t) => t.spentCents > max ? t.spentCents : max,
    );
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final t in totals)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: Container(
                width: 18,
                height: 2 + (height - 2) * t.spentCents / top,
                decoration: BoxDecoration(
                  color: t == totals.last ? colors.brandGold : colors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
