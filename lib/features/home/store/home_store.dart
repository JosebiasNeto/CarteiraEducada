import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/home_analysis.dart';
import '../../expenses/store/payment_history_store.dart';
import '../../settings/store/base_store.dart';
import 'month_store.dart';

/// Dados dos analisadores do Início, sempre do mês de hoje. O mês escolhido
/// nas outras abas não interfere aqui, nem o contrário.
class HomeStore {
  HomeStore({required FinanceDataSource dataSource, required this.base})
    : month = MonthStore(dataSource: dataSource, base: base),
      _now = signal(dataSource.now);

  /// Quantos meses a comparação e os gastos repetidos leem.
  static const historyMonths = 6;

  final BaseStore base;
  final MonthStore month;
  final Signal<DateTime> _now;
  final _history = signal<PaymentHistoryStore?>(null);
  var _isDisposed = false;

  late final ReadonlySignal<DateTime> now = _now.readonly();

  late final spendable = computed(() => Spendable.of(month.entries.value));
  late final bills = computed(
    () => billsOf(
      month.entries.value,
      recurring: base.recurring.value,
      now: _now.value,
    ),
  );
  late final extras = computed(() => extraIncomes(month.entries.value));
  late final pace = computed(
    () => MonthPace.of(month.entries.value, _now.value),
  );

  late final historyEntries = computed<Map<MonthKey, List<MonthEntry>>>(
    () => _history.value?.entriesByMonth.value ?? const {},
  );
  late final monthTotals = computed(() => compareMonths(historyEntries.value));
  late final repeated = computed(() => recurringSpends(historyEntries.value));

  void startListening() => month.startListening();

  /// Começa a ler os últimos meses, só quando algum analisador precisa.
  void loadHistory() {
    if (_isDisposed || _history.value != null) return;
    _history.value = PaymentHistoryStore(
      dataSource: month.dataSource,
      lastMonths: historyMonths,
    )..startListening();
  }

  /// O app pode ter ficado aberto até outro dia ou outro mês.
  void refreshToday() {
    if (_isDisposed) return;
    _now.value = month.now;
    if (month.selectedMonth.value == month.today) return;
    month.goToday();
    _restartHistory();
  }

  void rebind(FinanceDataSource dataSource) {
    if (_isDisposed) return;
    month.rebind(dataSource);
    _now.value = dataSource.now;
    _restartHistory();
  }

  void _restartHistory() {
    final previous = _history.value;
    if (previous == null) return;
    _history.value = null;
    previous.dispose();
    loadHistory();
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _history.value?.dispose();
    month.dispose();
  }
}
