import 'dart:convert';

import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_data.dart';
import 'backup_legacy.dart';
import 'backup_schema.dart';
import 'backup_v2.dart';
import 'investment_projection.dart';

export 'backup_data.dart';

/// Um registro do arquivo (chaves em português, valores JSON).
typedef BackupRow = Map<String, Object?>;

// ---------------------------------------------------------------- exportação

/// Gera o arquivo único de backup e conversa com IA (formato v3).
///
/// Toda seção sai com a descrição dos campos, mesmo vazia. Cada registro
/// ocupa uma linha, para o arquivo ficar curto e legível.
String encodeBackupJson(BackupData data) {
  final rows = backupRows(data);
  final parts = <String, String>{
    'app': jsonEncode(backupAppId),
    'versaoFormato': '$backupFormatVersion',
    'versaoApp': jsonEncode(data.appVersion),
    'nomeRelatorio': jsonEncode(data.reportName),
    'exportadoEm': jsonEncode(data.exportedAt?.toIso8601String()),
    'instrucoesParaIA': _indented(backupAiInstructions),
    for (final s in backupSections) s.key: _encodeSection(s, rows[s.key]!),
  };
  final body = parts.entries.map((e) => '  "${e.key}": ${e.value}').join(',\n');
  return '{\n$body\n}\n';
}

String _indented(Object? value) => const JsonEncoder.withIndent(
  '  ',
).convert(value).replaceAll('\n', '\n  ');

String _encodeSection(BackupSection section, List<BackupRow> rows) {
  final header = _indented({
    'descricao': section.description,
    'comoCadastrar': section.howTo,
    'campos': {for (final f in section.fields) f.key: f.help},
    'exemploDeItemNovo': ?section.example,
  });
  final String values;
  if (section.single) {
    values = jsonEncode(rows.single);
  } else if (rows.isEmpty) {
    values = '[]';
  } else {
    values = '[\n${rows.map((r) => '      ${jsonEncode(r)}').join(',\n')}\n    ]';
  }
  // Troca o "}" final do cabeçalho pelos dados da seção.
  final open = header.substring(0, header.length - '\n  }'.length);
  return '$open,\n    "${section.rowsKey}": $values\n  }';
}

/// Os dados no formato do arquivo, por seção. Também serve para contar os
/// itens no resumo da importação.
Map<String, List<BackupRow>> backupRows(BackupData d) => {
  'investimentoInicial': [
    {
      'valorCentavos': _intSetting(d, settingInitialInvestment) ?? 0,
      'mes': _monthText(_monthFromInt(_intSetting(d, settingFirstMonth))),
    },
  ],
  'metaInvestimento': [
    {'valorMensalCentavos': _intSetting(d, settingMonthlyGoal) ?? 0},
  ],
  'projecao': [
    {
      'taxaAnual': _intSetting(d, settingAnnualRate) ?? defaultAnnualRateBps,
      'selicAtualizadaEm': DateTime.tryParse(
        d.settings[settingSelicUpdatedAt] ?? '',
      )?.toIso8601String(),
    },
  ],
  'cartoes': [
    for (final c in d.cards)
      _versionedRow(c.id, c.effectiveVersions, _cardRow, c.sortOrder),
  ],
  'receitasFixas': _recurringRows(d, FlowKind.income),
  'despesasFixas': _recurringRows(d, FlowKind.expense),
  'itensAnuais': [
    for (final a in d.annualItems)
      _versionedRow(a.id, a.effectiveVersions, _annualRow, null),
  ],
  'receitasDosMeses': [
    for (final e in d.entries)
      if (e.kind == EntryKind.income) _entryRow(e),
  ],
  'despesasDosMeses': [
    for (final e in d.entries)
      if (e.kind == EntryKind.expense) _entryRow(e),
  ],
  'faturasDosMeses': [
    for (final e in d.entries)
      if (e.kind == EntryKind.card) _invoiceRow(e),
  ],
  'rendimentosEPrejuizos': [
    for (final m in d.investmentMoves)
      {
        'mes': _monthText(m.monthKey),
        'tipo': backupYieldChoices[m.amountCents < 0 ? 1 : 0],
        'valorCentavos': m.amountCents.abs(),
        'observacao': m.note,
      },
  ],
};

int? _intSetting(BackupData d, String key) =>
    int.tryParse(d.settings[key] ?? '');

List<BackupRow> _recurringRows(BackupData d, FlowKind kind) => [
  for (final r in d.recurringItems)
    if (r.kind == kind)
      _versionedRow(
        r.id,
        r.effectiveVersions,
        (v) => _recurringRow(v, kind),
        r.sortOrder,
      ),
];

/// A última versão vira os campos do item; as demais, `versoesAnteriores`.
BackupRow _versionedRow<V>(
  int id,
  List<V> versions,
  BackupRow Function(V) toRow,
  int? sortOrder,
) => {
  'id': id,
  ...toRow(versions.last),
  'ordem': ?sortOrder,
  'versoesAnteriores': [
    for (final v in versions.take(versions.length - 1)) toRow(v),
  ],
};

BackupRow _cardRow(CardVersion v) => {
  'apelido': v.nickname,
  'ultimosDigitos': v.lastDigits,
  'metaCentavos': v.goalCents,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

BackupRow _recurringRow(RecurringVersion v, FlowKind kind) => {
  'nome': v.name,
  'valorCentavos': v.amountCents,
  if (kind == FlowKind.expense) 'pagoNoCartaoId': v.paidWithCardId,
  'movimentoInvestimento': v.isInvestmentMove,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

BackupRow _annualRow(AnnualVersion v) => {
  'tipo': backupFlowChoices[v.kind.index],
  'nome': v.name,
  'mesDoAno': v.monthOfYear,
  'valorCentavos': v.amountCents,
  'pagoNoCartaoId': v.paidWithCardId,
  'movimentoInvestimento': v.isInvestmentMove,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

/// Na mesma ordem de `backupOriginChoices`.
/// Campos que existiam antes da 0.7.4 (o dia do pagamento). Quem lê ignora.
const _removedKeys = {'dia', 'diaPagamento'};

const _sources = [
  EntrySource.recurring,
  EntrySource.annual,
  EntrySource.oneOff,
  EntrySource.adjustment,
];

BackupRow _entryRow(MonthEntry e) => {
  'mes': _monthText(e.monthKey),
  'mesOrigem': e.isMoved ? _monthText(e.referenceMonthKey) : null,
  'origem': backupOriginChoices[_sources.indexOf(e.source)],
  'origemId': e.sourceId,
  'nome': e.name,
  'valorBaseCentavos': e.baseCents,
  'valorPrevistoCentavos': e.plannedCents,
  'valorRealCentavos': e.actualCents,
  if (e.kind == EntryKind.expense) 'pagoNoCartaoId': e.paidWithCardId,
  'movimentoInvestimento': e.isInvestmentMove,
  'situacao': backupStatusChoices[e.status.index],
  'observacao': e.note,
};

BackupRow _invoiceRow(MonthEntry e) => {
  'mes': _monthText(e.monthKey),
  'mesOrigem': e.isMoved ? _monthText(e.referenceMonthKey) : null,
  'cartaoId': e.sourceId,
  'nome': e.name,
  'metaCentavos': e.goalCents ?? e.baseCents,
  'valorPrevistoCentavos': e.plannedCents,
  'valorAtualCentavos': e.actualCents,
  'situacao': backupStatusChoices[e.status.index],
  'observacao': e.note,
};

// ---------------------------------------------------------------- importação

/// Lê e valida um arquivo (v1, v2 ou v3). Nunca lança exceção: devolve os erros.
///
/// O arquivo é o relatório inteiro: seção ausente fica vazia, com aviso.
BackupParseResult parseAndValidateBackup(String rawJson, {MonthKey? today}) {
  final decoded = _decodeLenient(rawJson);
  if (decoded == null) {
    return const BackupParseFailure(
      'O arquivo não é um JSON válido. Se ele veio de uma IA, peça o arquivo '
      'de novo, completo e sem comentários.',
    );
  }
  if (decoded is! Map<String, Object?>) {
    return const BackupParseFailure(
      'Arquivo inválido: formato não reconhecido.',
    );
  }
  final app = decoded['app'];
  final hasSection =
      isBackupV2(decoded) ||
      backupSections.any((s) => decoded.containsKey(s.key));
  if (app != backupAppId && (app != null || !hasSection)) {
    return const BackupParseFailure(
      'Este arquivo não parece ser do Carteira Educada.',
    );
  }
  if (decoded.containsKey('schemaVersion') &&
      !decoded.containsKey('versaoFormato')) {
    return parseLegacyBackup(decoded);
  }
  final version = int.tryParse(
    '${decoded['versaoFormato'] ?? (isBackupV2(decoded) ? 2 : 3)}',
  );
  if (version == null || version < 2) {
    return const BackupParseFailure('Campo "versaoFormato" inválido.');
  }
  if (version > backupFormatVersion) {
    return const BackupParseFailure(
      'Este arquivo foi criado numa versão mais nova do app. '
      'Atualize o app antes de importar.',
    );
  }
  if (!hasSection) {
    return const BackupParseFailure(
      'O arquivo não tem nenhuma seção de dados (cartoes, receitasFixas, '
      'despesasFixas...).',
    );
  }
  final month = today ?? MonthKey.current();
  if (version == 2) {
    final errors = <String>[];
    final upgraded = upgradeBackupV2(decoded, errors);
    return _Reader(upgraded, month, errors, entriesFollowBase: false).read();
  }
  return _Reader(decoded, month, [], entriesFollowBase: true).read();
}

/// Aceita texto em volta do JSON (ex.: resposta da IA com blocos ```json```).
Object? _decodeLenient(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isNotEmpty) {
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      // Continua para extração dentro de texto/Markdown.
    }
  }

  Object? fallbackMap;
  Object? preferredMap;
  for (final candidate in _extractBalancedJsonObjects(raw)) {
    try {
      final decoded = jsonDecode(candidate);
      if (decoded is Map<String, Object?>) {
        fallbackMap = decoded;
        if (decoded['app'] == backupAppId ||
            isBackupV2(decoded) ||
            backupSections.any((s) => decoded.containsKey(s.key))) {
          preferredMap = decoded;
        }
      }
    } on FormatException {
      continue;
    }
  }
  if (preferredMap != null) return preferredMap;

  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  if (start >= 0 && end > start) {
    try {
      return jsonDecode(raw.substring(start, end + 1));
    } on FormatException {
      // Ignora e devolve fallbackMap se houver.
    }
  }
  return fallbackMap;
}

/// Extrai objetos `{...}` balanceados respeitando strings JSON com escapes.
Iterable<String> _extractBalancedJsonObjects(String raw) sync* {
  var depth = 0;
  var start = -1;
  var inString = false;
  var escaped = false;
  for (var i = 0; i < raw.length; i++) {
    final ch = raw.codeUnitAt(i);
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (ch == 0x5C /* \ */) {
        escaped = true;
      } else if (ch == 0x22 /* " */) {
        inString = false;
      }
      continue;
    }
    if (ch == 0x22 /* " */) {
      inString = true;
    } else if (ch == 0x7B /* { */) {
      if (depth == 0) start = i;
      depth++;
    } else if (ch == 0x7D /* } */ && depth > 0) {
      depth--;
      if (depth == 0 && start >= 0) {
        yield raw.substring(start, i + 1);
        start = -1;
      }
    }
  }
}

class _FieldError implements Exception {
  const _FieldError(this.message);
  final String message;
}

class _Reader {
  _Reader(
    this.decoded,
    this.today,
    this.errors, {
    required this.entriesFollowBase,
  });

  static const _maxErrors = 12;
  static const _metaKeys = {
    'app',
    'versaoFormato',
    'versaoApp',
    'nomeRelatorio',
    'exportadoEm',
    'instrucoesParaIA',
  };

  final Map<String, Object?> decoded;
  final MonthKey today;
  final List<String> errors;
  final bool entriesFollowBase;
  final warnings = <String>{};

  BackupParseResult read() {
    final known = {..._metaKeys, for (final s in backupSections) s.key};
    for (final key in decoded.keys.where((k) => !known.contains(k))) {
      warnings.add('A seção "$key" não existe no app e foi ignorada.');
    }
    final rows = {for (final s in backupSections) s.key: _readSection(s)};
    _inheritInvoiceGoals(rows);
    if (errors.isEmpty) {
      _assignIds(rows);
      _checkRules(rows);
    }
    if (errors.isNotEmpty) {
      final more = errors.length - _maxErrors;
      return BackupParseFailure(
        [
          ...errors.take(_maxErrors).map((e) => '• $e'),
          if (more > 0) '• e mais $more erro(s).',
        ].join('\n'),
      );
    }
    return BackupParseSuccess(_build(rows), warnings: warnings.toList());
  }

  List<BackupRow> _readSection(BackupSection section) {
    var raw = decoded[section.key];
    if (raw is Map<String, Object?>) {
      // "valores" pode vir solto, sem o cabeçalho da seção.
      raw = raw.containsKey(section.rowsKey) || !section.single
          ? raw[section.rowsKey]
          : raw;
    }
    if (raw == null) {
      warnings.add(
        '"${section.title}" não veio no arquivo: o relatório fica sem esses '
        'dados.',
      );
      return section.single ? [_readRow(section, {})] : [];
    }
    if (section.single) {
      if (raw is Map<String, Object?>) {
        return [_readRow(section, raw)];
      }
    } else if (raw is List<Object?>) {
      final result = <BackupRow>[];
      for (final (i, item) in raw.indexed) {
        if (item is! Map<String, Object?>) {
          errors.add('${section.title}, item ${i + 1}: não é um registro.');
          continue;
        }
        result.add(
          _readRow(
            section,
            item,
            where: '${section.title}, item ${i + 1}${_nameOf(item)}',
            allowMissingInvoiceGoal: section.key == 'faturasDosMeses',
          ),
        );
      }
      return result;
    }
    errors.add('${section.title}: "${section.rowsKey}" inválido.');
    return const [];
  }

  String _nameOf(BackupRow item) {
    final name = item['apelido'] ?? item['nome'];
    return name is String ? ' ("$name")' : '';
  }

  BackupRow _readRow(
    BackupSection section,
    BackupRow raw, {
    String? where,
    bool allowMissingInvoiceGoal = false,
  }) {
    final place = where ?? section.title;
    final row = _readFields(
      section.fields,
      raw,
      place,
      section,
      allowMissingKeys: allowMissingInvoiceGoal ? const {'metaCentavos'} : const {},
    );
    if (section.hasVersions) {
      // Item novo sem início definido vale a partir do mês atual.
      final isNew = raw['id'] == null && raw['validoDesde'] == null;
      if (isNew || !raw.containsKey('validoDesde')) {
        row['validoDesde'] = _monthText(today);
      }
    }
    return row;
  }

  BackupRow _readFields(
    Iterable<BackupField> fields,
    BackupRow raw,
    String place,
    BackupSection section, {
    Set<String> allowMissingKeys = const {},
  }) {
    final keys = {for (final f in fields) f.key};
    for (final key in raw.keys.where((k) => !keys.contains(k))) {
      // O dia do pagamento saiu na 0.7.4: arquivos antigos ainda trazem esses
      // campos, e eles são ignorados sem aviso.
      if (_removedKeys.contains(key)) continue;
      if (section.single && (key == 'descricao' || key == 'campos')) continue;
      if (section.single && key == 'comoCadastrar') continue;
      warnings.add(
        '${section.title}: o campo "$key" não existe e foi ignorado.',
      );
    }
    final row = <String, Object?>{};
    for (final f in fields) {
      try {
        final value = f.type == BackupFieldType.versions
            ? _readVersions(section, raw[f.key], place)
            : _readValue(f, raw[f.key]);
        if (value == null && f.required && !allowMissingKeys.contains(f.key)) {
          throw const _FieldError('é obrigatório');
        }
        row[f.key] = value ?? f.fallback;
      } on _FieldError catch (e) {
        errors.add('$place: "${f.key}" ${e.message}.');
      }
    }
    return row;
  }

  /// Se uma fatura veio sem `metaCentavos`, herda do cartão correspondente.
  void _inheritInvoiceGoals(Map<String, List<BackupRow>> rows) {
    final goalsByCardId = <int, int>{
      for (final card in rows['cartoes']!)
        if (card['id'] is int && card['metaCentavos'] is int)
          card['id']! as int: card['metaCentavos']! as int,
    };
    for (final invoice in rows['faturasDosMeses']!) {
      if (invoice['metaCentavos'] != null) continue;
      final cardId = invoice['cartaoId'];
      final inherited = cardId is int ? goalsByCardId[cardId] : null;
      if (inherited != null) {
        invoice['metaCentavos'] = inherited;
      } else {
        errors.add(
          'Faturas dos meses${_nameOf(invoice)}: "metaCentavos" é obrigatório.',
        );
      }
    }
  }

  List<BackupRow> _readVersions(
    BackupSection section,
    Object? raw,
    String place,
  ) {
    if (raw == null) return [];
    if (raw is! List<Object?>) throw const _FieldError('deve ser uma lista');
    return [
      for (final v in raw)
        if (v is Map<String, Object?>)
          _readFields(
            section.versionFields,
            v,
            '$place, versoesAnteriores',
            section,
          )
        else
          throw const _FieldError('tem um registro inválido'),
    ];
  }

  Object? _readValue(BackupField f, Object? raw) {
    if (raw == null) return null;
    int integer(String message, {int? min, int? max}) {
      if (raw is! int ||
          (min != null && raw < min) ||
          (max != null && raw > max)) {
        throw _FieldError(message);
      }
      return raw;
    }

    switch (f.type) {
      case BackupFieldType.id:
      case BackupFieldType.cardRef:
        return integer('deve ser um número inteiro maior que zero', min: 1);
      case BackupFieldType.order:
        return integer('deve ser um número inteiro');
      case BackupFieldType.cents:
        return integer(
          'deve ser um inteiro em centavos, zero ou mais '
          '(R\$ 1.500,00 = 150000)',
          min: 0,
        );
      case BackupFieldType.rate:
        return integer(
          'deve ser um inteiro de 0 a $maxAnnualRateBps (13,75% = 1375)',
          min: 0,
          max: maxAnnualRateBps,
        );
      case BackupFieldType.monthOfYear:
        return integer('deve ser um mês de 1 a 12', min: 1, max: 12);
      case BackupFieldType.month:
        return _readMonth(raw);
      case BackupFieldType.flag:
        if (raw is bool) return raw;
        throw const _FieldError('deve ser true ou false');
      case BackupFieldType.text:
        if (raw is! String) throw const _FieldError('deve ser um texto');
        if (f.required && raw.trim().isEmpty) {
          throw const _FieldError('não pode ficar vazio');
        }
        return raw;
      case BackupFieldType.digits:
        if (raw is String && RegExp(r'^\d{0,4}$').hasMatch(raw)) {
          return raw.isEmpty ? null : raw;
        }
        throw const _FieldError('deve ser um texto com até 4 números');
      case BackupFieldType.dateTime:
        if (raw is String && DateTime.tryParse(raw) != null) return raw;
        throw const _FieldError('deve ser uma data ISO 8601');
      case BackupFieldType.choice:
        if (f.choices.contains(raw)) return raw;
        throw _FieldError('deve ser um destes: ${f.choices.join(', ')}');
      case BackupFieldType.versions:
        throw StateError('lido em _readVersions');
    }
  }

  /// Aceita `"2026-12"` e, por tolerância, `202612`.
  String _readMonth(Object? raw) {
    final match = RegExp(r'^(\d{4})-?(\d{2})$').firstMatch('$raw');
    final year = int.parse(match?[1] ?? '0');
    final month = int.parse(match?[2] ?? '0');
    if (year < 2000 || year > 2100 || month < 1 || month > 12) {
      throw const _FieldError('deve ser um mês no formato AAAA-MM');
    }
    return _monthText(MonthKey(year, month))!;
  }

  /// Dá um id ainda não usado a cada item novo.
  void _assignIds(Map<String, List<BackupRow>> rows) {
    var last = 0;
    for (final row in rows.values.expand((r) => r)) {
      for (final id in [row['id'], row['origemId'], row['cartaoId']]) {
        if (id is int && id > last) last = id;
      }
    }
    for (final section in backupSections) {
      if (section.single || section.idKey != 'id') continue;
      for (final row in rows[section.key]!) {
        row['id'] ??= ++last;
      }
    }
  }

  void _checkRules(Map<String, List<BackupRow>> rows) {
    void unique(String title, Iterable<Object?> ids) {
      final seen = <Object?>{};
      for (final id in ids) {
        if (!seen.add(id)) {
          errors.add('$title: "$id" está repetido. Em item novo, use id null.');
        }
      }
    }

    unique('Cartões', rows['cartoes']!.map((r) => r['id']));
    unique(
      'Receitas e despesas fixas',
      [...rows['receitasFixas']!, ...rows['despesasFixas']!].map((r) => r['id']),
    );
    unique('Itens anuais', rows['itensAnuais']!.map((r) => r['id']));

    final first = rows['investimentoInicial']!.single['mes'] as String?;
    if (first != null && _month(first)!.isAfter(today)) {
      errors.add(
        'Valor investido inicial: "mes" não pode ser um mês futuro.',
      );
    }

    for (final section in backupSections.where((s) => s.hasVersions)) {
      for (final row in rows[section.key]!) {
        final versions = [...row['versoesAnteriores']! as List<BackupRow>, row];
        for (var i = 1; i < versions.length; i++) {
          final end = _month(versions[i - 1]['validoAte']);
          final start = _month(versions[i]['validoDesde']);
          if (end == null || start == null || !end.isBefore(start)) {
            errors.add(
              '${section.title}${_nameOf(row)}: em "versoesAnteriores", cada '
              'validoAte deve vir antes do validoDesde seguinte.',
            );
            break;
          }
        }
      }
    }

    final origins = <Object>{};
    void checkOrigin(String title, BackupRow row, Object? origin, Object? id) {
      if (origins.add((origin, id, row['mesOrigem'] ?? row['mes']))) return;
      errors.add(
        '$title${_nameOf(row)}: repetido em ${row['mes']}. Se ele veio de outro '
        'mês, preencha "mesOrigem".',
      );
    }

    for (final (key, title) in const [
      ('receitasDosMeses', 'Receitas dos meses'),
      ('despesasDosMeses', 'Despesas dos meses'),
    ]) {
      for (final row in rows[key]!) {
        final origin = row['origem'];
        if (origin == 'avulso' || origin == 'ajuste') {
          row['origemId'] = null;
        } else if (row['origemId'] == null) {
          errors.add(
            '$title${_nameOf(row)}: falta "origemId". Em item novo, use origem '
            '"avulso".',
          );
        } else {
          checkOrigin(title, row, origin, row['origemId']);
        }
      }
    }
    for (final row in rows['faturasDosMeses']!) {
      checkOrigin('Faturas dos meses', row, 'cartao', row['cartaoId']);
    }
  }

  BackupData _build(Map<String, List<BackupRow>> rows) {
    final initial = rows['investimentoInicial']!.single;
    final projection = rows['projecao']!.single;
    final entries = [
      for (final r in rows['receitasDosMeses']!)
        _buildEntry(r, EntryKind.income),
      for (final r in rows['despesasDosMeses']!)
        _buildEntry(r, EntryKind.expense),
      for (final r in rows['faturasDosMeses']!) _buildInvoice(r),
    ];
    final rawName = decoded['nomeRelatorio'];
    final reportName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : null;
    return BackupData(
      reportName: reportName,
      appVersion: '${decoded['versaoApp'] ?? backupAppVersion}',
      exportedAt: DateTime.tryParse('${decoded['exportadoEm']}'),
      settings: {
        settingFirstMonth: '${(_month(initial['mes']) ?? today).value}',
        settingInitialInvestment: '${initial['valorCentavos']}',
        settingMonthlyGoal:
            '${rows['metaInvestimento']!.single['valorMensalCentavos']}',
        settingAnnualRate: '${projection['taxaAnual'] ?? defaultAnnualRateBps}',
        settingSelicUpdatedAt: '${projection['selicAtualizadaEm'] ?? ''}',
      },
      cards: rows['cartoes']!.map(_buildCard).toList(),
      recurringItems: [
        for (final r in rows['receitasFixas']!)
          _buildRecurring(r, FlowKind.income),
        for (final r in rows['despesasFixas']!)
          _buildRecurring(r, FlowKind.expense),
      ],
      annualItems: rows['itensAnuais']!.map(_buildAnnual).toList(),
      months: {for (final e in entries) e.monthKey}.toList()..sort(),
      entries: entries,
      investmentMoves: [
        for (final (i, r) in rows['rendimentosEPrejuizos']!.indexed)
          InvestmentMove(
            id: i + 1,
            monthKey: _month(r['mes'])!,
            amountCents:
                (r['valorCentavos']! as int) * (r['tipo'] == 'prejuizo' ? -1 : 1),
            note: r['observacao'] as String?,
          ),
      ],
      entriesFollowBase: entriesFollowBase,
    );
  }
}

List<BackupRow> _allVersions(BackupRow r) => [
  ...r['versoesAnteriores']! as List<BackupRow>,
  r,
];

CreditCard _buildCard(BackupRow r) {
  final id = r['id']! as int;
  final versions = [
    for (final v in _allVersions(r))
      CardVersion(
        cardId: id,
        nickname: v['apelido']! as String,
        lastDigits: v['ultimosDigitos'] as String?,
        goalCents: v['metaCentavos']! as int,
        validFrom: _month(v['validoDesde']),
        validTo: _month(v['validoAte']),
      ),
  ];
  final last = versions.last;
  return CreditCard(
    id: id,
    nickname: last.nickname,
    lastDigits: last.lastDigits,
    goalCents: last.goalCents,
    validFrom: versions.first.validFrom,
    validTo: last.validTo,
    sortOrder: r['ordem']! as int,
    versions: versions,
  );
}

RecurringItem _buildRecurring(BackupRow r, FlowKind kind) {
  final id = r['id']! as int;
  final versions = [
    for (final v in _allVersions(r))
      RecurringVersion(
        itemId: id,
        name: v['nome']! as String,
        amountCents: v['valorCentavos']! as int,
        paidWithCardId: _paidWithCard(v),
        isInvestmentMove: v['movimentoInvestimento']! as bool,
        validFrom: _month(v['validoDesde']),
        validTo: _month(v['validoAte']),
      ),
  ];
  final last = versions.last;
  return RecurringItem(
    id: id,
    kind: kind,
    name: last.name,
    amountCents: last.amountCents,
    paidWithCardId: last.paidWithCardId,
    isInvestmentMove: last.isInvestmentMove,
    validFrom: versions.first.validFrom,
    validTo: last.validTo,
    sortOrder: r['ordem']! as int,
    versions: versions,
  );
}

AnnualItem _buildAnnual(BackupRow r) {
  final id = r['id']! as int;
  final versions = [
    for (final v in _allVersions(r))
      AnnualVersion(
        itemId: id,
        kind: FlowKind.values[backupFlowChoices.indexOf(v['tipo']! as String)],
        name: v['nome']! as String,
        monthOfYear: v['mesDoAno']! as int,
        amountCents: v['valorCentavos']! as int,
        paidWithCardId: _paidWithCard(v),
        isInvestmentMove: v['movimentoInvestimento']! as bool,
        validFrom: _month(v['validoDesde']),
        validTo: _month(v['validoAte']),
      ),
  ];
  final last = versions.last;
  return AnnualItem(
    id: id,
    kind: last.kind,
    name: last.name,
    monthOfYear: last.monthOfYear,
    amountCents: last.amountCents,
    paidWithCardId: last.paidWithCardId,
    isInvestmentMove: last.isInvestmentMove,
    validFrom: versions.first.validFrom,
    validTo: last.validTo,
    versions: versions,
  );
}

MonthEntry _buildEntry(BackupRow r, EntryKind kind) {
  final month = _month(r['mes'])!;
  final planned = r['valorPrevistoCentavos']! as int;
  return MonthEntry(
    monthKey: month,
    referenceMonthKey: _referenceMonth(r),
    kind: kind,
    source: _sources[backupOriginChoices.indexOf(r['origem']! as String)],
    sourceId: r['origemId'] as int?,
    name: r['nome']! as String,
    baseCents: r['valorBaseCentavos'] as int? ?? planned,
    plannedCents: planned,
    actualCents: r['valorRealCentavos'] as int?,
    paidWithCardId: kind == EntryKind.expense ? _paidWithCard(r) : null,
    isInvestmentMove: r['movimentoInvestimento']! as bool,
    status: _entryStatus(r),
    note: r['observacao'] as String?,
  );
}

MonthEntry _buildInvoice(BackupRow r) {
  final goal = r['metaCentavos']! as int;
  return MonthEntry(
    monthKey: _month(r['mes'])!,
    referenceMonthKey: _referenceMonth(r),
    kind: EntryKind.card,
    source: EntrySource.card,
    sourceId: r['cartaoId']! as int,
    name: r['nome']! as String,
    baseCents: goal,
    plannedCents: r['valorPrevistoCentavos'] as int? ?? goal,
    actualCents: r['valorAtualCentavos'] as int?,
    goalCents: goal,
    status: _entryStatus(r),
    note: r['observacao'] as String?,
  );
}

MonthKey? _referenceMonth(BackupRow r) =>
    r['mesOrigem'] == r['mes'] ? null : _month(r['mesOrigem']);

EntryStatus _entryStatus(BackupRow r) =>
    EntryStatus.values[backupStatusChoices.indexOf(r['situacao']! as String)];

/// Depósito e saque do investimento nunca são pagos no cartão.
int? _paidWithCard(BackupRow r) =>
    r['movimentoInvestimento'] == true ? null : r['pagoNoCartaoId'] as int?;

// ---------------------------------------------------------------- conversões

String? _monthText(MonthKey? m) =>
    m == null ? null : '${m.year}-${m.month.toString().padLeft(2, '0')}';

MonthKey? _month(Object? text) => text == null
    ? null
    : MonthKey.fromInt(int.parse('$text'.replaceFirst('-', '')));

MonthKey? _monthFromInt(int? value) =>
    value == null ? null : MonthKey.fromInt(value);
