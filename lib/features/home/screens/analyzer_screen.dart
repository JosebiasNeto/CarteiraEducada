import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/home_analyzers.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/analyzer_prompts.dart';
import '../../../domain/rules/home_analysis.dart';
import '../../../domain/rules/month_summary.dart';
import '../../../domain/rules/one_off_expenses.dart';
import '../../ai/store/ai_history_store.dart';
import '../../ai/widgets/ai_prompt_launcher.dart';
import '../../investments/store/investment_store.dart';
import '../../settings/store/ui_preferences_store.dart';
import '../../shared/widgets/entry_tile.dart';
import '../store/home_store.dart';
import '../store/month_store.dart';
import '../widgets/analyzer_readings.dart';
import '../widgets/card_goals_card.dart';
import '../widgets/category_breakdown_card.dart';
import '../widgets/insight_card.dart';
import '../widgets/month_summary_card.dart';

/// Analisadores cuja página deixa ver outros meses.
const _withMonths = {
  HomeAnalyzer.incomes,
  HomeAnalyzer.cards,
  HomeAnalyzer.bills,
  HomeAnalyzer.oneOffs,
  HomeAnalyzer.categories,
};

/// Página de um analisador (100% leitura): o detalhe da leitura e o botão que
/// leva o assunto para a IA. O mês escolhido aqui vale só nesta página.
class AnalyzerScreen extends StatefulWidget {
  const AnalyzerScreen({super.key, required this.analyzer});

  final HomeAnalyzer analyzer;

  @override
  State<AnalyzerScreen> createState() => _AnalyzerScreenState();
}

class _AnalyzerScreenState extends State<AnalyzerScreen> {
  final _home = getIt<HomeStore>();

  /// Só nas páginas com navegação; as outras usam o mês de hoje do Início.
  MonthStore? _ownMonth;

  HomeAnalyzer get _analyzer => widget.analyzer;
  MonthStore get _month => _ownMonth ?? _home.month;

  @override
  void initState() {
    super.initState();
    if (_withMonths.contains(_analyzer)) {
      _ownMonth = MonthStore(
        dataSource: _home.month.dataSource,
        base: _home.base,
      )..startListening();
    }
    if (_analyzer == HomeAnalyzer.monthComparison ||
        _analyzer == HomeAnalyzer.recurringSpends) {
      _home.loadHistory();
    }
  }

  @override
  void dispose() {
    _ownMonth?.dispose();
    super.dispose();
  }

  void _organize() {
    final question = _analyzer == HomeAnalyzer.momentQuestion
        ? currentQuestion()
        : null;
    unawaited(
      organizeWithAi(
        context,
        buildAnalyzerPrompt(
          _analyzer,
          _month.selectedMonth.value,
          request: question?.request,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final own = _ownMonth;
    return Scaffold(
      appBar: AppBar(
        title: Text(_analyzer.label),
        actions: [if (own != null) TodayAppBarAction(store: own)],
      ),
      body: Column(
        children: [
          if (own != null) MonthHeader(store: own),
          Expanded(
            child: SignalBuilder(
              builder: (context) => ListView(
                key: Key('analyzer-page-${_analyzer.name}'),
                padding: AppSpacing.screenPadding,
                children: _body(context),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: FilledButton.icon(
            key: const Key('organize-with-ai'),
            onPressed: _organize,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Organizar com a IA'),
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) => switch (_analyzer) {
    HomeAnalyzer.momentQuestion => _question(),
    HomeAnalyzer.spendable => _spendable(context),
    HomeAnalyzer.dailySpendable => _daily(context),
    HomeAnalyzer.incomes => _incomes(),
    HomeAnalyzer.cards => _cards(),
    HomeAnalyzer.bills => _bills(),
    HomeAnalyzer.oneOffs => _oneOffs(),
    HomeAnalyzer.categories => [
      CategoryBreakdownCard(
        entries: _month.entries.value,
        categoryColors:
            getIt<UiPreferencesStore>().preferences.value.categoryColors,
      ),
    ],
    HomeAnalyzer.extraIncome => _extraIncome(),
    HomeAnalyzer.toInvest => _toInvest(),
    HomeAnalyzer.monthComparison => _comparison(),
    HomeAnalyzer.recurringSpends => _repeated(),
    HomeAnalyzer.monthPace => _pace(context),
    HomeAnalyzer.aiInsights => _insights(),
  };

  List<Widget> _question() {
    final question = currentQuestion();
    if (question == null) return const [_Note('Nenhuma pergunta agora.')];
    return [
      _ValuesCard(title: question.title, children: [_Note(question.body)]),
    ];
  }

  List<Widget> _spendable(BuildContext context) {
    final s = _home.spendable.value;
    return [
      _ValuesCard(
        children: [
          ValueRow('Metas dos cartões', s.goalsCents),
          ValueRow('Gasto atual nos cartões', -s.cardsCents),
          ValueRow('Despesas avulsas', -s.oneOffsCents),
          const Divider(),
          ValueRow(
            s.leftCents < 0 ? 'Passou do planejado' : 'Ainda posso gastar',
            s.leftCents.abs(),
            bold: true,
            large: true,
            color: balanceColor(context, s.leftCents),
          ),
        ],
      ),
      const _Note(
        'O que está previsto para investir fica protegido: esta conta usa só o '
        'que você planejou gastar nos cartões. Dinheiro a mais não entra aqui.',
      ),
    ];
  }

  List<Widget> _daily(BuildContext context) {
    final s = _home.spendable.value;
    final now = _home.now.value;
    final perDay = s.perDayCents(now);
    if (perDay == null) {
      return const [_Note('O planejado para gastar já foi usado.')];
    }
    return [
      _ValuesCard(
        children: [
          ValueRow('Ainda posso gastar', s.leftCents),
          _TextRow('Dias que faltam, contando hoje', '${daysLeftIn(now)}'),
          const Divider(),
          ValueRow('Por dia', perDay, bold: true, large: true),
        ],
      ),
      const _Note('O valor muda a cada gasto novo e a cada dia que passa.'),
    ];
  }

  List<Widget> _incomes() {
    final summary = _month.summary.value;
    final incomes = [
      for (final e in _month.entries.value)
        if (e.kind == EntryKind.income && (!e.isSkipped || e.isPaidEarly)) e,
    ];
    return [
      _ValuesCard(
        children: [
          ValueRow(
            'Recebido',
            summary.receivedIncomesCents,
            bold: true,
            large: true,
          ),
          ValueRow('Previsto no Mês base', summary.expectedIncomesCents),
        ],
      ),
      if (incomes.isEmpty) const _Note('Nenhuma receita neste mês.'),
      ..._group('Previsto no Mês base', [
        for (final e in incomes)
          if (!isOutsideBase(e)) _entry(e),
      ]),
      ..._group('Fora do Mês base', [
        for (final e in incomes)
          if (isOutsideBase(e)) _entry(e),
      ]),
    ];
  }

  List<Widget> _cards() {
    final summary = _month.summary.value;
    if (summary.cards.isEmpty) {
      return const [_Note('Nenhum cartão neste mês.')];
    }
    final covers = goalCovers(summary.cards);
    return [
      CardGoalsCard(
        summary: summary,
        invoices: _month.bankInvoices.value,
        cardColors: getIt<UiPreferencesStore>().preferences.value.cardColors,
      ),
      if (covers.isNotEmpty) ...[
        const SectionHeader('De onde tirar'),
        _ValuesCard(
          children: [
            for (final c in covers)
              ValueRow(
                '${c.from.entry.name} cobre ${c.over.entry.name}',
                c.cents,
              ),
          ],
        ),
        const _Note(
          'É só uma sugestão. A meta só muda quando você pedir à IA.',
        ),
      ],
    ];
  }

  List<Widget> _bills() {
    final bills = billsOf(
      _month.entries.value,
      recurring: _home.base.recurring.value,
      now: _home.now.value,
    );
    if (bills.isEmpty) return const [_Note('Nenhuma conta neste mês.')];
    return [
      for (final (state, title) in const [
        (BillState.overdue, 'Vencidas'),
        (BillState.upcoming, 'A vencer'),
        (BillState.noDueDate, 'Sem vencimento informado'),
        (BillState.paid, 'Pagas'),
        (BillState.paidEarly, 'Pagas adiantado'),
      ])
        ..._group(title, [
          for (final b in bills)
            if (b.state == state)
              _entry(
                b.entry,
                b.dueOn == null || b.entry.isDone
                    ? null
                    : 'vence em ${b.entry.monthKey.dayLabel(b.dueOn!.day)}',
              ),
        ]),
    ];
  }

  List<Widget> _oneOffs() {
    final oneOffs = _month.entries.value.where(isOneOffExpense).toList()
      ..sort((a, b) {
        final (dayA, dayB) = (a.paidOn, b.paidOn);
        if (dayA == null || dayB == null) {
          return dayA == dayB ? 0 : (dayA == null ? 1 : -1);
        }
        return dayB.compareTo(dayA);
      });
    if (oneOffs.isEmpty) return const [_Note('Nenhuma avulsa neste mês.')];
    return [
      _ValuesCard(
        children: [
          ValueRow('Total', totalOf(oneOffs), bold: true, large: true),
        ],
      ),
      const _Note('Débito, Pix e boletos que não estavam no Mês base.'),
      ..._group('Despesas', [for (final e in oneOffs) _entry(e)]),
    ];
  }

  List<Widget> _extraIncome() {
    final extras = _home.extras.value;
    if (extras.isEmpty) return const [_Note('Nenhuma receita a mais agora.')];
    return [
      _ValuesCard(
        children: [ValueRow('Total', totalOf(extras), bold: true, large: true)],
      ),
      const _Note(
        'Esse dinheiro não aumenta o "Quanto ainda posso gastar". Decida com a '
        'IA se ele vai para investimento ou será gasto.',
      ),
      ..._group('Receitas', [for (final e in extras) _entry(e)]),
    ];
  }

  List<Widget> _toInvest() {
    final invested = getIt<InvestmentStore>().investedIn(_home.month.today);
    return [
      MonthSummaryCard(summary: _home.month.summary.value),
      const SizedBox(height: AppSpacing.md),
      if (invested != null)
        _ValuesCard(
          title: 'Já investido',
          children: [
            ValueRow('Total', invested.totalCents, bold: true),
            for (final b in invested.banks) ValueRow(b.name, b.amountCents),
          ],
        )
      else
        const _Note('Você ainda não informou quanto tem investido.'),
    ];
  }

  List<Widget> _comparison() {
    final totals = _home.monthTotals.value;
    if (totals.length < 2) {
      return const [_Note('A comparação aparece a partir do segundo mês.')];
    }
    return [
      _ValuesCard(
        title: 'Gasto de cada mês',
        children: [
          const SizedBox(height: AppSpacing.sm),
          MonthBars(totals: totals, height: 96),
        ],
      ),
      for (final t in totals.reversed) ...[
        const SizedBox(height: AppSpacing.md),
        _ValuesCard(
          title: t.month.label,
          children: [
            ValueRow('Entrou', t.receivedCents),
            ValueRow('Saiu', -t.spentCents),
            const Divider(),
            ValueRow(
              'Resultado',
              t.balanceCents,
              bold: true,
              color: balanceColor(context, t.balanceCents),
            ),
          ],
        ),
      ],
      const _Note('Até 6 meses. O mês de hoje ainda não acabou.'),
    ];
  }

  List<Widget> _repeated() {
    final repeated = _home.repeated.value;
    if (repeated.isEmpty) {
      return const [_Note('Nenhuma avulsa se repetiu nos últimos meses.')];
    }
    return [
      for (final r in repeated) ...[
        _ValuesCard(
          title: r.name,
          children: [
            for (final (month, cents) in r.byMonth)
              ValueRow(month.label, cents),
            const Divider(),
            ValueRow('Média por mês', r.averageCents, bold: true),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  List<Widget> _pace(BuildContext context) {
    final pace = _home.pace.value;
    if (pace == null) {
      return const [
        _Note('A estimativa aparece a partir do dia 5, com algum gasto.'),
      ];
    }
    return [
      _ValuesCard(
        children: [
          ValueRow('Receitas do mês', pace.incomesCents),
          ValueRow('Contas do mês', -pace.fixedCents),
          ValueRow('Cartões e avulsas no ritmo atual', -pace.projectedCents),
          const Divider(),
          ValueRow(
            pace.closingCents < 0 ? 'Faltariam' : 'Sobrariam',
            pace.closingCents.abs(),
            bold: true,
            large: true,
            color: balanceColor(context, pace.closingCents),
          ),
        ],
      ),
      _Note(
        'Cartões e avulsas somam ${formatCents(pace.spentCents)} até hoje. É '
        'uma estimativa: parcelas e assinaturas do começo do mês podem deixar '
        'o ritmo maior do que ele é.',
      ),
    ];
  }

  List<Widget> _insights() {
    final insights = getIt<AiHistoryStore>().visibleInsights.value;
    if (insights.isEmpty) return const [_Note('Nenhum recado agora.')];
    return [
      for (final insight in insights) ...[
        InsightCard(insight: insight),
        const SizedBox(height: AppSpacing.sm),
      ],
    ];
  }

  Widget _entry(MonthEntry e, [String? extra]) {
    final day = e.paidOn;
    final depositDays = [
      for (final p in e.parts)
        if (p.paidOn case final on?) e.monthKey.dayLabel(on.day),
    ];
    final parts = [
      if (depositDays.length > 1)
        'depósitos nos dias ${depositDays.join(', ')}'
      else if (e.isDone && day != null)
        'dia ${e.monthKey.dayLabel(day.day)}'
      else if (e.isPartial && depositDays.isNotEmpty)
        'dia ${depositDays.single}',
      ?extra,
      if (e.category?.trim().isNotEmpty ?? false) e.category!.trim(),
    ];
    return EntryTile(
      entry: e,
      subtitle: parts.isEmpty ? null : parts.join(' · '),
    );
  }

  /// Título e card com as linhas. Grupo vazio não aparece.
  List<Widget> _group(String title, List<Widget> rows) => [
    if (rows.isNotEmpty) ...[
      SectionHeader(title),
      AppCard(
        child: Column(
          children: [
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 52),
              row,
            ],
          ],
        ),
      ),
    ],
  ];
}

class _ValuesCard extends StatelessWidget {
  const _ValuesCard({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: AppSpacing.cardPadding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Text(title!, style: Theme.of(context).textTheme.titleMedium),
        ...children,
      ],
    ),
  );
}

class _TextRow extends StatelessWidget {
  const _TextRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: style?.copyWith(color: context.appColors.textSecondary),
            ),
          ),
          Text(value, style: style?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.appColors.textSecondary),
    ),
  );
}
