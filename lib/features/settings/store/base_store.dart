import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/base_totals.dart';

/// Relatórios e, do relatório ativo, o mês base (recorrentes, cartões, anuais)
/// e as configurações — 100% leitura (alimentado pela IA via MCP).
class BaseStore {
  BaseStore({
    required FinanceDataSource dataSource,
    AppSettings? initialSettings,
  }) : _dataSource = dataSource,
       _settings = signal<AppSettings>(
         initialSettings ?? AppSettings(firstMonth: dataSource.today),
       );

  FinanceDataSource _dataSource;

  final _reports = signal<List<Report>>(const []);
  final _recurring = signal<List<RecurringItem>>(const []);
  final _annual = signal<List<AnnualItem>>(const []);
  final _cards = signal<List<CreditCard>>(const []);
  final Signal<AppSettings> _settings;

  /// Aviso para a interface (ex.: ação concluída/simulação). A tela limpa após exibir.
  final _notice = signal<String?>(null);

  late final ReadonlySignal<List<Report>> reports = _reports.readonly();
  late final ReadonlySignal<List<RecurringItem>> recurring =
      _recurring.readonly();
  late final ReadonlySignal<List<AnnualItem>> annual = _annual.readonly();
  late final ReadonlySignal<List<CreditCard>> cards = _cards.readonly();
  late final ReadonlySignal<AppSettings> settings = _settings.readonly();
  late final ReadonlySignal<String?> notice = _notice.readonly();

  final _subs = <StreamSubscription<Object?>>[];
  var _isDisposed = false;

  MonthKey get today => _dataSource.today;
  DateTime get now => _dataSource.now;

  late final activeReport = computed(
    () => _reports.value.where((r) => r.isActive).firstOrNull,
  );
  late final activeRecurring = computed(
    () => _recurring.value.where((i) => i.isActiveOrFuture(today)).toList(),
  );
  late final activeAnnual = computed(
    () => _annual.value.where((i) => i.isActiveOrFuture(today)).toList(),
  );
  late final activeCards = computed(
    () => _cards.value.where((c) => c.isActiveOrFuture(today)).toList(),
  );

  /// Totais do mês base, com o que vale no mês de hoje.
  late final totals = computed(
    () => baseTotals(
      month: today,
      recurring: _recurring.value,
      cards: _cards.value,
    ),
  );

  void showNotice(String message) {
    if (_isDisposed) return;
    _notice.value = message;
  }

  void clearNotice() {
    if (_isDisposed) return;
    _notice.value = null;
  }

  void startListening() {
    if (_isDisposed || _subs.isNotEmpty) return;
    _subs
      ..add(
        _dataSource.watchReports().listen((v) {
          if (!_isDisposed) _reports.value = v;
        }),
      )
      ..add(
        _dataSource.watchRecurring().listen((v) {
          if (!_isDisposed) _recurring.value = v;
        }),
      )
      ..add(
        _dataSource.watchAnnual().listen((v) {
          if (!_isDisposed) _annual.value = v;
        }),
      )
      ..add(
        _dataSource.watchCards().listen((v) {
          if (!_isDisposed) _cards.value = v;
        }),
      )
      ..add(
        _dataSource.watchSettings().listen((v) {
          if (!_isDisposed) _settings.value = v;
        }),
      );
  }

  void rebind(FinanceDataSource dataSource) {
    if (_isDisposed || identical(_dataSource, dataSource)) return;
    _dataSource = dataSource;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _reports.value = const [];
    _recurring.value = const [];
    _annual.value = const [];
    _cards.value = const [];
    _settings.value = AppSettings(firstMonth: dataSource.today);
    startListening();
  }

  String? cardName(int? id) {
    if (id == null) return null;
    final card = _cards.value.where((c) => c.id == id).firstOrNull;
    return card?.currentOrNext(today).label;
  }

  /// Troca apenas qual relatório o usuário visualiza neste aparelho.
  Future<void> selectReport(int id) => _dataSource.selectReport(id);

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
  }
}
