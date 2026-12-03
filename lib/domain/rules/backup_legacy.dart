import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_data.dart';

/// Último `schemaVersion` gravado no formato antigo (app 0.3.0 e 0.4.0).
const _maxSchemaVersion = 2;

/// Lê o formato v1 (chaves em inglês, com `schemaVersion`). Só leitura: as
/// exportações novas usam o formato v3 (`backup_codec.dart`).
BackupParseResult parseLegacyBackup(Map<String, Object?> decoded) {
  try {
    final schemaVersion = _reqInt(decoded, 'schemaVersion');
    if (schemaVersion < 1) {
      return const BackupParseFailure('Versão de backup inválida.');
    }
    if (schemaVersion > _maxSchemaVersion) {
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
    final firstMonth = settings[settingFirstMonth];
    if (firstMonth != null) {
      _toMonthKey(int.tryParse(firstMonth) ?? 0, settingFirstMonth);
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
    final months = <MonthKey>[];
    final closed = <MonthKey>{};
    for (final raw in _reqList(decoded, 'months')) {
      final m = _asMap(raw, 'months');
      final month = _reqMonthKey(m, 'monthKey');
      months.add(month);
      if (_optDateTime(m, 'closedAt') != null) closed.add(month);
    }
    final entries = [
      for (final raw in _reqList(decoded, 'entries'))
        _parseEntry(_asMap(raw, 'entries'), months.toSet(), closed),
    ];
    final investmentMoves = [
      for (final raw in _reqList(decoded, 'investmentMoves'))
        _parseMove(_asMap(raw, 'investmentMoves')),
    ];

    return BackupParseSuccess(
      BackupData(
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

MonthEntry _parseEntry(
  Map<String, Object?> m,
  Set<MonthKey> validMonths,
  Set<MonthKey> closedMonths,
) {
  final monthKey = _reqMonthKey(m, 'monthKey');
  final status = _reqEnum(m, 'status', EntryStatus.values);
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
    // O previsto de um mês fechado já tinha entrado no investimento.
    status: status == EntryStatus.pending && closedMonths.contains(monthKey)
        ? EntryStatus.done
        : status,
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
