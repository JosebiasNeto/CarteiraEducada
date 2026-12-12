import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_codec.dart';
import '../../../domain/rules/base_totals.dart';

/// Relatórios e, do relatório ativo, o mês base (recorrentes, cartões, anuais)
/// e as configurações.
class BaseStore {
  BaseStore({
    required FinanceRepository repository,
    AppSettings? initialSettings,
  }) : _repository = repository,
       _settings = signal<AppSettings>(
         initialSettings ?? AppSettings(firstMonth: repository.today),
       );

  final FinanceRepository _repository;

  final _reports = signal<List<Report>>(const []);
  final _recurring = signal<List<RecurringItem>>(const []);
  final _annual = signal<List<AnnualItem>>(const []);
  final _cards = signal<List<CreditCard>>(const []);
  final Signal<AppSettings> _settings;

  /// Aviso para a interface (ex.: pagamento movido). A tela limpa depois de mostrar.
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

  MonthKey get today => _repository.today;
  DateTime get now => _repository.now;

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
  late final backupReminderDue = computed(
    () => isBackupReminderDue(
      lastBackupAt: _settings.value.lastBackupAt,
      installedAt: _settings.value.installedAt,
      now: now,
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
        _repository.watchReports().listen((v) {
          if (!_isDisposed) _reports.value = v;
        }),
      )
      ..add(
        _repository.watchRecurring().listen((v) {
          if (!_isDisposed) _recurring.value = v;
        }),
      )
      ..add(
        _repository.watchAnnual().listen((v) {
          if (!_isDisposed) _annual.value = v;
        }),
      )
      ..add(
        _repository.watchCards().listen((v) {
          if (!_isDisposed) _cards.value = v;
        }),
      )
      ..add(
        _repository.watchSettings().listen((v) {
          if (!_isDisposed) _settings.value = v;
        }),
      );
  }

  String? cardName(int? id) {
    if (id == null) return null;
    final card = _cards.value.where((c) => c.id == id).firstOrNull;
    return card?.currentOrNext(today).label;
  }

  Future<void> selectReport(int id) => _repository.selectReport(id);

  Future<void> renameReport(int id, String name) =>
      _repository.renameReport(id, name);

  Future<void> deleteReport(int id) => _repository.deleteReport(id);

  Future<void> completeOnboarding({
    int initialInvestmentCents = 0,
    List<CreditCard> cards = const [],
    List<RecurringItem> recurring = const [],
  }) => _repository.completeOnboarding(
    initialInvestmentCents: initialInvestmentCents,
    cards: cards,
    recurring: recurring,
  );

  Future<void> saveRecurring(RecurringItem item, {MonthKey? applyFrom}) =>
      _repository.saveRecurring(item, applyFrom: applyFrom);
  Future<void> archiveRecurring(RecurringItem item, {MonthKey? endFrom}) =>
      _repository.archiveRecurring(item, endFrom: endFrom);

  Future<void> saveAnnual(AnnualItem item, {MonthKey? applyFrom}) =>
      _repository.saveAnnual(item, applyFrom: applyFrom);
  Future<void> archiveAnnual(AnnualItem item, {MonthKey? endFrom}) =>
      _repository.archiveAnnual(item, endFrom: endFrom);

  Future<void> saveCard(CreditCard card, {MonthKey? applyFrom}) =>
      _repository.saveCard(card, applyFrom: applyFrom);

  Future<void> archiveCard(CreditCard card, {MonthKey? endFrom}) =>
      _repository.archiveCard(card, endFrom: endFrom);

  Future<void> setInitialInvestment(int cents, MonthKey month) =>
      _repository.setInitialInvestment(cents, month);

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
  }
}
