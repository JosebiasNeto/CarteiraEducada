import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_generator.dart';
import '../../../domain/rules/month_summary.dart';
import '../../settings/store/base_store.dart';

/// Mês selecionado (compartilhado por Início, Mês atual e Investimentos), os
/// lançamentos dele e as ações sobre eles.
///
/// Mês não gravado é projeção calculada na hora a partir do mês base;
/// a primeira edição grava o mês.
class MonthStore {
  MonthStore({required FinanceRepository repository, required BaseStore base})
    : _repository = repository,
      _base = base;

  final FinanceRepository _repository;
  final BaseStore _base;

  /// Meses gravados. Os outros são projeção.
  final _months = Signal<List<MonthKey>>(const []);

  late final selectedMonth = Signal<MonthKey>(_repository.today);

  /// Lançamentos gravados do último mês observado.
  final _stored = Signal<(MonthKey, List<MonthEntry>)?>(null);

  StreamSubscription<List<MonthKey>>? _monthsSub;
  StreamSubscription<List<MonthEntry>>? _sub;
  void Function()? _cleanup;

  MonthKey get today => _repository.today;
  DateTime get now => _repository.now;

  late final isProjection = computed(
    () => !_months.value.contains(selectedMonth.value),
  );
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

  void startListening() {
    _monthsSub ??= _repository.watchMonths().listen((v) => _months.value = v);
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

  /// Marca como executado, com o valor informado (ou o atual, se `null`).
  /// Fatura paga sem nenhum valor informado fica em zero: pagar só sinaliza o
  /// pagamento, e a meta nunca vira gasto.
  Future<void> confirm(MonthEntry e, {int? valueCents}) =>
      _repository.saveEntry(
        e.copyWith(
          status: EntryStatus.done,
          actualCents: () =>
              valueCents ??
              e.actualCents ??
              (e.kind == EntryKind.card ? 0 : null),
        ),
      );

  /// Ajusta o valor só neste mês, sem mudar a situação.
  Future<void> adjust(MonthEntry e, {required int valueCents}) =>
      _repository.saveEntry(
        e.copyWith(
          plannedCents: e.isDone ? null : valueCents,
          actualCents: () => e.isDone ? valueCents : null,
        ),
      );

  // ------------------------------------------------------------ valor base

  /// O item do mês base de onde o lançamento veio (fixo ou anual), vigente no
  /// mês dele. `null` para avulso, fatura ou item que já saiu do mês base.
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

  /// Vale sugerir mudar o mês base: o lançamento vem dele e o novo valor é
  /// diferente do valor base.
  bool suggestsBaseChange(MonthEntry e, int newCents) =>
      newCents != e.baseCents && baseItemOf(e) != null;

  /// Muda o valor do mês base a partir do mês do lançamento. O lançamento
  /// passa a valer o novo valor como base, sem ficar "ajustado".
  Future<MonthEntry> updateBaseValue(MonthEntry e, int cents) async {
    switch (baseItemOf(e)) {
      case RecurringItem r:
        await _base.saveRecurring(
          RecurringItem(
            id: r.id,
            kind: r.kind,
            name: r.name,
            amountCents: cents,
            paidWithCardId: r.paidWithCardId,
            isInvestmentMove: r.isInvestmentMove,
            validFrom: r.validFrom,
            validTo: r.validTo,
            sortOrder: r.sortOrder,
          ),
          applyFrom: e.monthKey,
        );
      case AnnualItem a:
        await _base.saveAnnual(
          AnnualItem(
            id: a.id,
            kind: a.kind,
            name: a.name,
            monthOfYear: a.monthOfYear,
            amountCents: cents,
            paidWithCardId: a.paidWithCardId,
            isInvestmentMove: a.isInvestmentMove,
            validFrom: a.validFrom,
            validTo: a.validTo,
          ),
          applyFrom: e.monthKey,
        );
      default:
        return e;
    }
    // O mês base mexeu no lançamento (se estava intocado): relê do banco.
    final fresh = (await _repository.readEntries(
      e.monthKey,
    )).where((x) => x.id == e.id).firstOrNull;
    return (fresh ?? e).copyWith(baseCents: cents);
  }

  /// Remove só deste mês um item que vem do mês base ou dos anuais.
  Future<void> skip(MonthEntry e) =>
      _repository.saveEntry(e.copyWith(status: EntryStatus.skipped));

  /// Volta para previsto. A fatura mantém o valor atual.
  Future<void> undo(MonthEntry e) => _repository.saveEntry(
    e.copyWith(
      status: EntryStatus.pending,
      actualCents: e.kind == EntryKind.card ? null : () => null,
    ),
  );

  /// Atualiza o valor atual da fatura (não marca como paga).
  Future<void> setCardActual(MonthEntry card, int? actualCents) =>
      _repository.saveEntry(card.copyWith(actualCents: () => actualCents));

  /// Passa um pagamento para o mês seguinte.
  Future<void> moveToNextMonth(MonthEntry e) => moveToMonth(e, e.monthKey.next);

  /// Passa um pagamento para `target` (mantendo o mês de origem).
  Future<void> moveToMonth(MonthEntry e, MonthKey target) async {
    await _repository.moveEntry(e, target);
    _base.notice.value = '${e.name} movido para ${target.label}.';
  }

  /// Avulso: só neste mês. `isDone`: já foi recebido ou pago.
  Future<void> addOneOff({
    required EntryKind kind,
    required String name,
    required int amountCents,
    bool isDone = false,
  }) {
    final month = selectedMonth.value;
    return _repository.addEntry(
      MonthEntry(
        monthKey: month,
        kind: kind,
        source: EntrySource.oneOff,
        name: name,
        baseCents: amountCents,
        plannedCents: amountCents,
        actualCents: isDone ? amountCents : null,
        status: isDone ? EntryStatus.done : EntryStatus.pending,
      ),
    );
  }

  Future<void> deleteEntry(MonthEntry e) => _repository.deleteEntry(e);

  void dispose() {
    _cleanup?.call();
    _cleanup = null;
    _monthsSub?.cancel();
    _monthsSub = null;
    _sub?.cancel();
    _sub = null;
  }
}
