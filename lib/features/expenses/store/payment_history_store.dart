import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';

/// Lançamentos de todos os meses gravados, enquanto o detalhamento de uma
/// despesa está aberto. Fica escutando: a primeira leitura pode vir incompleta
/// da cópia local.
class PaymentHistoryStore {
  PaymentHistoryStore({required this._dataSource});

  final FinanceDataSource _dataSource;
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
    _monthsSub ??= _dataSource.watchMonths().listen(_onMonths, onError: _onError);
  }

  void _onMonths(List<MonthKey> months) {
    if (_isDisposed) return;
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
