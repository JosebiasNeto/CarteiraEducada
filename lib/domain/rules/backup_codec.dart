import 'dart:convert';

import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'backup_data.dart';
import 'backup_legacy.dart';
import 'backup_schema.dart';

export 'backup_data.dart';

/// Um registro do arquivo (chaves em português, valores JSON).
typedef BackupRow = Map<String, Object?>;

// ---------------------------------------------------------------- exportação

/// Gera o arquivo único de backup e conversa com IA (formato v2).
///
/// Toda seção sai com a descrição dos campos, mesmo vazia. Cada registro
/// ocupa uma linha, para o arquivo ficar curto e legível.
String encodeBackupJson(BackupData data) {
  final rows = backupRows(data);
  final parts = <String, String>{
    'app': jsonEncode(backupAppId),
    'versaoFormato': '$backupFormatVersion',
    'versaoApp': jsonEncode(data.appVersion),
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

/// Os dados no formato do arquivo, por seção. Também serve para comparar
/// dois retratos na prévia da importação.
Map<String, List<BackupRow>> backupRows(BackupData d) => {
  'configuracoes': [
    {
      'primeiroMes': _monthText(
        _monthFromInt(int.tryParse(d.settings[settingFirstMonth] ?? '')),
      ),
    },
  ],
  'investimento': [
    {
      'valorInicialCentavos':
          int.tryParse(d.settings[settingInitialInvestment] ?? '') ?? 0,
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
  'meses': [
    for (final m in d.months)
      {
        'mes': _monthText(m.monthKey),
        'fechadoEm': m.closedAt?.toIso8601String(),
        'resultadoInvestimentoCentavos': m.investmentDeltaCents,
        'saldoInvestimentoCentavos': m.closingBalanceCents,
      },
  ],
  'lancamentos': [for (final e in d.entries) backupEntryRow(e)],
  'rendimentos': [
    for (final m in d.investmentMoves)
      {
        'id': m.id,
        'mes': _monthText(m.monthKey),
        'dia': m.day,
        'valorCentavos': m.amountCents,
        'observacao': m.note,
      },
  ],
};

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
  'diaPagamento': v.paymentDay,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

BackupRow _recurringRow(RecurringVersion v, FlowKind kind) => {
  'nome': v.name,
  'valorCentavos': v.amountCents,
  'dia': v.day,
  if (kind == FlowKind.expense) 'pagoNoCartaoId': v.paidWithCardId,
  'movimentoInvestimento': v.isInvestmentMove,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

BackupRow _annualRow(AnnualVersion v) => {
  'tipo': _choiceText('itensAnuais', 'tipo', v.kind),
  'nome': v.name,
  'mesDoAno': v.monthOfYear,
  'valorCentavos': v.amountCents,
  'dia': v.day,
  'pagoNoCartaoId': v.paidWithCardId,
  'movimentoInvestimento': v.isInvestmentMove,
  'validoDesde': _monthText(v.validFrom),
  'validoAte': _monthText(v.validTo),
};

BackupRow backupEntryRow(MonthEntry e) => {
  'id': e.id,
  'mes': _monthText(e.monthKey),
  'mesOrigem': e.isMoved ? _monthText(e.referenceMonthKey) : null,
  'tipo': _choiceText('lancamentos', 'tipo', e.kind),
  'origem': _choiceText('lancamentos', 'origem', e.source),
  'origemId': e.sourceId,
  'nome': e.name,
  'valorBaseCentavos': e.baseCents,
  'valorPrevistoCentavos': e.plannedCents,
  'valorRealCentavos': e.actualCents,
  'metaCentavos': e.goalCents,
  'pagoNoCartaoId': e.paidWithCardId,
  'movimentoInvestimento': e.isInvestmentMove,
  'situacao': _choiceText('lancamentos', 'situacao', e.status),
  'dia': e.day,
  'observacao': e.note,
};

// ---------------------------------------------------------------- importação

/// Lê e valida um arquivo (v1 ou v2). Nunca lança exceção: devolve os erros.
///
/// No v2, o que faltar é completado com `current` (os dados do aparelho):
/// seções ausentes e campos omitidos de itens que já existem.
BackupParseResult parseAndValidateBackup(
  String rawJson, {
  BackupData? current,
  MonthKey? today,
}) {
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
  final hasSection = backupSections.any((s) => decoded.containsKey(s.key));
  if (app != backupAppId && (app != null || !hasSection)) {
    return const BackupParseFailure(
      'Este arquivo não parece ser do Carteira Educada.',
    );
  }
  if (decoded.containsKey('schemaVersion') &&
      !decoded.containsKey('versaoFormato')) {
    return parseLegacyBackup(decoded);
  }
  final version = int.tryParse('${decoded['versaoFormato'] ?? 2}');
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
  return _Reader(decoded, current, today ?? MonthKey.current()).read();
}

/// Aceita texto em volta do JSON (ex.: bloco de código da IA).
Object? _decodeLenient(String raw) {
  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  for (final text in [
    raw,
    if (start >= 0 && end > start) raw.substring(start, end + 1),
  ]) {
    try {
      return jsonDecode(text);
    } on FormatException {
      continue;
    }
  }
  return null;
}

class _FieldError implements Exception {
  const _FieldError(this.message);
  final String message;
}

class _Reader {
  _Reader(this.decoded, this.current, this.today)
    : currentRows = current == null ? const {} : backupRows(current);

  static const _maxErrors = 12;
  static const _metaKeys = {
    'app',
    'versaoFormato',
    'versaoApp',
    'exportadoEm',
    'instrucoesParaIA',
  };

  final Map<String, Object?> decoded;
  final BackupData? current;
  final MonthKey today;
  final Map<String, List<BackupRow>> currentRows;
  final errors = <String>[];
  final warnings = <String>{};

  BackupParseResult read() {
    final known = {..._metaKeys, for (final s in backupSections) s.key};
    for (final key in decoded.keys.where((k) => !known.contains(k))) {
      warnings.add('A seção "$key" não existe no app e foi ignorada.');
    }
    final rows = {for (final s in backupSections) s.key: _readSection(s)};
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
    final existing = currentRows[section.key];
    var raw = decoded[section.key];
    if (raw is Map<String, Object?>) {
      // "valores" pode vir solto, sem o cabeçalho da seção.
      raw = raw.containsKey(section.rowsKey) || !section.single
          ? raw[section.rowsKey]
          : raw;
    }
    if (raw == null) {
      warnings.add(
        '"${section.title}" não veio no arquivo: ficam os dados atuais.',
      );
      return existing ?? (section.single ? [_readRow(section, {}, null)] : []);
    }
    if (section.single) {
      if (raw is Map<String, Object?>) {
        return [_readRow(section, raw, existing?.single)];
      }
    } else if (raw is List<Object?>) {
      final byId = {for (final r in existing ?? const []) r[section.idKey]: r};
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
            byId[_idOf(section, item)],
            where: '${section.title}, item ${i + 1}${_nameOf(item)}',
          ),
        );
      }
      return result;
    }
    errors.add('${section.title}: "${section.rowsKey}" inválido.');
    return const [];
  }

  Object? _idOf(BackupSection section, BackupRow item) {
    final raw = item[section.idKey];
    if (section.idKey != 'mes') return raw;
    try {
      return _readMonth(raw);
    } on _FieldError {
      return null;
    }
  }

  String _nameOf(BackupRow item) {
    final name = item['apelido'] ?? item['nome'];
    return name is String ? ' ("$name")' : '';
  }

  BackupRow _readRow(
    BackupSection section,
    BackupRow raw,
    BackupRow? existing, {
    String? where,
  }) {
    final place = where ?? section.title;
    final row = _readFields(section.fields, raw, existing, place, section);
    if (section.hasVersions && existing == null) {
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
    BackupRow? existing,
    String place,
    BackupSection section,
  ) {
    final keys = {for (final f in fields) f.key};
    for (final key in raw.keys.where((k) => !keys.contains(k))) {
      if (section.single && (key == 'descricao' || key == 'campos')) continue;
      if (section.single && key == 'comoCadastrar') continue;
      warnings.add(
        '${section.title}: o campo "$key" não existe e foi ignorado.',
      );
    }
    final row = <String, Object?>{};
    for (final f in fields) {
      if (!raw.containsKey(f.key) && existing != null) {
        row[f.key] = existing[f.key];
        continue;
      }
      try {
        final value = f.type == BackupFieldType.versions
            ? _readVersions(section, raw[f.key], place)
            : _readValue(f, raw[f.key]);
        if (value == null && f.required) {
          throw const _FieldError('é obrigatório');
        }
        row[f.key] = value ?? f.fallback;
      } on _FieldError catch (e) {
        errors.add('$place: "${f.key}" ${e.message}.');
      }
    }
    return row;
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
            null,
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
      case BackupFieldType.signedCents:
        return integer('deve ser um inteiro em centavos');
      case BackupFieldType.day:
        return integer('deve ser um dia de 1 a 31', min: 1, max: 31);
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
        if (f.choices.containsKey(raw)) return raw;
        throw _FieldError('deve ser um destes: ${f.choices.keys.join(', ')}');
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
    for (final row in [
      ...rows.values.expand((r) => r),
      ...currentRows.values.expand((r) => r),
    ]) {
      for (final id in [row['id'], row['origemId']]) {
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
    unique('Meses', rows['meses']!.map((r) => r['mes']));
    unique('Lançamentos', rows['lancamentos']!.map((r) => r['id']));
    unique('Rendimentos', rows['rendimentos']!.map((r) => r['id']));

    final first = rows['configuracoes']!.single['primeiroMes'] as String?;
    if (first != null && _month(first)!.isAfter(today)) {
      errors.add('Configurações: "primeiroMes" não pode ser um mês futuro.');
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
    for (final row in rows['lancamentos']!) {
      final place = 'Lançamentos${_nameOf(row)}';
      final origin = row['origem'];
      final isLoose = origin == 'avulso' || origin == 'ajuste';
      if ((row['tipo'] == 'fatura') != (origin == 'cartao')) {
        errors.add(
          '$place: tipo "fatura" só combina com origem "cartao". As faturas '
          'são criadas pelo app.',
        );
      } else if (isLoose) {
        row['origemId'] = null;
      } else if (row['origemId'] == null) {
        errors.add(
          '$place: falta "origemId". Em lançamento novo, use origem "avulso".',
        );
      } else if (!origins.add((
        origin,
        row['origemId'],
        row['mesOrigem'] ?? row['mes'],
      ))) {
        errors.add(
          '$place: repetido em ${row['mes']}. Se ele veio de outro mês, '
          'preencha "mesOrigem".',
        );
      }
    }
  }

  BackupData _build(Map<String, List<BackupRow>> rows) {
    final first = _month(rows['configuracoes']!.single['primeiroMes']) ?? today;
    final initial = rows['investimento']!.single['valorInicialCentavos'];
    return BackupData(
      appVersion: '${decoded['versaoApp'] ?? backupAppVersion}',
      exportedAt: DateTime.tryParse('${decoded['exportadoEm']}'),
      settings: {
        ...?current?.settings,
        settingFirstMonth: '${first.value}',
        settingInitialInvestment: '$initial',
      },
      cards: rows['cartoes']!.map(_buildCard).toList(),
      recurringItems: [
        for (final r in rows['receitasFixas']!)
          _buildRecurring(r, FlowKind.income),
        for (final r in rows['despesasFixas']!)
          _buildRecurring(r, FlowKind.expense),
      ],
      annualItems: rows['itensAnuais']!.map(_buildAnnual).toList(),
      months: [
        for (final r in rows['meses']!)
          MonthRecord(
            monthKey: _month(r['mes'])!,
            closedAt: DateTime.tryParse('${r['fechadoEm']}'),
            investmentDeltaCents: r['resultadoInvestimentoCentavos'] as int?,
            closingBalanceCents: r['saldoInvestimentoCentavos'] as int?,
          ),
      ],
      entries: rows['lancamentos']!.map(_buildEntry).toList(),
      investmentMoves: [
        for (final r in rows['rendimentos']!)
          InvestmentMove(
            id: r['id']! as int,
            monthKey: _month(r['mes'])!,
            day: r['dia']! as int,
            amountCents: r['valorCentavos']! as int,
            note: r['observacao'] as String?,
          ),
      ],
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
        paymentDay: v['diaPagamento']! as int,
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
    paymentDay: last.paymentDay,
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
        day: v['dia'] as int?,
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
    day: last.day,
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
        kind: _choice('itensAnuais', 'tipo', v['tipo'], FlowKind.values),
        name: v['nome']! as String,
        monthOfYear: v['mesDoAno']! as int,
        amountCents: v['valorCentavos']! as int,
        day: v['dia'] as int?,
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
    day: last.day,
    paidWithCardId: last.paidWithCardId,
    isInvestmentMove: last.isInvestmentMove,
    validFrom: versions.first.validFrom,
    validTo: last.validTo,
    versions: versions,
  );
}

MonthEntry _buildEntry(BackupRow r) {
  final month = _month(r['mes'])!;
  final reference = _month(r['mesOrigem']);
  final planned = r['valorPrevistoCentavos']! as int;
  final day = r['dia'] as int?;
  return MonthEntry(
    id: r['id']! as int,
    monthKey: month,
    referenceMonthKey: reference == month ? null : reference,
    kind: _choice('lancamentos', 'tipo', r['tipo'], EntryKind.values),
    source: _choice('lancamentos', 'origem', r['origem'], EntrySource.values),
    sourceId: r['origemId'] as int?,
    name: r['nome']! as String,
    baseCents: r['valorBaseCentavos'] as int? ?? planned,
    plannedCents: planned,
    actualCents: r['valorRealCentavos'] as int?,
    goalCents: r['metaCentavos'] as int?,
    paidWithCardId: r['tipo'] == 'despesa' ? _paidWithCard(r) : null,
    isInvestmentMove: r['movimentoInvestimento']! as bool,
    status: _choice(
      'lancamentos',
      'situacao',
      r['situacao'],
      EntryStatus.values,
    ),
    day: day == null ? null : month.clampDay(day),
    note: r['observacao'] as String?,
  );
}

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

Iterable<String> _choices(String section, String field) => backupSections
    .firstWhere((s) => s.key == section)
    .fields
    .firstWhere((f) => f.key == field)
    .choices
    .keys;

/// As opções do arquivo seguem a ordem do enum do domínio.
String _choiceText(String section, String field, Enum value) =>
    _choices(section, field).elementAt(value.index);

T _choice<T extends Enum>(
  String section,
  String field,
  Object? text,
  List<T> values,
) => values[_choices(section, field).toList().indexOf('$text')];
