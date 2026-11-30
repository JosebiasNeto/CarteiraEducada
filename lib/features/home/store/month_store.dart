import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_closing.dart';
import '../../../domain/rules/month_generator.dart';
import '../../../domain/rules/month_pendencies.dart';
import '../../../domain/rules/month_summary.dart';
import '../../investments/store/investment_store.dart';
import '../../settings/store/base_store.dart';

/// Mês selecionado (compartilhado por Início, Receitas, Despesas e
/// Investimentos), os lançamentos dele e as ações sobre eles.
///
/// Mês não gravado é projeção calculada na hora a partir do mês base;
/// a primeira edição grava o mês.
class MonthStore {
  MonthStore({
    required FinanceRepository repository,
    required BaseStore base,
    required InvestmentStore investment,
  }) : _repository = repository,
       _base = base,
       _investment = investment;

  final FinanceRepository _repository;
  final BaseStore _base;
  final InvestmentStore _investment;

  late final selectedMonth = Signal<MonthKey>(_repository.today);

  /// Lançamentos gravados do último mês observado.
  final _stored = Signal<(MonthKey, List<MonthEntry>)?>(null);

  StreamSubscription<List<MonthEntry>>? _sub;
  void Function()? _cleanup;

  MonthKey get today => _repository.today;
  DateTime get now => _repository.now;

  late final record = computed(() {
    final month = selectedMonth.value;
    return _investment.months.value
        .where((m) => m.monthKey == month)
        .firstOrNull;
  });

  late final isProjection = computed(() => record.value == null);
  late final isClosed = computed(() => record.value?.isClosed ?? false);
  late final isFuture = computed(() => selectedMonth.value.isAfter(today));
  late final isCurrent = computed(() => selectedMonth.value == today);

  late final entries = computed<List<MonthEntry>>(() {
    final month = selectedMonth.value;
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

  late final pendencies = computed(
    () => pendingItemsOf(
      month: selectedMonth.value,
      entries: entries.value,
      today: today,
      todayDay: now.day,
    ),
  );

  /// Meses anteriores (até o mês anterior ao atual/selecionado) ainda abertos (D5).
  late final unclosedPrevious = computed(() {
    final limit = selectedMonth.value.isAfter(today)
        ? today
        : selectedMonth.value;
    return unclosedPreviousMonths(
      currentMonth: limit,
      firstMonth: _base.settings.value.firstMonth,
      months: _investment.months.value,
    );
  });

  late final incomes = computed(
    () => entries.value.where((e) => e.kind == EntryKind.income).toList(),
  );
  late final expenses = computed(
    () => entries.value.where((e) => e.kind != EntryKind.income).toList(),
  );

  /// Saldo esperado do investimento depois do fechamento do mês selecionado.
  late final expectedBalance = computed(
    () => _investment.ledger.value.expectedEndOf(
      selectedMonth.value,
      summary.value.investmentDeltaCents,
    ),
  );

  void startListening() {
    _cleanup ??= effect(() {
      final month = selectedMonth.value;
      untracked(() => _watch(month));
    });
  }

  void _watch(MonthKey month) {
    _sub?.cancel();
    _sub = _repository
        .watchEntries(month)
        .listen((list) => _stored.value = (month, list));
  }

  // ------------------------------------------------------------ navegação

  void selectMonth(MonthKey month) => selectedMonth.value = month;
  void goPrevious() => selectedMonth.value = selectedMonth.value.previous;
  void goNext() => selectedMonth.value = selectedMonth.value.next;
  void goToday() => selectedMonth.value = today;

  // ------------------------------------------------------------ lançamentos

  /// Confirma com o valor informado (ou o atual, se `null`).
  Future<void> confirm(MonthEntry e, {int? valueCents, int? day}) => _save(
    e.copyWith(
      status: EntryStatus.done,
      actualCents: () => valueCents ?? e.valueCents,
      day: day == null ? null : () => selectedMonth.value.clampDay(day),
    ),
  );

  /// Só altera o previsto, sem confirmar.
  Future<void> savePlanned(
    MonthEntry e, {
    required int plannedCents,
    int? day,
  }) => _save(
    e.copyWith(
      plannedCents: plannedCents,
      day: day == null ? null : () => selectedMonth.value.clampDay(day),
    ),
  );

  Future<void> skip(MonthEntry e) =>
      _save(e.copyWith(status: EntryStatus.skipped));

  /// Volta para previsto, descartando o real.
  Future<void> undo(MonthEntry e) =>
      _save(e.copyWith(status: EntryStatus.pending, actualCents: () => null));

  /// Fatura: atualiza o total real (não marca como paga).
  Future<void> setCardActual(MonthEntry card, int? actualCents) =>
      _save(card.copyWith(actualCents: () => actualCents));

  /// Fatura: "+ Somar compra" soma ao total real sem guardar a compra.
  Future<void> addToCard(MonthEntry card, int cents) =>
      setCardActual(card, (card.actualCents ?? 0) + cents);

  /// Passa um pagamento para o mês seguinte.
  Future<void> moveToNextMonth(MonthEntry e, {int? day}) =>
      moveToMonth(e, e.monthKey.next, day: day);

  /// Passa um pagamento para `target` (mantendo o mês de origem).
  Future<void> moveToMonth(MonthEntry e, MonthKey target, {int? day}) async {
    final reopened = await _repository.moveEntry(e, target, day: day);
    if (reopened.isNotEmpty) {
      _announce(reopened);
    } else {
      _base.notice.value = '${e.name} movido para ${target.label}.';
    }
  }

  Future<void> addOneOff({
    required EntryKind kind,
    required String name,
    required int amountCents,
    int? day,
    int? paidWithCardId,
    bool isInvestmentMove = false,
  }) async {
    final month = selectedMonth.value;
    _announce(
      await _repository.addEntry(
        MonthEntry(
          monthKey: month,
          kind: kind,
          source: EntrySource.oneOff,
          name: name,
          baseCents: amountCents,
          plannedCents: amountCents,
          paidWithCardId: kind == EntryKind.expense && !isInvestmentMove
              ? paidWithCardId
              : null,
          isInvestmentMove: isInvestmentMove,
          day: day == null ? null : month.clampDay(day),
        ),
      ),
    );
  }

  Future<void> deleteEntry(MonthEntry e) async =>
      _announce(await _repository.deleteEntry(e));

  // ------------------------------------------------------------ fechamento

  ClosingCheck checkClose({int? informedBalanceCents}) => checkClosing(
    month: selectedMonth.value,
    today: today,
    entries: entries.value,
    ledger: _investment.ledger.value,
    informedBalanceCents: informedBalanceCents,
  );

  /// Lança o ajuste sugerido como item avulso marcado como "ajuste".
  Future<void> addAdjustment(SuggestedAdjustment adjustment) async {
    final month = selectedMonth.value;
    _announce(
      await _repository.addEntry(
        MonthEntry(
          monthKey: month,
          kind: adjustment.kind == FlowKind.income
              ? EntryKind.income
              : EntryKind.expense,
          source: EntrySource.adjustment,
          name: adjustment.label,
          baseCents: adjustment.amountCents,
          plannedCents: adjustment.amountCents,
          actualCents: adjustment.amountCents,
          status: EntryStatus.done,
          day: month.clampDay(now.day),
        ),
      ),
    );
  }

  /// Fecha o mês se as travas passarem. Devolve a conferência.
  Future<ClosingCheck> close({int? informedBalanceCents}) async {
    final check = checkClose(informedBalanceCents: informedBalanceCents);
    if (!check.canClose) return check;
    await _repository.closeMonth(
      selectedMonth.value,
      deltaCents: check.deltaCents,
      closingBalanceCents: check.expectedBalanceCents,
    );
    return check;
  }

  Future<void> reopen() async =>
      _announce(await _repository.reopenMonth(selectedMonth.value));

  Future<void> _save(MonthEntry e) async =>
      _announce(await _repository.saveEntry(e));

  void _announce(List<MonthKey> reopened) {
    if (reopened.isEmpty) return;
    _base.notice.value = reopenedNotice(reopened);
  }

  void dispose() {
    _cleanup?.call();
    _cleanup = null;
    _sub?.cancel();
    _sub = null;
  }
}
