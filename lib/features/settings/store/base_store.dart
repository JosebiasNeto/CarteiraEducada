import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_codec.dart';

/// Relatórios e, do relatório ativo, o mês base (recorrentes, cartões, anuais)
/// e as configurações.
class BaseStore {
  BaseStore({
    required FinanceRepository repository,
    AppSettings? initialSettings,
  }) : _repository = repository,
       settings = Signal<AppSettings>(
         initialSettings ?? AppSettings(firstMonth: repository.today),
       );

  final FinanceRepository _repository;

  final reports = Signal<List<Report>>(const []);
  final recurring = Signal<List<RecurringItem>>(const []);
  final annual = Signal<List<AnnualItem>>(const []);
  final cards = Signal<List<CreditCard>>(const []);
  final Signal<AppSettings> settings;

  /// Aviso para a interface (ex.: meses reabertos). A tela limpa depois de mostrar.
  final notice = Signal<String?>(null);

  final _subs = <StreamSubscription<Object?>>[];

  MonthKey get today => _repository.today;
  DateTime get now => _repository.now;

  late final activeReport = computed(
    () => reports.value.where((r) => r.isActive).firstOrNull,
  );
  late final activeRecurring = computed(
    () => recurring.value.where((i) => i.isActiveOrFuture(today)).toList(),
  );
  late final activeAnnual = computed(
    () => annual.value.where((i) => i.isActiveOrFuture(today)).toList(),
  );
  late final activeCards = computed(
    () => cards.value.where((c) => c.isActiveOrFuture(today)).toList(),
  );
  late final backupReminderDue = computed(
    () => isBackupReminderDue(
      lastBackupAt: settings.value.lastBackupAt,
      installedAt: settings.value.installedAt,
      now: now,
    ),
  );

  void startListening() {
    if (_subs.isNotEmpty) return;
    _subs
      ..add(_repository.watchReports().listen((v) => reports.value = v))
      ..add(_repository.watchRecurring().listen((v) => recurring.value = v))
      ..add(_repository.watchAnnual().listen((v) => annual.value = v))
      ..add(_repository.watchCards().listen((v) => cards.value = v))
      ..add(_repository.watchSettings().listen((v) => settings.value = v));
  }

  String? cardName(int? id) {
    if (id == null) return null;
    final card = cards.value.where((c) => c.id == id).firstOrNull;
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

  Future<void> setInitialInvestment(int cents) async =>
      _announce(await _repository.setInitialInvestment(cents));

  Future<void> setFirstMonth(MonthKey month) async =>
      _announce(await _repository.setFirstMonth(month));

  void _announce(List<MonthKey> reopened) {
    if (reopened.isEmpty) return;
    notice.value = reopenedNotice(reopened);
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}

String reopenedNotice(List<MonthKey> months) => months.length == 1
    ? '${_cap(months.single.label)} foi reaberto para conferir de novo.'
    : '${months.length} meses foram reabertos para conferir de novo.';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
