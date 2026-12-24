import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';

/// Lançamentos dos meses gravados, para o detalhamento de uma despesa e os
/// analisadores que comparam meses. Fica escutando: a primeira leitura pode vir incompleta
/// da cópia local.
class PaymentHistoryStore {
  PaymentHistoryStore({required this._dataSource, this.lastMonths});

  final FinanceDataSource _dataSource;

  /// Lê só os últimos meses até o atual. `null` lê todos os gravados.
  final int? lastMonths;
  final _months = signal<List<MonthKey>?>(null);
  final _entriesByMonth = signal<Map<MonthKey, List<MonthEntry>>>(const {});
  final _hasError = signal(false);

  StreamSubscription<List<MonthKey>>? _monthsSub;
  final _subs = <MonthKey, StreamSubscription<List<MonthEntry>>>{};
  var _isDisposed = false;

  late final ReadonlySignal<Map<MonthKey, List<MonthEntry>>> entriesByMonth =
      _entriesByMonth.readonly();
  late final ReadonlySignal<bool> hasError = _hasError.readonly();
  late final isLoading = computed(() {
    final months = _months.value;
    return months == null ||
        months.any((m) => !_entriesByMonth.value.containsKey(m));
  });

  void startListening() {
    if (_isDisposed) return;
    _monthsSub ??= _dataSource.watchMonths().listen(
      _onMonths,
      onError: _onError,
    );
  }

  List<MonthKey> _limited(List<MonthKey> stored) {
    final limit = lastMonths;
    if (limit == null) return stored;
    final past = [
      for (final m in stored)
        if (!m.isAfter(_dataSource.today)) m,
    ]..sort();
    return past.length > limit ? past.sublist(past.length - limit) : past;
  }

  void _onMonths(List<MonthKey> stored) {
    if (_isDisposed) return;
    final months = _limited(stored);
    for (final gone in _subs.keys.where((m) => !months.contains(m)).toList()) {
      unawaited(_subs.remove(gone)?.cancel());
    }
    batch(() {
      _months.value = months;
      _entriesByMonth.value = {
        for (final e in _entriesByMonth.value.entries)
          if (months.contains(e.key)) e.key: e.value,
      };
    });
    for (final month in months) {
      _subs[month] ??= _dataSource.watchEntries(month).listen((entries) {
        if (_isDisposed) return;
        _entriesByMonth.value = {..._entriesByMonth.value, month: entries};
      }, onError: _onError);
    }
  }

  void _onError(Object _, StackTrace _) {
    if (!_isDisposed) _hasError.value = true;
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    unawaited(_monthsSub?.cancel());
    _monthsSub = null;
    for (final sub in _subs.values) {
      unawaited(sub.cancel());
    }
    _subs.clear();
  }
}
