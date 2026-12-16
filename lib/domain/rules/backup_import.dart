import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_codec.dart';
import 'backup_diff.dart';
import 'card_expenses.dart';
import 'month_generator.dart';

/// Relatório pronto para criar: `data` é exatamente o que será gravado.
class ReportImport {
  const ReportImport({
    required this.name,
    required this.data,
    required this.warnings,
    this.diff,
  });

  final String name;
  final BackupData data;
  final List<String> warnings;
  final BackupDiff? diff;

  ReportImport copyWith({String? name, BackupDiff? diff}) => ReportImport(
    name: name ?? this.name,
    data: data,
    warnings: warnings,
    diff: diff ?? this.diff,
  );
}

/// Monta um relatório novo só com o conteúdo do arquivo, sem gravar nada.
///
/// - Meses que faltam até hoje são gerados do mês base.
/// - Itens do mês base sem lançamento do mês atual em diante ganham o deles.
/// - No formato v3, do mês atual em diante, o que está previsto e sem alteração
///   segue o mês base. Nos anteriores, o arquivo prevalece sempre.
/// - Lançamento de um item fixo ou anual que não veio vira avulso.
/// - Referência a cartão que não existe vira pagamento no caixa.
/// - Cartão que veio como despesa fixa vai para os cartões.
ReportImport planReport({
  required String name,
  required BackupData incoming,
  required MonthKey today,
  List<String> warnings = const [],
}) {
  final notes = [...warnings];
  final (:cards, recurring: fixedItems, :entries, :moved) = separateCards(
    cards: incoming.cards,
    recurring: incoming.recurringItems,
    entries: incoming.entries,
  );
  for (final name in moved) {
    notes.add(
      '"$name" veio como despesa fixa, mas é um cartão: foi para os cartões. '
      'Confira se ele não ficou repetido.',
    );
  }
  final cardIds = {for (final c in cards) c.id};
  final recurring = [
    for (final r in fixedItems) _fixRecurringCard(r, cardIds),
  ];
  final annual = [
    for (final a in incoming.annualItems) _fixAnnualCard(a, cardIds),
  ];
  for (final name in [
    for (final (i, r) in recurring.indexed)
      if (r.paidWithCardId != fixedItems[i].paidWithCardId) r.name,
    for (final (i, a) in annual.indexed)
      if (a.paidWithCardId != incoming.annualItems[i].paidWithCardId) a.name,
  ]) {
    notes.add('"$name" apontava para um cartão que não existe: vai no caixa.');
  }

  final firstMonth =
      _monthSetting(incoming.settings[settingFirstMonth]) ?? today;
  final known = incoming.months.toSet();
  final months = {...known, ...firstMonth.rangeTo(today)}.toList()..sort();

  final recurringIds = {for (final r in recurring) r.id};
  final annualIds = {for (final a in annual) a.id};
  final invoiceIds = {
    for (final e in entries)
      if (e.kind == EntryKind.card) e.sourceId,
  };
  final byMonth = <MonthKey, List<MonthEntry>>{
    for (final m in months) m: [],
  };
  final movedOut = <MonthKey, Set<String>>{};
  for (final e in entries) {
    final hasSource = switch (e.source) {
      EntrySource.recurring => recurringIds.contains(e.sourceId),
      EntrySource.annual => annualIds.contains(e.sourceId),
      _ => true,
    };
    // Cartão removido: o detalhe só continua valendo se houver fatura dele.
    final hasCard =
        cardIds.contains(e.paidWithCardId) ||
        invoiceIds.contains(e.paidWithCardId);
    // O item saiu do mês base do arquivo, e o previsto dele sai junto.
    final isGone =
        incoming.entriesFollowBase &&
        !hasSource &&
        e.isUntouched &&
        !e.monthKey.isBefore(today);
    if (isGone) continue;
    byMonth[e.monthKey]!.add(_adapt(e, isLoose: !hasSource, keepCard: hasCard));
    if (e.isMoved && e.originKey != null) {
      (movedOut[e.effectiveReferenceMonth] ??= {}).add(e.originKey!);
    }
  }

  for (final month in months) {
    if (known.contains(month) && month.isBefore(today)) continue;
    final existing = byMonth[month]!;
    final plan = reconcileMonth(
      existing: existing,
      generated: generateMonth(
        month: month,
        recurring: recurring,
        annual: annual,
        cards: cards,
      ),
      movedOutOriginKeys: movedOut[month] ?? const {},
    );
    if (incoming.entriesFollowBase) {
      final updated = {for (final e in plan.toUpdate) e.originKey: e};
      final deleted = {for (final e in plan.toDelete) e.originKey};
      byMonth[month] = [
        for (final e in existing)
          if (e.isMoved || e.originKey == null)
            e
          else if (!deleted.contains(e.originKey))
            updated[e.originKey] ?? e,
      ];
    }
    byMonth[month]!.addAll(plan.toInsert);
  }

  final initialCents =
      int.tryParse(incoming.settings[settingInitialInvestment] ?? '') ?? 0;
  return ReportImport(
    name: name,
    warnings: notes,
    data: BackupData(
      reportName: name,
      appVersion: incoming.appVersion,
      exportedAt: incoming.exportedAt,
      settings: {
        settingFirstMonth: '${firstMonth.value}',
        settingInitialInvestment: '$initialCents',
        for (final key in const [
          settingMonthlyGoal,
          settingAnnualRate,
          settingSelicUpdatedAt,
        ])
          key: ?incoming.settings[key],
      },
      recurringItems: recurring,
      annualItems: annual,
      cards: cards,
      months: months,
      entries: [for (final m in months) ...byMonth[m]!],
      investmentMoves: incoming.investmentMoves,
    ),
  );
}

MonthEntry _adapt(
  MonthEntry e, {
  required bool isLoose,
  required bool keepCard,
}) => MonthEntry(
  id: e.id,
  monthKey: e.monthKey,
  referenceMonthKey: e.referenceMonthKey,
  kind: e.kind,
  source: isLoose ? EntrySource.oneOff : e.source,
  sourceId: isLoose ? null : e.sourceId,
  name: e.name,
  baseCents: e.baseCents,
  plannedCents: e.plannedCents,
  actualCents: e.actualCents,
  goalCents: e.goalCents,
  paidWithCardId: keepCard ? e.paidWithCardId : null,
  isInvestmentMove: e.isInvestmentMove,
  status: e.status,
  note: e.note,
);

RecurringItem _fixRecurringCard(RecurringItem r, Set<int> cardIds) {
  if (r.paidWithCardId == null || cardIds.contains(r.paidWithCardId)) return r;
  return RecurringItem(
    id: r.id,
    kind: r.kind,
    name: r.name,
    amountCents: r.amountCents,
    isInvestmentMove: r.isInvestmentMove,
    validFrom: r.validFrom,
    validTo: r.validTo,
    sortOrder: r.sortOrder,
    versions: [
      for (final v in r.versions)
        cardIds.contains(v.paidWithCardId)
            ? v
            : v.copyWith(paidWithCardId: () => null),
    ],
  );
}

AnnualItem _fixAnnualCard(AnnualItem a, Set<int> cardIds) {
  if (a.paidWithCardId == null || cardIds.contains(a.paidWithCardId)) return a;
  return AnnualItem(
    id: a.id,
    kind: a.kind,
    name: a.name,
    monthOfYear: a.monthOfYear,
    amountCents: a.amountCents,
    isInvestmentMove: a.isInvestmentMove,
    validFrom: a.validFrom,
    validTo: a.validTo,
    versions: [
      for (final v in a.versions)
        cardIds.contains(v.paidWithCardId)
            ? v
            : v.copyWith(paidWithCardId: () => null),
    ],
  );
}

MonthKey? _monthSetting(String? text) {
  final value = int.tryParse(text ?? '');
  return value == null ? null : MonthKey.fromInt(value);
}

/// `05/12/2026`
String formatBackupDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';
