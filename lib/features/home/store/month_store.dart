import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_generator.dart';
import '../../../domain/rules/month_summary.dart';
import '../../settings/store/base_store.dart';

/// Mês selecionado (compartilhado por Início, Mês atual e Investimentos) e os
/// seus lançamentos — 100% leitura.
///
/// Meses ainda não gravados pela IA são exibidos como projeção calculada na
/// hora a partir do mês base.
class MonthStore {
  MonthStore({
    required FinanceDataSource dataSource,
    required this._base,
  }) : _dataSource = dataSource,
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

  /// Apenas lançamentos efetivamente realizados no mês selecionado.
  /// Meses futuros ficam obrigatoriamente vazios na aba Mês atual.
  late final realizedEntries = computed<List<MonthEntry>>(() {
    final month = _selectedMonth.value;
    if (isFuture.value || isProjection.value) return const [];
    final stored = _stored.value;
    if (stored == null || stored.$1 != month) return const [];
    return stored.$2
        .where((e) => e.isDone && !e.isSkipped && !e.isCardDetail)
        .toList();
  });

  late final realizedIncomes = computed<List<MonthEntry>>(
    () => realizedEntries.value
        .where((e) => e.kind == EntryKind.income)
        .toList(),
  );

  late final realizedExpenses = computed<List<MonthEntry>>(
    () => realizedEntries.value
        .where((e) => e.kind == EntryKind.expense)
        .toList(),
  );

  late final realizedIncomesCents = computed<int>(
    () => realizedIncomes.value.fold(0, (sum, e) => sum + e.valueCents),
  );

  late final realizedExpensesCents = computed<int>(
    () => realizedExpenses.value.fold(0, (sum, e) => sum + e.valueCents),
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
