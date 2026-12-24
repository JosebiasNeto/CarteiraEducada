import 'dart:async';

import '../../core/month/month_key.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/models.dart';
import '../../domain/rules/undo_cascade.dart';
import 'finance_data_source.dart';

/// Fonte de dados em memória para Modo Demonstração e testes automatizados.
/// Simula fielmente o Firestore alimentado via MCP, incluindo Undo em cascata real.
class DemoFinanceDataSource implements FinanceDataSource {
  DemoFinanceDataSource({
    MonthKey Function()? today,
    DateTime Function()? now,
  }) : _today = today ?? MonthKey.current,
       _now = now ?? DateTime.now {
    _seedInitialState();
  }

  final MonthKey Function() _today;
  final DateTime Function() _now;

  @override
  MonthKey get today => _today();

  @override
  DateTime get now => _now();

  final _reportsCtrl = StreamController<List<Report>>.broadcast();
  final _settingsCtrl = StreamController<AppSettings>.broadcast();
  final _cardsCtrl = StreamController<List<CreditCard>>.broadcast();
  final _recurringCtrl = StreamController<List<RecurringItem>>.broadcast();
  final _annualCtrl = StreamController<List<AnnualItem>>.broadcast();
  final _monthsCtrl = StreamController<List<MonthKey>>.broadcast();
  final _entriesCtrl = StreamController<MonthKey>.broadcast();
  final _snapshotsCtrl =
      StreamController<List<InvestmentSnapshot>>.broadcast();
  final _insightsCtrl = StreamController<List<AiInsight>>.broadcast();
  final _mutationsCtrl = StreamController<List<AiMutation>>.broadcast();
  final _uiPrefsCtrl = StreamController<UiPreferences>.broadcast();

  var _activeReportId = 1;
  late AppSettings _settings;
  late List<CreditCard> _cards;
  late List<RecurringItem> _recurring;
  late List<AnnualItem> _annual;
  late List<MonthKey> _months;
  late List<MonthEntry> _entries;
  late List<InvestmentSnapshot> _snapshots;
  late List<AiInsight> _insights;
  late List<AiMutation> _mutations;
  var _uiPrefs = const UiPreferences(
    cardColors: {
      'Nubank •1234': '#820AD1',
      'Itaú Black •8899': '#F97316',
    },
    categoryColors: {
      'Moradia': '#2563EB',
      'Alimentação': '#F59E0B',
      'Assinaturas': '#8B5CF6',
      'Transporte': '#10B981',
      'Lazer': '#EC4899',
    },
  );

  void _seedInitialState() {
    final cur = today;
    final prev = cur.previous;
    final stamp = now;

    _settings = AppSettings(
      firstMonth: prev,
      annualRateBps: 1375,
      onboardingCompleted: true,
    );

    _cards = [
      CreditCard(
        id: 1,
        nickname: 'Nubank',
        lastDigits: '1234',
        bank: 'Nubank',
        goalCents: 250000,
        validFrom: prev,
        sortOrder: 0,
      ),
      CreditCard(
        id: 2,
        nickname: 'Itaú Black',
        lastDigits: '8899',
        bank: 'Itaú',
        goalCents: 150000,
        validFrom: prev,
        sortOrder: 1,
      ),
    ];

    _recurring = [
      RecurringItem(
        id: 1,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 950000,
        validFrom: prev,
        sortOrder: 0,
      ),
      RecurringItem(
        id: 2,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 240000,
        category: 'Moradia',
        dueDay: 5,
        validFrom: prev,
        sortOrder: 0,
      ),
      RecurringItem(
        id: 3,
        kind: FlowKind.expense,
        name: 'Condomínio e Energia',
        amountCents: 75000,
        category: 'Moradia',
        dueDay: 20,
        validFrom: prev,
        sortOrder: 1,
      ),
    ];

    _annual = [
      AnnualItem(
        id: 1,
        kind: FlowKind.expense,
        name: 'IPVA',
        monthOfYear: 1,
        amountCents: 180000,
        validFrom: prev,
      ),
    ];

    _months = [prev, cur];

    _entries = [
      // Mês anterior
      MonthEntry(
        id: 1,
        monthKey: prev,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        sourceId: 1,
        name: 'Salário',
        baseCents: 950000,
        plannedCents: 950000,
        actualCents: 950000,
        status: EntryStatus.done,
      ),
      MonthEntry(
        id: 2,
        monthKey: prev,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 2,
        name: 'Aluguel',
        baseCents: 240000,
        plannedCents: 240000,
        actualCents: 240000,
        status: EntryStatus.done,
        paidOn: DateTime(prev.year, prev.month, 5),
      ),
      MonthEntry(
        id: 3,
        monthKey: prev,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 3,
        name: 'Condomínio e Energia',
        baseCents: 75000,
        plannedCents: 75000,
        actualCents: 73000,
        status: EntryStatus.done,
      ),
      MonthEntry(
        id: 4,
        monthKey: prev,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 1,
        name: 'Nubank •1234',
        baseCents: 250000,
        plannedCents: 250000,
        actualCents: 229000,
        goalCents: 250000,
        status: EntryStatus.done,
        paidOn: DateTime(prev.year, prev.month, 12),
        note: 'Assinaturas R\$ 140 + mercado + farmácia',
      ),
      MonthEntry(
        id: 5,
        monthKey: prev,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 2,
        name: 'Itaú Black •8899',
        baseCents: 150000,
        plannedCents: 150000,
        actualCents: 118000,
        goalCents: 150000,
        status: EntryStatus.done,
        paidOn: DateTime(prev.year, prev.month, 15),
      ),
      MonthEntry(
        id: 11,
        monthKey: prev,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Presente de aniversário',
        baseCents: 12000,
        plannedCents: 12000,
        actualCents: 12000,
        status: EntryStatus.done,
        category: 'Lazer',
        paidOn: DateTime(prev.year, prev.month, 18),
      ),
      MonthEntry(
        id: 13,
        monthKey: prev,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Farmácia',
        baseCents: 9000,
        plannedCents: 9000,
        actualCents: 9000,
        status: EntryStatus.done,
        category: 'Saúde',
        paidOn: DateTime(prev.year, prev.month, 20),
      ),
      // Mês atual
      MonthEntry(
        id: 6,
        monthKey: cur,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        sourceId: 1,
        name: 'Salário',
        baseCents: 950000,
        plannedCents: 950000,
        actualCents: 950000,
        status: EntryStatus.done,
      ),
      MonthEntry(
        id: 7,
        monthKey: cur,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 2,
        name: 'Aluguel',
        baseCents: 240000,
        plannedCents: 240000,
        actualCents: 240000,
        status: EntryStatus.done,
        paidOn: DateTime(cur.year, cur.month, 5),
        category: 'Moradia',
      ),
      MonthEntry(
        id: 8,
        monthKey: cur,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 3,
        name: 'Condomínio e Energia',
        baseCents: 75000,
        plannedCents: 75000,
        status: EntryStatus.pending,
        category: 'Moradia',
      ),
      MonthEntry(
        id: 9,
        monthKey: cur,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 1,
        name: 'Nubank •1234',
        baseCents: 250000,
        plannedCents: 250000,
        actualCents: 194500,
        goalCents: 250000,
        status: EntryStatus.pending,
        note: 'Fatura parcial da IA: assinaturas R\$ 140 + parcelas R\$ 620',
        categoryTotals: const {
          'Alimentação': 92000,
          'Assinaturas': 14000,
          'Lazer': 38500,
          'Transporte': 50000,
        },
      ),
      MonthEntry(
        id: 10,
        monthKey: cur,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 2,
        name: 'Itaú Black •8899',
        baseCents: 150000,
        plannedCents: 150000,
        actualCents: 62000,
        goalCents: 150000,
        status: EntryStatus.pending,
        categoryTotals: const {
          'Transporte': 32000,
          'Lazer': 30000,
        },
      ),
      MonthEntry(
        id: 12,
        monthKey: cur,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Conserto do chuveiro',
        baseCents: 18000,
        plannedCents: 18000,
        actualCents: 18000,
        status: EntryStatus.done,
        category: 'Moradia',
        paidOn: DateTime(cur.year, cur.month, 8),
      ),
      MonthEntry(
        id: 14,
        monthKey: cur,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Farmácia',
        baseCents: 8500,
        plannedCents: 8500,
        actualCents: 8500,
        status: EntryStatus.done,
        category: 'Saúde',
        paidOn: DateTime(cur.year, cur.month, 9),
      ),
      MonthEntry(
        id: 15,
        monthKey: cur,
        kind: EntryKind.income,
        source: EntrySource.oneOff,
        name: 'Venda da bicicleta',
        baseCents: 65000,
        plannedCents: 65000,
        actualCents: 65000,
        status: EntryStatus.done,
        paidOn: DateTime(cur.year, cur.month, 7),
      ),
    ];

    _snapshots = [
      InvestmentSnapshot(
        monthKey: prev,
        totalCents: 1810000,
        banks: const [
          BankBalance(name: 'Nubank', amountCents: 1060000),
          BankBalance(name: 'Itaú', amountCents: 750000),
        ],
      ),
      InvestmentSnapshot(
        monthKey: cur,
        totalCents: 2050000,
        banks: const [
          BankBalance(name: 'Nubank', amountCents: 1240000),
          BankBalance(name: 'Itaú', amountCents: 810000),
        ],
      ),
    ];

    _insights = [
      AiInsight(
        id: 'ins_1',
        title: 'Cartão Nubank em 78% da meta',
        body:
            'Você ainda tem R\$ 555,00 de margem até o fim do mês mantendo a sobra mensal de R\$ 2.350,00.',
        severity: InsightSeverity.positive,
        monthKey: cur,
        createdAt: stamp.subtract(const Duration(hours: 2)),
      ),
    ];

    _mutations = [
      AiMutation(
        id: 'mut_1',
        seq: 1,
        createdAt: stamp.subtract(const Duration(hours: 5)),
        toolName: 'update_investment_balance',
        clientName: 'Claude',
        summary:
            'Atualizou o valor investido (${cur.label}) para R\$ 20.500,00',
        entityKey: 'investment:${cur.value}',
      ),
      AiMutation(
        id: 'mut_2',
        seq: 2,
        createdAt: stamp.subtract(const Duration(hours: 4)),
        toolName: 'upsert_recurring_item',
        clientName: 'Claude',
        summary: 'Adicionou receita fixa "Salário" (R\$ 9.500,00)',
        entityKey: 'recurring:1',
      ),
      AiMutation(
        id: 'mut_3',
        seq: 3,
        createdAt: stamp.subtract(const Duration(hours: 3, minutes: 30)),
        toolName: 'upsert_recurring_item',
        clientName: 'Claude',
        summary: 'Adicionou despesa fixa "Aluguel" (R\$ 2.400,00)',
        entityKey: 'recurring:2',
      ),
      AiMutation(
        id: 'mut_4',
        seq: 4,
        createdAt: stamp.subtract(const Duration(hours: 3)),
        toolName: 'upsert_card',
        clientName: 'ChatGPT',
        summary: 'Adicionou cartão Nubank •1234 (meta R\$ 2.500,00)',
        entityKey: 'card:1',
      ),
      AiMutation(
        id: 'mut_5',
        seq: 5,
        createdAt: stamp.subtract(const Duration(hours: 2)),
        toolName: 'update_card_invoice',
        clientName: 'ChatGPT',
        summary:
            'Atualizou fatura Nubank •1234 (${cur.label}) para R\$ 1.945,00',
        entityKey: 'entry:${cur.value}:card:1',
        dependsOnEntities: const ['card:1'],
      ),
      AiMutation(
        id: 'mut_6',
        seq: 6,
        createdAt: stamp.subtract(const Duration(hours: 1)),
        toolName: 'upsert_card',
        clientName: 'Gemini',
        summary: 'Adicionou cartão Itaú Black •8899 (meta R\$ 1.500,00)',
        entityKey: 'card:2',
      ),
      AiMutation(
        id: 'mut_7',
        seq: 7,
        createdAt: stamp.subtract(const Duration(minutes: 30)),
        toolName: 'update_card_invoice',
        clientName: 'Gemini',
        summary:
            'Atualizou fatura Itaú Black •8899 (${cur.label}) para R\$ 620,00',
        entityKey: 'entry:${cur.value}:card:2',
        dependsOnEntities: const ['card:2'],
      ),
    ];
  }

  List<Report> get _currentReports => [
    Report(
      id: 1,
      name: 'Relatório padrão',
      isActive: _activeReportId == 1,
      remoteId: 'default',
    ),
  ];

  void _emitAll() {
    if (_reportsCtrl.isClosed) return;
    _reportsCtrl.add(_currentReports);
    _settingsCtrl.add(_settings);
    _cardsCtrl.add(List.unmodifiable(_cards));
    _recurringCtrl.add(List.unmodifiable(_recurring));
    _annualCtrl.add(List.unmodifiable(_annual));
    _monthsCtrl.add(List.unmodifiable(_months));
    for (final m in _months) {
      _entriesCtrl.add(m);
    }
    _snapshotsCtrl.add(List.unmodifiable(_snapshots));
    _insightsCtrl.add(List.unmodifiable(_insights));
    _mutationsCtrl.add(List.unmodifiable(_mutations));
    _uiPrefsCtrl.add(_uiPrefs);
  }

  @override
  Stream<List<Report>> watchReports() async* {
    yield _currentReports;
    yield* _reportsCtrl.stream;
  }

  @override
  Stream<AppSettings> watchSettings() async* {
    yield _settings;
    yield* _settingsCtrl.stream;
  }

  @override
  Stream<List<CreditCard>> watchCards() async* {
    yield List.unmodifiable(_cards);
    yield* _cardsCtrl.stream;
  }

  @override
  Stream<List<RecurringItem>> watchRecurring() async* {
    yield List.unmodifiable(_recurring);
    yield* _recurringCtrl.stream;
  }

  @override
  Stream<List<AnnualItem>> watchAnnual() async* {
    yield List.unmodifiable(_annual);
    yield* _annualCtrl.stream;
  }

  @override
  Stream<List<MonthKey>> watchMonths() async* {
    yield List.unmodifiable(_months);
    yield* _monthsCtrl.stream;
  }

  @override
  Stream<List<MonthEntry>> watchEntries(MonthKey month) async* {
    yield _entries.where((e) => e.monthKey == month).toList();
    await for (final changedMonth in _entriesCtrl.stream) {
      if (changedMonth == month) {
        yield _entries.where((e) => e.monthKey == month).toList();
      }
    }
  }

  @override
  Stream<List<InvestmentSnapshot>> watchInvestmentSnapshots() async* {
    yield List.unmodifiable(_snapshots);
    yield* _snapshotsCtrl.stream;
  }

  @override
  Stream<List<AiInsight>> watchInsights() async* {
    yield List.unmodifiable(_insights);
    yield* _insightsCtrl.stream;
  }

  @override
  Stream<List<AiMutation>> watchMutations() async* {
    yield List.unmodifiable(_mutations);
    yield* _mutationsCtrl.stream;
  }

  @override
  Stream<UiPreferences> watchUiPreferences() async* {
    yield _uiPrefs;
    yield* _uiPrefsCtrl.stream;
  }

  @override
  Future<void> selectReport(int reportId) async {
    _activeReportId = reportId;
    _reportsCtrl.add(_currentReports);
  }

  @override
  Future<void> saveUiPreferences(UiPreferences prefs) async {
    _uiPrefs = prefs;
    if (!_uiPrefsCtrl.isClosed) _uiPrefsCtrl.add(prefs);
  }

  @override
  Future<List<AiMutation>> undoMutation(String mutationId) async {
    final cascade = computeUndoCascade(_mutations, mutationId);
    if (cascade.isEmpty) return const [];

    final stamp = now;
    final undoneIds = {for (final m in cascade) m.id};

    // Reverte entidades em memória seguindo exatamente a cascata ordenada.
    for (final m in cascade) {
      if (m.entityKey.startsWith('card:')) {
        final cardId = int.tryParse(m.entityKey.split(':').last);
        if (cardId != null) {
          _cards = _cards.where((c) => c.id != cardId).toList();
          _entries = _entries
              .where(
                (e) => !(e.kind == EntryKind.card && e.sourceId == cardId),
              )
              .toList();
        }
      } else if (m.entityKey.startsWith('recurring:')) {
        final itemId = int.tryParse(m.entityKey.split(':').last);
        if (itemId != null) {
          _recurring = _recurring.where((r) => r.id != itemId).toList();
          _entries = _entries
              .where(
                (e) =>
                    !(e.source == EntrySource.recurring &&
                        e.sourceId == itemId),
              )
              .toList();
        }
      } else if (m.entityKey.startsWith('investment:')) {
        final monthVal = int.tryParse(m.entityKey.split(':').last);
        _snapshots = _snapshots
            .where((s) => s.monthKey.value != monthVal)
            .toList();
      } else if (m.entityKey.startsWith('entry:')) {
        final parts = m.entityKey.split(':');
        if (parts.length == 4 && parts[2] == 'card') {
          final monthVal = int.tryParse(parts[1]);
          final cardId = int.tryParse(parts[3]);
          _entries = [
            for (final e in _entries)
              if (e.monthKey.value == monthVal &&
                  e.kind == EntryKind.card &&
                  e.sourceId == cardId)
                e.copyWith(actualCents: () => null, status: EntryStatus.pending)
              else
                e,
          ];
        }
      }
    }

    _mutations = [
      for (final m in _mutations)
        if (undoneIds.contains(m.id))
          m.copyWith(
            status: MutationStatus.undone,
            undoneAt: stamp,
            undoneByRootId: mutationId,
          )
        else
          m,
    ];

    _emitAll();
    return cascade;
  }

  @override
  void dispose() {
    unawaited(_reportsCtrl.close());
    unawaited(_settingsCtrl.close());
    unawaited(_cardsCtrl.close());
    unawaited(_recurringCtrl.close());
    unawaited(_annualCtrl.close());
    unawaited(_monthsCtrl.close());
    unawaited(_entriesCtrl.close());
    unawaited(_snapshotsCtrl.close());
    unawaited(_insightsCtrl.close());
    unawaited(_mutationsCtrl.close());
    unawaited(_uiPrefsCtrl.close());
  }
}
