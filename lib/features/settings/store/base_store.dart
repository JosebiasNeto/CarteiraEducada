import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/card_rules.dart';

/// Mês base (recorrentes, cartões, anuais) e configurações.
class BaseStore {
  BaseStore({required FinanceRepository repository}) : _repository = repository;

  final FinanceRepository _repository;

  final recurring = Signal<List<RecurringItem>>(const []);
  final annual = Signal<List<AnnualItem>>(const []);
  final cards = Signal<List<CreditCard>>(const []);
  late final settings = Signal<AppSettings>(
    AppSettings(firstMonth: _repository.today),
  );

  /// Aviso para a interface (ex.: meses reabertos). A tela limpa depois de mostrar.
  final notice = Signal<String?>(null);

  final _subs = <StreamSubscription<Object?>>[];

  MonthKey get today => _repository.today;

  late final activeRecurring = computed(
    () => recurring.value.where((i) => i.isActiveIn(today)).toList(),
  );
  late final activeAnnual = computed(
    () => annual.value
        .where((i) => i.validTo == null || !i.validTo!.isBefore(today))
        .toList(),
  );
  late final activeCards = computed(
    () => cards.value.where((c) => c.isActiveIn(today)).toList(),
  );
  late final canAddCard = computed(
    () => activeCards.value.length < maxActiveCards,
  );

  void startListening() {
    if (_subs.isNotEmpty) return;
    _subs
      ..add(_repository.watchRecurring().listen((v) => recurring.value = v))
      ..add(_repository.watchAnnual().listen((v) => annual.value = v))
      ..add(_repository.watchCards().listen((v) => cards.value = v))
      ..add(_repository.watchSettings().listen((v) => settings.value = v));
  }

  String? cardName(int? id) {
    if (id == null) return null;
    return cards.value.where((c) => c.id == id).firstOrNull?.label;
  }

  Future<void> saveRecurring(RecurringItem item) =>
      _repository.saveRecurring(item);
  Future<void> archiveRecurring(RecurringItem item) =>
      _repository.archiveRecurring(item);

  Future<void> saveAnnual(AnnualItem item) => _repository.saveAnnual(item);
  Future<void> archiveAnnual(AnnualItem item) =>
      _repository.archiveAnnual(item);

  /// Devolve `false` se já houver 5 cartões ativos.
  Future<bool> saveCard(CreditCard card) async {
    if (card.id <= 0 && !canAddCard.value) return false;
    await _repository.saveCard(card);
    return true;
  }

  Future<void> archiveCard(CreditCard card) => _repository.archiveCard(card);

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
