import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/card_banks.dart';
import '../../../domain/rules/month_generator.dart';
import '../../../domain/rules/month_summary.dart';
import '../../settings/store/base_store.dart';

/// Mês selecionado e os seus lançamentos — 100% leitura. A instância do GetIt
/// é compartilhada por Mês atual e Investimentos; o Início e as páginas dos
/// analisadores usam as suas.
///
/// Meses ainda não gravados pela IA são exibidos como projeção calculada na
/// hora a partir do mês base.
class MonthStore {
  MonthStore({required FinanceDataSource dataSource, required this._base})
    : _dataSource = dataSource,
      _selectedMonth = signal<MonthKey>(dataSource.today);

  FinanceDataSource _dataSource;
  final BaseStore _base;

  /// Meses gravados no Firestore/fonte de dados. Os outros são projeção.
  final _months = signal<List<MonthKey>>(const []);
  final Signal<MonthKey> _selectedMonth;

  /// Lançamentos gravados do último mês observado.
  final _stored = signal<(MonthKey, List<MonthEntry>)?>(null);

  late final ReadonlySignal<MonthKey> selectedMonth = _selectedMonth.readonly();

  StreamSubscription<List<MonthKey>>? _monthsSub;
  StreamSubscription<List<MonthEntry>>? _sub;
  EffectCleanup? _cleanup;
  var _isDisposed = false;

  /// A fonte de dados da conta atual (muda no login).
  FinanceDataSource get dataSource => _dataSource;

  MonthKey get today => _dataSource.today;
  DateTime get now => _dataSource.now;

  late final isProjection = computed(
    () => !_months.value.contains(_selectedMonth.value),
  );
  late final isCurrent = computed(() => _selectedMonth.value == today);
  late final isFuture = computed(() => _selectedMonth.value.isAfter(today));
  late final isPast = computed(() => _selectedMonth.value.isBefore(today));

  late final entries = computed<List<MonthEntry>>(() {
    final month = _selectedMonth.value;
    if (isProjection.value) {
      return generateMonth(
        month: month,
        recurring: _base.recurring.value,
        annual: _base.annual.value,
        cards: _base.cards.value,
      );
    }
    final stored = _stored.value;
    return stored != null && stored.$1 == month ? stored.$2 : const [];
  });

  late final summary = computed(() => MonthSummary.of(entries.value));

  /// As faturas do mês, uma por banco.
  late final bankInvoices = computed(
    () => groupByBank(summary.value.cards, (cardId) {
      for (final c in _base.cards.value) {
        if (c.id == cardId) return c.bank;
      }
      return null;
    }),
  );

  /// Contas deste mês que já foram pagas (ou recebidas) antes, em outro.
  late final paidEarly = computed(
    () => entries.value.where((e) => e.isPaidEarly).toList(),
  );

  /// Receitas ou despesas do mês, já realizadas ou ainda esperadas. As faturas
  /// de cartão ficam fora (aparecem consolidadas no Mês atual), assim como o
  /// que foi removido do mês e o detalhe de fatura.
  List<MonthEntry> _flow({required bool incomes, required bool done}) {
    final kind = incomes ? EntryKind.income : EntryKind.expense;
    return entries.value
        .where(
          (e) =>
              e.kind == kind &&
              e.isDone == done &&
              !e.isSkipped &&
              !e.isCardDetail,
        )
        .toList();
  }

  late final realizedIncomes = computed(() => _flow(incomes: true, done: true));
  late final pendingIncomes = computed(() => _flow(incomes: true, done: false));
  late final realizedExpenses = computed(
    () => _flow(incomes: false, done: true),
  );
  late final pendingExpenses = computed(
    () => _flow(incomes: false, done: false),
  );

  void startListening() {
    if (_isDisposed) return;
    _monthsSub ??= _dataSource.watchMonths().listen((v) {
      if (!_isDisposed) _months.value = v;
    });
    _cleanup ??= effect(() {
      final month = _selectedMonth.value;
      untracked(() => _watch(month));
    });
  }

  void rebind(FinanceDataSource dataSource) {
    if (_isDisposed || identical(_dataSource, dataSource)) return;
    _dataSource = dataSource;
    unawaited(_monthsSub?.cancel());
    _monthsSub = null;
    unawaited(_sub?.cancel());
    _sub = null;
    _months.value = const [];
    _stored.value = null;
    _monthsSub = _dataSource.watchMonths().listen((v) {
      if (!_isDisposed) _months.value = v;
    });
    _watch(_selectedMonth.value);
  }

  void _watch(MonthKey month) {
    if (_isDisposed) return;
    unawaited(_sub?.cancel());
    _sub = _dataSource.watchEntries(month).listen((list) {
      if (!_isDisposed) _stored.value = (month, list);
    });
  }

  /// Item do mês base de onde o lançamento veio (fixo ou anual), se houver.
  Object? baseItemOf(MonthEntry e) {
    if (e.sourceId == null) return null;
    return switch (e.source) {
      EntrySource.recurring =>
        _base.recurring.value
            .where((r) => r.id == e.sourceId)
            .firstOrNull
            ?.at(e.monthKey),
      EntrySource.annual =>
        _base.annual.value
            .where((a) => a.id == e.sourceId)
            .firstOrNull
            ?.at(e.monthKey),
      _ => null,
    };
  }

  void selectMonth(MonthKey month) {
    if (_isDisposed) return;
    _selectedMonth.value = month;
  }

  void goPrevious() {
    if (_isDisposed) return;
    _selectedMonth.value = _selectedMonth.value.previous;
  }

  void goNext() {
    if (_isDisposed) return;
    _selectedMonth.value = _selectedMonth.value.next;
  }

  void goToday() {
    if (_isDisposed) return;
    _selectedMonth.value = today;
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _cleanup?.call();
    _cleanup = null;
    unawaited(_monthsSub?.cancel());
    _monthsSub = null;
    unawaited(_sub?.cancel());
    _sub = null;
  }
}
