import 'package:drift/drift.dart';

import '../../core/month/month_key.dart';
import '../../domain/models/models.dart';
import '../db/app_database.dart';

MonthKey? _mk(int? v) => v == null ? null : MonthKey.fromInt(v);

Report reportFromRow(ReportRow r) =>
    Report(id: r.id, name: r.name, isActive: r.isActive);

RecurringVersion recurringVersionFromRow(RecurringVersionRow r) =>
    RecurringVersion(
      id: r.id,
      itemId: r.itemId,
      name: r.name,
      amountCents: r.amountCents,
      day: r.day,
      paidWithCardId: r.paidWithCardId,
      isInvestmentMove: r.isInvestmentMove,
      validFrom: _mk(r.validFrom),
      validTo: _mk(r.validTo),
    );

RecurringItem recurringFromRow(
  RecurringItemRow r, [
  List<RecurringVersion> versions = const [],
]) => RecurringItem(
  id: r.id,
  kind: r.kind,
  name: r.name,
  amountCents: r.amountCents,
  day: r.day,
  paidWithCardId: r.paidWithCardId,
  isInvestmentMove: r.isInvestmentMove,
  validFrom: _mk(r.validFrom),
  validTo: _mk(r.validTo),
  sortOrder: r.sortOrder,
  versions: versions,
);

AnnualVersion annualVersionFromRow(AnnualVersionRow r) => AnnualVersion(
  id: r.id,
  itemId: r.itemId,
  kind: r.kind,
  name: r.name,
  monthOfYear: r.monthOfYear,
  amountCents: r.amountCents,
  day: r.day,
  paidWithCardId: r.paidWithCardId,
  isInvestmentMove: r.isInvestmentMove,
  validFrom: _mk(r.validFrom),
  validTo: _mk(r.validTo),
);

AnnualItem annualFromRow(
  AnnualItemRow r, [
  List<AnnualVersion> versions = const [],
]) => AnnualItem(
  id: r.id,
  kind: r.kind,
  name: r.name,
  monthOfYear: r.monthOfYear,
  day: r.day,
  amountCents: r.amountCents,
  paidWithCardId: r.paidWithCardId,
  isInvestmentMove: r.isInvestmentMove,
  validFrom: _mk(r.validFrom),
  validTo: _mk(r.validTo),
  versions: versions,
);

CardVersion cardVersionFromRow(CardVersionRow r) => CardVersion(
  id: r.id,
  cardId: r.cardId,
  nickname: r.nickname,
  lastDigits: r.lastDigits,
  goalCents: r.goalCents,
  paymentDay: r.paymentDay,
  validFrom: _mk(r.validFrom),
  validTo: _mk(r.validTo),
);

CreditCard cardFromRow(CardRow r, [List<CardVersion> versions = const []]) =>
    CreditCard(
      id: r.id,
      nickname: r.nickname,
      lastDigits: r.lastDigits,
      goalCents: r.goalCents,
      paymentDay: r.paymentDay,
      validFrom: _mk(r.validFrom),
      validTo: _mk(r.validTo),
      sortOrder: r.sortOrder,
      versions: versions,
    );

MonthRecord monthFromRow(MonthRow r) => MonthRecord(
  monthKey: MonthKey.fromInt(r.monthKey),
  generatedAt: r.generatedAt,
  closedAt: r.closedAt,
  investmentDeltaCents: r.investmentDeltaCents,
  closingBalanceCents: r.closingBalanceCents,
);

MonthEntry entryFromRow(MonthEntryRow r) => MonthEntry(
  id: r.id,
  monthKey: MonthKey.fromInt(r.monthKey),
  referenceMonthKey: r.referenceMonthKey == r.monthKey
      ? null
      : MonthKey.fromInt(r.referenceMonthKey),
  kind: r.kind,
  source: r.source,
  sourceId: r.sourceId,
  name: r.name,
  baseCents: r.baseCents,
  plannedCents: r.plannedCents,
  actualCents: r.actualCents,
  goalCents: r.goalCents,
  paidWithCardId: r.paidWithCardId,
  isInvestmentMove: r.isInvestmentMove,
  status: r.status,
  day: r.day,
  note: r.note,
);

InvestmentMove moveFromRow(InvestmentMoveRow r) => InvestmentMove(
  id: r.id,
  monthKey: MonthKey.fromInt(r.monthKey),
  day: r.day,
  amountCents: r.amountCents,
  note: r.note,
);

MonthEntriesCompanion entryToCompanion(MonthEntry e, DateTime now) =>
    MonthEntriesCompanion(
      monthKey: Value(e.monthKey.value),
      referenceMonthKey: Value(e.effectiveReferenceMonth.value),
      kind: Value(e.kind),
      source: Value(e.source),
      sourceId: Value(e.sourceId),
      name: Value(e.name),
      baseCents: Value(e.baseCents),
      plannedCents: Value(e.plannedCents),
      actualCents: Value(e.actualCents),
      goalCents: Value(e.goalCents),
      paidWithCardId: Value(e.paidWithCardId),
      isInvestmentMove: Value(e.isInvestmentMove),
      status: Value(e.status),
      day: Value(e.day),
      note: Value(e.note),
      updatedAt: Value(now),
    );
