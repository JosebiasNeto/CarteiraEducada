import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_codec.dart';
import 'investment_balance.dart';
import 'month_generator.dart';
import 'month_summary.dart';

/// Relatório pronto para criar: `data` é exatamente o que será gravado.
class ReportImport {
  const ReportImport({
    required this.name,
    required this.data,
    required this.warnings,
    required this.reopened,
  });

  final String name;
  final BackupData data;
  final List<String> warnings;

  /// Meses fechados no arquivo que não batem mais e voltam a ficar abertos.
  final List<MonthKey> reopened;
}

/// Monta um relatório novo só com o conteúdo do arquivo, sem gravar nada.
///
/// - Meses que faltam até hoje são gerados do mês base.
/// - Itens do mês base sem lançamento do mês atual em diante ganham o deles.
///   Os lançamentos que vieram no arquivo nunca são alterados pelo mês base.
/// - Lançamento de um item fixo ou anual que não veio vira avulso.
/// - Referência a cartão que não existe vira pagamento no caixa.
/// - Mês fechado cujo retrato não bate com os lançamentos é reaberto.
ReportImport planReport({
  required String name,
  required BackupData incoming,
  required MonthKey today,
  List<String> warnings = const [],
}) {
  final notes = [...warnings];
  final cardIds = {for (final c in incoming.cards) c.id};
  final recurring = [
    for (final r in incoming.recurringItems) _fixRecurringCard(r, cardIds),
  ];
  final annual = [
    for (final a in incoming.annualItems) _fixAnnualCard(a, cardIds),
  ];
  for (final name in [
    for (final (i, r) in recurring.indexed)
      if (r.paidWithCardId != incoming.recurringItems[i].paidWithCardId) r.name,
    for (final (i, a) in annual.indexed)
      if (a.paidWithCardId != incoming.annualItems[i].paidWithCardId) a.name,
  ]) {
    notes.add('"$name" apontava para um cartão que não existe: vai no caixa.');
  }

  final firstMonth =
      _monthSetting(incoming.settings[settingFirstMonth]) ?? today;
  final months = {for (final m in incoming.months) m.monthKey: m};
  final missing = {
    ...firstMonth.rangeTo(today),
    ...incoming.entries.map((e) => e.monthKey),
  }.difference(months.keys.toSet());
  for (final m in missing) {
    months[m] = MonthRecord(monthKey: m);
  }

  final recurringIds = {for (final r in recurring) r.id};
  final annualIds = {for (final a in annual) a.id};
  final invoiceIds = {
    for (final e in incoming.entries)
      if (e.kind == EntryKind.card) e.sourceId,
  };
  final byMonth = <MonthKey, List<MonthEntry>>{
    for (final m in months.keys) m: [],
  };
  final movedOut = <MonthKey, Set<String>>{};
  for (final e in incoming.entries) {
    final hasSource = switch (e.source) {
      EntrySource.recurring => recurringIds.contains(e.sourceId),
      EntrySource.annual => annualIds.contains(e.sourceId),
      _ => true,
    };
    // Cartão removido: o detalhe só continua valendo se houver fatura dele.
    final hasCard =
        cardIds.contains(e.paidWithCardId) ||
        invoiceIds.contains(e.paidWithCardId);
    byMonth[e.monthKey]!.add(_adapt(e, isLoose: !hasSource, keepCard: hasCard));
    if (e.isMoved && e.originKey != null) {
      (movedOut[e.effectiveReferenceMonth] ??= {}).add(e.originKey!);
    }
  }

  for (final month in months.keys) {
    final follows = missing.contains(month) || !month.isBefore(today);
    if (months[month]!.isClosed || !follows) continue;
    final plan = reconcileMonth(
      existing: byMonth[month]!,
      generated: generateMonth(
        month: month,
        recurring: recurring,
        annual: annual,
        cards: incoming.cards,
      ),
      movedOutOriginKeys: movedOut[month] ?? const {},
    );
    byMonth[month]!.addAll(plan.toInsert);
  }

  final sortedMonths = months.values.toList()
    ..sort((a, b) => a.monthKey.compareTo(b.monthKey));
  final initialCents =
      int.tryParse(incoming.settings[settingInitialInvestment] ?? '') ?? 0;
  final reopened = _inconsistentClosings(
    firstMonth: firstMonth,
    initialCents: initialCents,
    months: sortedMonths,
    entries: byMonth,
    moves: incoming.investmentMoves,
  );

  return ReportImport(
    name: name,
    warnings: notes,
    reopened: reopened,
    data: BackupData(
      reportName: name,
      appVersion: incoming.appVersion,
      exportedAt: incoming.exportedAt,
      settings: {
        settingFirstMonth: '${firstMonth.value}',
        settingInitialInvestment: '$initialCents',
      },
      recurringItems: recurring,
      annualItems: annual,
      cards: incoming.cards,
      months: [
        for (final m in sortedMonths)
          reopened.contains(m.monthKey)
              ? MonthRecord(monthKey: m.monthKey, generatedAt: m.generatedAt)
              : m,
      ],
      entries: [for (final m in sortedMonths) ...byMonth[m.monthKey]!],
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
  day: e.day,
  note: e.note,
);

RecurringItem _fixRecurringCard(RecurringItem r, Set<int> cardIds) {
  if (r.paidWithCardId == null || cardIds.contains(r.paidWithCardId)) return r;
  return RecurringItem(
    id: r.id,
    kind: r.kind,
    name: r.name,
    amountCents: r.amountCents,
    day: r.day,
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
    day: a.day,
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

/// Meses fechados que não batem com os dados, e os fechados depois deles.
List<MonthKey> _inconsistentClosings({
  required MonthKey firstMonth,
  required int initialCents,
  required List<MonthRecord> months,
  required Map<MonthKey, List<MonthEntry>> entries,
  required List<InvestmentMove> moves,
}) {
  final ledger = InvestmentLedger(
    settings: AppSettings(
      firstMonth: firstMonth,
      initialInvestmentCents: initialCents,
    ),
    months: months,
    moves: moves,
  );
  final reopened = <MonthKey>[];
  var chainOk = true;
  for (final m in months.where((m) => !m.monthKey.isBefore(firstMonth))) {
    if (!m.isClosed) {
      chainOk = false;
      continue;
    }
    final delta = MonthSummary.of(entries[m.monthKey]!).investmentDeltaCents;
    chainOk =
        chainOk &&
        m.investmentDeltaCents == delta &&
        m.closingBalanceCents == ledger.expectedEndOf(m.monthKey, delta);
    if (!chainOk) reopened.add(m.monthKey);
  }
  return reopened;
}

MonthKey? _monthSetting(String? text) {
  final value = int.tryParse(text ?? '');
  return value == null ? null : MonthKey.fromInt(value);
}

/// `05/12/2026`
String formatBackupDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';
