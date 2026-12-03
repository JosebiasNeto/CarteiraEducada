import '../../core/money/money.dart';
import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_codec.dart';
import 'backup_schema.dart';
import 'investment_balance.dart';
import 'month_generator.dart';
import 'month_summary.dart';

enum BackupChangeType { added, changed, removed }

/// Uma linha da prévia da importação.
class BackupChange {
  const BackupChange({
    required this.type,
    required this.section,
    required this.title,
    required this.details,
  });

  final BackupChangeType type;

  /// Título da seção (ex.: "Cartões").
  final String section;
  final String title;
  final List<String> details;
}

/// Importação pronta para confirmar: `data` é exatamente o que será gravado.
class BackupImport {
  const BackupImport({
    required this.data,
    required this.changes,
    required this.warnings,
    required this.reopened,
  });

  final BackupData data;
  final List<BackupChange> changes;
  final List<String> warnings;

  /// Meses fechados no arquivo que não batem mais e voltam a ficar abertos.
  final List<MonthKey> reopened;

  int count(BackupChangeType type) =>
      changes.where((c) => c.type == type).length;
}

/// Calcula o resultado de importar `incoming` por cima de `current`, sem
/// gravar nada.
///
/// - Meses que faltam até hoje são gerados do mês base.
/// - Se o mês base mudou, os lançamentos intocados do mês atual em diante
///   acompanham. O que o próprio arquivo alterou no lançamento prevalece.
/// - Referência a cartão que não existe vira pagamento no caixa.
/// - Mês fechado cujo retrato não bate com os lançamentos é reaberto.
BackupImport planImport({
  required BackupData current,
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

  var lastId = [
    ...incoming.entries,
    ...current.entries,
  ].fold(0, (max, e) => (e.id ?? 0) > max ? e.id! : max);
  final onDevice = {for (final e in current.entries) e.id: e};
  final byMonth = <MonthKey, List<MonthEntry>>{for (final m in months.keys) m: []};
  final movedOut = <MonthKey, Set<String>>{};
  for (final e in incoming.entries) {
    byMonth[e.monthKey]!.add(e);
    if (e.isMoved && e.originKey != null) {
      (movedOut[e.effectiveReferenceMonth] ??= {}).add(e.originKey!);
    }
  }

  for (final month in months.keys) {
    final follows = missing.contains(month) || !month.isBefore(today);
    if (months[month]!.isClosed || !follows) continue;
    final before = _generatedByKey(
      month,
      current.recurringItems,
      current.annualItems,
      current.cards,
    );
    final after = _generatedByKey(month, recurring, annual, incoming.cards);

    // O arquivo não mexeu neste lançamento, mas o item do mês base mudou.
    bool followsBase(MonthEntry e) {
      final same = onDevice[e.id];
      if (same == null || !_sameEntry(same, e)) return false;
      final old = before[e.originKey];
      final now = after[e.originKey];
      return old == null || now == null ? old != now : !_sameEntry(old, now);
    }

    final fromFile = {for (final e in byMonth[month]!) e.id: e};
    final plan = reconcileMonth(
      existing: byMonth[month]!,
      generated: after.values.toList(),
      movedOutOriginKeys: movedOut[month] ?? const {},
    );
    final updates = {
      for (final e in plan.toUpdate)
        if (followsBase(fromFile[e.id]!)) e.id: e,
    };
    final deletes = {
      for (final e in plan.toDelete)
        if (followsBase(e)) e.id,
    };
    byMonth[month] = [
      for (final e in byMonth[month]!)
        if (!deletes.contains(e.id))
          updates[e.id] ?? _keepFileValue(e, onDevice[e.id], after[e.originKey]),
      for (final e in plan.toInsert) e.copyWith(id: ++lastId),
    ];
  }

  // Cartão removido: o detalhe só continua valendo se a fatura dele existir.
  final invoiceIds = {
    for (final e in byMonth.values.expand((l) => l))
      if (e.kind == EntryKind.card) e.sourceId,
  };
  for (final month in byMonth.keys) {
    byMonth[month] = [
      for (final e in byMonth[month]!)
        if (e.paidWithCardId == null ||
            cardIds.contains(e.paidWithCardId) ||
            invoiceIds.contains(e.paidWithCardId))
          e
        else
          e.copyWith(paidWithCardId: () => null),
    ];
  }

  final sortedMonths = months.values.toList()
    ..sort((a, b) => a.monthKey.compareTo(b.monthKey));
  final reopened = _inconsistentClosings(
    firstMonth: firstMonth,
    initialCents:
        int.tryParse(incoming.settings[settingInitialInvestment] ?? '') ?? 0,
    months: sortedMonths,
    entries: byMonth,
    moves: incoming.investmentMoves,
  );

  final data = BackupData(
    appVersion: incoming.appVersion,
    exportedAt: incoming.exportedAt,
    settings: {...current.settings, ...incoming.settings},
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
  );
  return BackupImport(
    data: data,
    changes: diffBackups(current, data),
    warnings: notes,
    reopened: reopened,
  );
}

Map<String, MonthEntry> _generatedByKey(
  MonthKey month,
  List<RecurringItem> recurring,
  List<AnnualItem> annual,
  List<CreditCard> cards,
) => {
  for (final e in generateMonth(
    month: month,
    recurring: recurring,
    annual: annual,
    cards: cards,
  ))
    e.originKey!: e,
};

/// Se o arquivo mudou o previsto junto com o valor base, o lançamento
/// pareceria intocado e o mês base o desfaria depois. Mantém a diferença.
MonthEntry _keepFileValue(
  MonthEntry e,
  MonthEntry? onDevice,
  MonthEntry? generated,
) {
  final editedByFile =
      onDevice != null && onDevice.plannedCents != e.plannedCents;
  if (!editedByFile || !e.isUntouched || generated == null) return e;
  return e.copyWith(baseCents: generated.baseCents);
}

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

// ---------------------------------------------------------------- comparação

/// O que muda de `before` para `after`, na ordem das seções do arquivo.
List<BackupChange> diffBackups(BackupData before, BackupData after) {
  final oldRows = backupRows(before);
  final newRows = backupRows(after);
  final cardNames = {
    for (final c in [...before.cards, ...after.cards]) c.id: c.label,
  };
  final changes = <BackupChange>[];
  for (final section in backupSections) {
    Object? idOf(BackupRow r) => section.single ? 0 : r[section.idKey];
    final old = {for (final r in oldRows[section.key]!) idOf(r): r};
    final now = {for (final r in newRows[section.key]!) idOf(r): r};

    void add(BackupChangeType type, BackupRow row, List<String> details) =>
        changes.add(
          BackupChange(
            type: type,
            section: section.title,
            title: _titleOf(section, row),
            details: details,
          ),
        );

    for (final MapEntry(key: id, value: row) in now.entries) {
      final previous = old[id];
      if (previous == null) {
        add(BackupChangeType.added, row, _describe(section, row, cardNames));
        continue;
      }
      final details = [
        for (final f in section.fields)
          if (!_sameValue(previous[f.key], row[f.key]))
            f.type == BackupFieldType.versions
                ? '${f.label}: alterado'
                : '${f.label}: ${_format(f, previous[f.key], cardNames)} → '
                      '${_format(f, row[f.key], cardNames)}',
      ];
      if (details.isNotEmpty) add(BackupChangeType.changed, row, details);
    }
    for (final MapEntry(key: id, value: row) in old.entries) {
      if (!now.containsKey(id)) {
        add(BackupChangeType.removed, row, _describe(section, row, cardNames));
      }
    }
  }
  return changes;
}

String _titleOf(BackupSection section, BackupRow row) {
  final name = row['apelido'] ?? row['nome'];
  final month = row['mes'] == null ? null : _monthLabel(row['mes']!);
  if (name != null && month != null) return '$name · $month';
  return '${name ?? month ?? section.title}';
}

List<String> _describe(
  BackupSection section,
  BackupRow row,
  Map<int, String> cardNames,
) => [
  for (final f in section.fields)
    if (!const {
          BackupFieldType.id,
          BackupFieldType.order,
          BackupFieldType.versions,
        }.contains(f.type) &&
        !const {'apelido', 'nome', 'mes', 'valorBaseCentavos'}.contains(f.key) &&
        row[f.key] != null &&
        row[f.key] != false)
      '${f.label}: ${_format(f, row[f.key], cardNames)}',
];

String _format(BackupField f, Object? value, Map<int, String> cardNames) {
  if (value == null) return 'vazio';
  return switch (f.type) {
    BackupFieldType.cents ||
    BackupFieldType.signedCents => formatCents(value as int),
    BackupFieldType.month => _monthLabel(value),
    BackupFieldType.monthOfYear => MonthKey.monthNames[(value as int) - 1],
    BackupFieldType.flag => value == true ? 'sim' : 'não',
    BackupFieldType.choice => f.choices[value]!,
    BackupFieldType.cardRef => cardNames[value] ?? 'cartão removido',
    BackupFieldType.dateTime => formatBackupDate(DateTime.parse('$value')),
    _ => '$value',
  };
}

String _monthLabel(Object text) =>
    MonthKey.fromInt(int.parse('$text'.replaceFirst('-', ''))).label;

/// `05/12/2026`
String formatBackupDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Compara ignorando o id (um lançamento gerado ainda não tem).
bool _sameEntry(MonthEntry a, MonthEntry b) => _sameValue(
  {...backupEntryRow(a), 'id': null},
  {...backupEntryRow(b), 'id': null},
);

bool _sameValue(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length && a.keys.every((k) => _sameValue(a[k], b[k]));
  }
  if (a is List && b is List) {
    return a.length == b.length &&
        Iterable<int>.generate(a.length).every((i) => _sameValue(a[i], b[i]));
  }
  return a == b;
}
