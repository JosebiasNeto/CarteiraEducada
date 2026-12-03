import 'dart:convert';

import '../../core/month/month_key.dart';
import '../models/models.dart';

const backupAppId = 'carteira_educada';
const backupSchemaVersion = 2;
const backupAppVersion = '0.4.0';

/// Retrato completo do banco em JSON (D8).
class BackupData {
  const BackupData({
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAt,
    required this.settings,
    required this.recurringItems,
    required this.annualItems,
    required this.cards,
    required this.months,
    required this.entries,
    required this.investmentMoves,
  });

  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAt;
  final Map<String, String> settings;
  final List<RecurringItem> recurringItems;
  final List<AnnualItem> annualItems;
  final List<CreditCard> cards;
  final List<MonthRecord> months;
  final List<MonthEntry> entries;
  final List<InvestmentMove> investmentMoves;

  BackupSummary get summary => BackupSummary(
    exportedAt: exportedAt,
    appVersion: appVersion,
    recurringCount: recurringItems.length,
    annualCount: annualItems.length,
    cardsCount: cards.length,
    monthsCount: months.length,
    entriesCount: entries.length,
    movesCount: investmentMoves.length,
  );
}

/// Resumo exibido ao usuário antes de confirmar a restauração.
class BackupSummary {
  const BackupSummary({
    required this.exportedAt,
    required this.appVersion,
    required this.recurringCount,
    required this.annualCount,
    required this.cardsCount,
    required this.monthsCount,
    required this.entriesCount,
    required this.movesCount,
  });

  final DateTime exportedAt;
  final String appVersion;
  final int recurringCount;
  final int annualCount;
  final int cardsCount;
  final int monthsCount;
  final int entriesCount;
  final int movesCount;

  String get description {
    final parts = [
      '$cardsCount ${cardsCount == 1 ? 'cartão' : 'cartões'}',
      '$recurringCount ${recurringCount == 1 ? 'item fixo' : 'itens fixos'}',
      if (annualCount > 0)
        '$annualCount ${annualCount == 1 ? 'item anual' : 'itens anuais'}',
      '$monthsCount ${monthsCount == 1 ? 'mês' : 'meses'}',
      '$entriesCount ${entriesCount == 1 ? 'lançamento' : 'lançamentos'}',
      if (movesCount > 0)
        '$movesCount ${movesCount == 1 ? 'rendimento' : 'rendimentos'}',
    ];
    return parts.join(', ');
  }
}

sealed class BackupParseResult {
  const BackupParseResult();
}

class BackupParseSuccess extends BackupParseResult {
  const BackupParseSuccess(this.data);

  final BackupData data;
  BackupSummary get summary => data.summary;
}

class BackupParseFailure extends BackupParseResult {
  const BackupParseFailure(this.message);

  final String message;
}

/// Nome padrão do arquivo de backup: `carteira-educada-AAAA-MM-DD.json`.
String backupFileName(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return 'carteira-educada-$y-$m-$d.json';
}

/// Lembrete discreto de backup após `days` dias sem exportar.
bool isBackupReminderDue({
  required DateTime? lastBackupAt,
  required DateTime? installedAt,
  required DateTime now,
  int days = 30,
}) {
  final reference = lastBackupAt ?? installedAt;
  if (reference == null) return false;
  return now.difference(reference).inDays >= days;
}

/// Serializa o retrato completo em JSON legível.
String encodeBackupJson(BackupData data) {
  final payload = <String, Object?>{
    'app': backupAppId,
    'schemaVersion': data.schemaVersion,
    'appVersion': data.appVersion,
    'exportedAt': data.exportedAt.toIso8601String(),
    'settings': data.settings,
    'recurringItems': [
      for (final r in data.recurringItems)
        {
          'id': r.id,
          'kind': r.kind.name,
          'name': r.name,
          'amountCents': r.amountCents,
          'day': r.day,
          'paidWithCardId': r.paidWithCardId,
          'isInvestmentMove': r.isInvestmentMove,
          'validFrom': r.validFrom?.value,
          'validTo': r.validTo?.value,
          'sortOrder': r.sortOrder,
          'versions': [
            for (final v in r.versions)
              {
                'id': v.id,
                'itemId': v.itemId,
                'name': v.name,
                'amountCents': v.amountCents,
                'day': v.day,
                'paidWithCardId': v.paidWithCardId,
                'isInvestmentMove': v.isInvestmentMove,
                'validFrom': v.validFrom?.value,
                'validTo': v.validTo?.value,
              },
          ],
        },
    ],
    'annualItems': [
      for (final a in data.annualItems)
        {
          'id': a.id,
          'kind': a.kind.name,
          'name': a.name,
          'monthOfYear': a.monthOfYear,
          'day': a.day,
          'amountCents': a.amountCents,
          'paidWithCardId': a.paidWithCardId,
          'isInvestmentMove': a.isInvestmentMove,
          'validFrom': a.validFrom?.value,
          'validTo': a.validTo?.value,
          'versions': [
            for (final v in a.versions)
              {
                'id': v.id,
                'itemId': v.itemId,
                'kind': v.kind.name,
                'name': v.name,
                'monthOfYear': v.monthOfYear,
                'day': v.day,
                'amountCents': v.amountCents,
                'paidWithCardId': v.paidWithCardId,
                'isInvestmentMove': v.isInvestmentMove,
                'validFrom': v.validFrom?.value,
                'validTo': v.validTo?.value,
              },
          ],
        },
    ],
    'cards': [
      for (final c in data.cards)
        {
          'id': c.id,
          'nickname': c.nickname,
          'lastDigits': c.lastDigits,
          'goalCents': c.goalCents,
          'paymentDay': c.paymentDay,
          'validFrom': c.validFrom?.value,
          'validTo': c.validTo?.value,
          'sortOrder': c.sortOrder,
          'versions': [
            for (final v in c.versions)
              {
                'id': v.id,
                'cardId': v.cardId,
                'nickname': v.nickname,
                'lastDigits': v.lastDigits,
                'goalCents': v.goalCents,
                'paymentDay': v.paymentDay,
                'validFrom': v.validFrom?.value,
                'validTo': v.validTo?.value,
              },
          ],
        },
    ],
    'months': [
      for (final m in data.months)
        {
          'monthKey': m.monthKey.value,
          'generatedAt': m.generatedAt?.toIso8601String(),
          'closedAt': m.closedAt?.toIso8601String(),
          'investmentDeltaCents': m.investmentDeltaCents,
          'closingBalanceCents': m.closingBalanceCents,
        },
    ],
    'entries': [
      for (final e in data.entries)
        {
          'id': e.id,
          'monthKey': e.monthKey.value,
          'referenceMonthKey': e.effectiveReferenceMonth.value,
          'kind': e.kind.name,
          'source': e.source.name,
          'sourceId': e.sourceId,
          'name': e.name,
          'baseCents': e.baseCents,
          'plannedCents': e.plannedCents,
          'actualCents': e.actualCents,
          'goalCents': e.goalCents,
          'paidWithCardId': e.paidWithCardId,
          'isInvestmentMove': e.isInvestmentMove,
          'status': e.status.name,
          'day': e.day,
          'note': e.note,
        },
    ],
    'investmentMoves': [
      for (final mv in data.investmentMoves)
        {
          'id': mv.id,
          'monthKey': mv.monthKey.value,
          'day': mv.day,
          'amountCents': mv.amountCents,
          'note': mv.note,
        },
    ],
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

/// Lê e valida um JSON de backup. Nunca lança exceção: devolve erro claro.
BackupParseResult parseAndValidateBackup(String rawJson) {
  final Object? decoded;
  try {
    decoded = jsonDecode(rawJson);
  } on FormatException {
    return const BackupParseFailure(
      'Arquivo inválido: não é um JSON bem formado.',
    );
  }
  if (decoded is! Map<String, Object?>) {
    return const BackupParseFailure(
      'Arquivo inválido: formato de backup não reconhecido.',
    );
  }
  try {
    final app = decoded['app'];
    if (app != backupAppId) {
      return const BackupParseFailure(
        'Este arquivo não parece ser um backup da Carteira Educada.',
      );
    }
    final schemaVersion = _reqInt(decoded, 'schemaVersion');
    if (schemaVersion < 1) {
      return const BackupParseFailure('Versão de backup inválida.');
    }
    if (schemaVersion > backupSchemaVersion) {
      return BackupParseFailure(
        'Este backup foi criado numa versão mais nova do app '
        '(esquema v$schemaVersion). Atualize o app antes de restaurar.',
      );
    }
    final appVersion = _reqString(decoded, 'appVersion');
    final exportedAt = _reqDateTime(decoded, 'exportedAt');

    final rawSettings = decoded['settings'];
    if (rawSettings is! Map<String, Object?>) {
      throw const _ValidationError('Configurações ausentes ou inválidas.');
    }
    final settings = <String, String>{};
    for (final entry in rawSettings.entries) {
      final v = entry.value;
      if (v is! String) {
        throw const _ValidationError('Configuração com valor inválido.');
      }
      settings[entry.key] = v;
    }

    final recurringItems = [
      for (final raw in _reqList(decoded, 'recurringItems'))
        _parseRecurring(_asMap(raw, 'recurringItems')),
    ];
    final annualItems = [
      for (final raw in _reqList(decoded, 'annualItems'))
        _parseAnnual(_asMap(raw, 'annualItems')),
    ];
    final cards = [
      for (final raw in _reqList(decoded, 'cards'))
        _parseCard(_asMap(raw, 'cards')),
    ];
    final months = [
      for (final raw in _reqList(decoded, 'months'))
        _parseMonth(_asMap(raw, 'months')),
    ];
    final monthKeys = {for (final m in months) m.monthKey};
    final entries = [
      for (final raw in _reqList(decoded, 'entries'))
        _parseEntry(_asMap(raw, 'entries'), monthKeys),
    ];
    final investmentMoves = [
      for (final raw in _reqList(decoded, 'investmentMoves'))
        _parseMove(_asMap(raw, 'investmentMoves')),
    ];

    return BackupParseSuccess(
      BackupData(
        schemaVersion: schemaVersion,
        appVersion: appVersion,
        exportedAt: exportedAt,
        settings: settings,
        recurringItems: recurringItems,
        annualItems: annualItems,
        cards: cards,
        months: months,
        entries: entries,
        investmentMoves: investmentMoves,
      ),
    );
  } on _ValidationError catch (e) {
    return BackupParseFailure(e.message);
  }
}

class _ValidationError implements Exception {
  const _ValidationError(this.message);
  final String message;
}

Map<String, Object?> _asMap(Object? raw, String field) {
  if (raw is Map<String, Object?>) return raw;
  throw _ValidationError('Registro inválido em "$field".');
}

List<Object?> _reqList(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v is List<Object?>) return v;
  throw _ValidationError('Lista "$key" ausente ou inválida.');
}

int _reqInt(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v is int) return v;
  throw _ValidationError('Campo numérico "$key" ausente ou inválido.');
}

int? _optInt(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v == null) return null;
  if (v is int) return v;
  throw _ValidationError('Campo numérico "$key" inválido.');
}

bool _optBool(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v == null) return false;
  if (v is bool) return v;
  throw _ValidationError('Campo lógico "$key" inválido.');
}

String _reqString(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v is String) return v;
  throw _ValidationError('Campo texto "$key" ausente ou inválido.');
}

String? _optString(Map<String, Object?> map, String key) {
  final v = map[key];
  if (v == null) return null;
  if (v is String) return v;
  throw _ValidationError('Campo texto "$key" inválido.');
}

DateTime _reqDateTime(Map<String, Object?> map, String key) {
  final text = _reqString(map, key);
  final parsed = DateTime.tryParse(text);
  if (parsed == null) {
    throw _ValidationError('Data inválida em "$key".');
  }
  return parsed;
}

DateTime? _optDateTime(Map<String, Object?> map, String key) {
  final text = _optString(map, key);
  if (text == null) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) {
    throw _ValidationError('Data inválida em "$key".');
  }
  return parsed;
}

MonthKey _reqMonthKey(Map<String, Object?> map, String key) {
  final raw = _reqInt(map, key);
  return _toMonthKey(raw, key);
}

MonthKey? _optMonthKey(Map<String, Object?> map, String key) {
  final raw = _optInt(map, key);
  if (raw == null) return null;
  return _toMonthKey(raw, key);
}

MonthKey _toMonthKey(int raw, String key) {
  final year = raw ~/ 100;
  final month = raw % 100;
  if (year < 1900 || year > 2200 || month < 1 || month > 12) {
    throw _ValidationError('Mês inválido ($raw) em "$key".');
  }
  return MonthKey(year, month);
}

T _reqEnum<T extends Enum>(Map<String, Object?> map, String key, List<T> values) {
  final name = _reqString(map, key);
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw _ValidationError('Valor inválido "$name" em "$key".');
}

RecurringItem _parseRecurring(Map<String, Object?> m) {
  final id = _reqInt(m, 'id');
  final rawVersions = m['versions'];
  final versions = <RecurringVersion>[];
  if (rawVersions != null) {
    if (rawVersions is! List<Object?>) {
      throw const _ValidationError('Versões de item fixo inválidas.');
    }
    for (final raw in rawVersions) {
      final vm = _asMap(raw, 'recurringItems.versions');
      versions.add(
        RecurringVersion(
          id: _optInt(vm, 'id'),
          itemId: _optInt(vm, 'itemId') ?? id,
          name: _reqString(vm, 'name'),
          amountCents: _reqInt(vm, 'amountCents'),
          day: _optInt(vm, 'day'),
          paidWithCardId: _optInt(vm, 'paidWithCardId'),
          isInvestmentMove: _optBool(vm, 'isInvestmentMove'),
          validFrom: _optMonthKey(vm, 'validFrom'),
          validTo: _optMonthKey(vm, 'validTo'),
        ),
      );
    }
  }
  return RecurringItem(
    id: id,
    kind: _reqEnum(m, 'kind', FlowKind.values),
    name: _reqString(m, 'name'),
    amountCents: _reqInt(m, 'amountCents'),
    day: _optInt(m, 'day'),
    paidWithCardId: _optInt(m, 'paidWithCardId'),
    isInvestmentMove: _optBool(m, 'isInvestmentMove'),
    validFrom: _optMonthKey(m, 'validFrom'),
    validTo: _optMonthKey(m, 'validTo'),
    sortOrder: _optInt(m, 'sortOrder') ?? 0,
    versions: versions,
  );
}

AnnualItem _parseAnnual(Map<String, Object?> m) {
  final id = _reqInt(m, 'id');
  final monthOfYear = _reqInt(m, 'monthOfYear');
  if (monthOfYear < 1 || monthOfYear > 12) {
    throw const _ValidationError('Mês do item anual deve ficar entre 1 e 12.');
  }
  final rawVersions = m['versions'];
  final versions = <AnnualVersion>[];
  if (rawVersions != null) {
    if (rawVersions is! List<Object?>) {
      throw const _ValidationError('Versões de item anual inválidas.');
    }
    for (final raw in rawVersions) {
      final vm = _asMap(raw, 'annualItems.versions');
      final vMonth = _reqInt(vm, 'monthOfYear');
      if (vMonth < 1 || vMonth > 12) {
        throw const _ValidationError('Mês da versão anual inválido.');
      }
      versions.add(
        AnnualVersion(
          id: _optInt(vm, 'id'),
          itemId: _optInt(vm, 'itemId') ?? id,
          kind: _reqEnum(vm, 'kind', FlowKind.values),
          name: _reqString(vm, 'name'),
          monthOfYear: vMonth,
          amountCents: _reqInt(vm, 'amountCents'),
          day: _optInt(vm, 'day'),
          paidWithCardId: _optInt(vm, 'paidWithCardId'),
          isInvestmentMove: _optBool(vm, 'isInvestmentMove'),
          validFrom: _optMonthKey(vm, 'validFrom'),
          validTo: _optMonthKey(vm, 'validTo'),
        ),
      );
    }
  }
  return AnnualItem(
    id: id,
    kind: _reqEnum(m, 'kind', FlowKind.values),
    name: _reqString(m, 'name'),
    monthOfYear: monthOfYear,
    amountCents: _reqInt(m, 'amountCents'),
    day: _optInt(m, 'day'),
    paidWithCardId: _optInt(m, 'paidWithCardId'),
    isInvestmentMove: _optBool(m, 'isInvestmentMove'),
    validFrom: _optMonthKey(m, 'validFrom'),
    validTo: _optMonthKey(m, 'validTo'),
    versions: versions,
  );
}

CreditCard _parseCard(Map<String, Object?> m) {
  final id = _reqInt(m, 'id');
  final paymentDay = _reqInt(m, 'paymentDay');
  if (paymentDay < 1 || paymentDay > 31) {
    throw const _ValidationError('Dia de pagamento do cartão inválido.');
  }
  final rawVersions = m['versions'];
  final versions = <CardVersion>[];
  if (rawVersions != null) {
    if (rawVersions is! List<Object?>) {
      throw const _ValidationError('Versões de cartão inválidas.');
    }
    for (final raw in rawVersions) {
      final vm = _asMap(raw, 'cards.versions');
      final vDay = _reqInt(vm, 'paymentDay');
      if (vDay < 1 || vDay > 31) {
        throw const _ValidationError('Dia de pagamento da versão do cartão inválido.');
      }
      versions.add(
        CardVersion(
          id: _optInt(vm, 'id'),
          cardId: _optInt(vm, 'cardId') ?? id,
          nickname: _reqString(vm, 'nickname'),
          lastDigits: _optString(vm, 'lastDigits'),
          goalCents: _reqInt(vm, 'goalCents'),
          paymentDay: vDay,
          validFrom: _optMonthKey(vm, 'validFrom'),
          validTo: _optMonthKey(vm, 'validTo'),
        ),
      );
    }
  }
  return CreditCard(
    id: id,
    nickname: _reqString(m, 'nickname'),
    lastDigits: _optString(m, 'lastDigits'),
    goalCents: _reqInt(m, 'goalCents'),
    paymentDay: paymentDay,
    validFrom: _optMonthKey(m, 'validFrom'),
    validTo: _optMonthKey(m, 'validTo'),
    sortOrder: _optInt(m, 'sortOrder') ?? 0,
    versions: versions,
  );
}

MonthRecord _parseMonth(Map<String, Object?> m) => MonthRecord(
  monthKey: _reqMonthKey(m, 'monthKey'),
  generatedAt: _optDateTime(m, 'generatedAt'),
  closedAt: _optDateTime(m, 'closedAt'),
  investmentDeltaCents: _optInt(m, 'investmentDeltaCents'),
  closingBalanceCents: _optInt(m, 'closingBalanceCents'),
);

MonthEntry _parseEntry(Map<String, Object?> m, Set<MonthKey> validMonths) {
  final monthKey = _reqMonthKey(m, 'monthKey');
  if (!validMonths.contains(monthKey)) {
    throw _ValidationError(
      'Lançamento aponta para o mês ${monthKey.label}, que não está no backup.',
    );
  }
  final ref = _optMonthKey(m, 'referenceMonthKey');
  return MonthEntry(
    id: _optInt(m, 'id'),
    monthKey: monthKey,
    referenceMonthKey: ref == null || ref == monthKey ? null : ref,
    kind: _reqEnum(m, 'kind', EntryKind.values),
    source: _reqEnum(m, 'source', EntrySource.values),
    sourceId: _optInt(m, 'sourceId'),
    name: _reqString(m, 'name'),
    baseCents: _reqInt(m, 'baseCents'),
    plannedCents: _reqInt(m, 'plannedCents'),
    actualCents: _optInt(m, 'actualCents'),
    goalCents: _optInt(m, 'goalCents'),
    paidWithCardId: _optInt(m, 'paidWithCardId'),
    isInvestmentMove: _optBool(m, 'isInvestmentMove'),
    status: _reqEnum(m, 'status', EntryStatus.values),
    day: _optInt(m, 'day'),
    note: _optString(m, 'note'),
  );
}

InvestmentMove _parseMove(Map<String, Object?> m) {
  final day = _reqInt(m, 'day');
  if (day < 1 || day > 31) {
    throw const _ValidationError('Dia do rendimento inválido.');
  }
  return InvestmentMove(
    id: _reqInt(m, 'id'),
    monthKey: _reqMonthKey(m, 'monthKey'),
    day: day,
    amountCents: _reqInt(m, 'amountCents'),
    note: _optString(m, 'note'),
  );
}
