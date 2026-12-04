// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ReportsTable extends Reports with TableInfo<$ReportsTable, ReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReportRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $ReportsTable createAlias(String alias) {
    return $ReportsTable(attachedDatabase, alias);
  }
}

class ReportRow extends DataClass implements Insertable<ReportRow> {
  final int id;
  final String name;

  /// Só um relatório fica ativo por vez.
  final bool isActive;
  const ReportRow({
    required this.id,
    required this.name,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  ReportsCompanion toCompanion(bool nullToAbsent) {
    return ReportsCompanion(
      id: Value(id),
      name: Value(name),
      isActive: Value(isActive),
    );
  }

  factory ReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReportRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  ReportRow copyWith({int? id, String? name, bool? isActive}) => ReportRow(
    id: id ?? this.id,
    name: name ?? this.name,
    isActive: isActive ?? this.isActive,
  );
  ReportRow copyWithCompanion(ReportsCompanion data) {
    return ReportRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReportRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReportRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.isActive == this.isActive);
}

class ReportsCompanion extends UpdateCompanion<ReportRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<bool> isActive;
  const ReportsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  ReportsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.isActive = const Value.absent(),
  }) : name = Value(name);
  static Insertable<ReportRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isActive != null) 'is_active': isActive,
    });
  }

  ReportsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<bool>? isActive,
  }) {
    return ReportsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReportsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $RecurringItemsTable extends RecurringItems
    with TableInfo<$RecurringItemsTable, RecurringItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<FlowKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FlowKind>($RecurringItemsTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidWithCardIdMeta = const VerificationMeta(
    'paidWithCardId',
  );
  @override
  late final GeneratedColumn<int> paidWithCardId = GeneratedColumn<int>(
    'paid_with_card_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestmentMoveMeta = const VerificationMeta(
    'isInvestmentMove',
  );
  @override
  late final GeneratedColumn<bool> isInvestmentMove = GeneratedColumn<bool>(
    'is_investment_move',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment_move" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    kind,
    name,
    amountCents,
    day,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('paid_with_card_id')) {
      context.handle(
        _paidWithCardIdMeta,
        paidWithCardId.isAcceptableOrUnknown(
          data['paid_with_card_id']!,
          _paidWithCardIdMeta,
        ),
      );
    }
    if (data.containsKey('is_investment_move')) {
      context.handle(
        _isInvestmentMoveMeta,
        isInvestmentMove.isAcceptableOrUnknown(
          data['is_investment_move']!,
          _isInvestmentMoveMeta,
        ),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      kind: $RecurringItemsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      paidWithCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid_with_card_id'],
      ),
      isInvestmentMove: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment_move'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $RecurringItemsTable createAlias(String alias) {
    return $RecurringItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FlowKind, String, String> $converterkind =
      const EnumNameConverter<FlowKind>(FlowKind.values);
}

class RecurringItemRow extends DataClass
    implements Insertable<RecurringItemRow> {
  final int id;
  final int reportId;
  final FlowKind kind;
  final String name;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final int? validFrom;
  final int? validTo;
  final int sortOrder;
  const RecurringItemRow({
    required this.id,
    required this.reportId,
    required this.kind,
    required this.name,
    required this.amountCents,
    this.day,
    this.paidWithCardId,
    required this.isInvestmentMove,
    this.validFrom,
    this.validTo,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<int>(reportId);
    {
      map['kind'] = Variable<String>(
        $RecurringItemsTable.$converterkind.toSql(kind),
      );
    }
    map['name'] = Variable<String>(name);
    map['amount_cents'] = Variable<int>(amountCents);
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    if (!nullToAbsent || paidWithCardId != null) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId);
    }
    map['is_investment_move'] = Variable<bool>(isInvestmentMove);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  RecurringItemsCompanion toCompanion(bool nullToAbsent) {
    return RecurringItemsCompanion(
      id: Value(id),
      reportId: Value(reportId),
      kind: Value(kind),
      name: Value(name),
      amountCents: Value(amountCents),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      paidWithCardId: paidWithCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(paidWithCardId),
      isInvestmentMove: Value(isInvestmentMove),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
      sortOrder: Value(sortOrder),
    );
  }

  factory RecurringItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringItemRow(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<int>(json['reportId']),
      kind: $RecurringItemsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      name: serializer.fromJson<String>(json['name']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      day: serializer.fromJson<int?>(json['day']),
      paidWithCardId: serializer.fromJson<int?>(json['paidWithCardId']),
      isInvestmentMove: serializer.fromJson<bool>(json['isInvestmentMove']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<int>(reportId),
      'kind': serializer.toJson<String>(
        $RecurringItemsTable.$converterkind.toJson(kind),
      ),
      'name': serializer.toJson<String>(name),
      'amountCents': serializer.toJson<int>(amountCents),
      'day': serializer.toJson<int?>(day),
      'paidWithCardId': serializer.toJson<int?>(paidWithCardId),
      'isInvestmentMove': serializer.toJson<bool>(isInvestmentMove),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  RecurringItemRow copyWith({
    int? id,
    int? reportId,
    FlowKind? kind,
    String? name,
    int? amountCents,
    Value<int?> day = const Value.absent(),
    Value<int?> paidWithCardId = const Value.absent(),
    bool? isInvestmentMove,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
    int? sortOrder,
  }) => RecurringItemRow(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    amountCents: amountCents ?? this.amountCents,
    day: day.present ? day.value : this.day,
    paidWithCardId: paidWithCardId.present
        ? paidWithCardId.value
        : this.paidWithCardId,
    isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  RecurringItemRow copyWithCompanion(RecurringItemsCompanion data) {
    return RecurringItemRow(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      day: data.day.present ? data.day.value : this.day,
      paidWithCardId: data.paidWithCardId.present
          ? data.paidWithCardId.value
          : this.paidWithCardId,
      isInvestmentMove: data.isInvestmentMove.present
          ? data.isInvestmentMove.value
          : this.isInvestmentMove,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringItemRow(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('day: $day, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reportId,
    kind,
    name,
    amountCents,
    day,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringItemRow &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.amountCents == this.amountCents &&
          other.day == this.day &&
          other.paidWithCardId == this.paidWithCardId &&
          other.isInvestmentMove == this.isInvestmentMove &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo &&
          other.sortOrder == this.sortOrder);
}

class RecurringItemsCompanion extends UpdateCompanion<RecurringItemRow> {
  final Value<int> id;
  final Value<int> reportId;
  final Value<FlowKind> kind;
  final Value<String> name;
  final Value<int> amountCents;
  final Value<int?> day;
  final Value<int?> paidWithCardId;
  final Value<bool> isInvestmentMove;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  final Value<int> sortOrder;
  const RecurringItemsCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.day = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  RecurringItemsCompanion.insert({
    this.id = const Value.absent(),
    required int reportId,
    required FlowKind kind,
    required String name,
    required int amountCents,
    this.day = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : reportId = Value(reportId),
       kind = Value(kind),
       name = Value(name),
       amountCents = Value(amountCents);
  static Insertable<RecurringItemRow> custom({
    Expression<int>? id,
    Expression<int>? reportId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<int>? amountCents,
    Expression<int>? day,
    Expression<int>? paidWithCardId,
    Expression<bool>? isInvestmentMove,
    Expression<int>? validFrom,
    Expression<int>? validTo,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (amountCents != null) 'amount_cents': amountCents,
      if (day != null) 'day': day,
      if (paidWithCardId != null) 'paid_with_card_id': paidWithCardId,
      if (isInvestmentMove != null) 'is_investment_move': isInvestmentMove,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  RecurringItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? reportId,
    Value<FlowKind>? kind,
    Value<String>? name,
    Value<int>? amountCents,
    Value<int?>? day,
    Value<int?>? paidWithCardId,
    Value<bool>? isInvestmentMove,
    Value<int?>? validFrom,
    Value<int?>? validTo,
    Value<int>? sortOrder,
  }) {
    return RecurringItemsCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      day: day ?? this.day,
      paidWithCardId: paidWithCardId ?? this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $RecurringItemsTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (paidWithCardId.present) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId.value);
    }
    if (isInvestmentMove.present) {
      map['is_investment_move'] = Variable<bool>(isInvestmentMove.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringItemsCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('day: $day, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $RecurringVersionsTable extends RecurringVersions
    with TableInfo<$RecurringVersionsTable, RecurringVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES recurring_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidWithCardIdMeta = const VerificationMeta(
    'paidWithCardId',
  );
  @override
  late final GeneratedColumn<int> paidWithCardId = GeneratedColumn<int>(
    'paid_with_card_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestmentMoveMeta = const VerificationMeta(
    'isInvestmentMove',
  );
  @override
  late final GeneratedColumn<bool> isInvestmentMove = GeneratedColumn<bool>(
    'is_investment_move',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment_move" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    name,
    amountCents,
    day,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('paid_with_card_id')) {
      context.handle(
        _paidWithCardIdMeta,
        paidWithCardId.isAcceptableOrUnknown(
          data['paid_with_card_id']!,
          _paidWithCardIdMeta,
        ),
      );
    }
    if (data.containsKey('is_investment_move')) {
      context.handle(
        _isInvestmentMoveMeta,
        isInvestmentMove.isAcceptableOrUnknown(
          data['is_investment_move']!,
          _isInvestmentMoveMeta,
        ),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringVersionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      paidWithCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid_with_card_id'],
      ),
      isInvestmentMove: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment_move'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
    );
  }

  @override
  $RecurringVersionsTable createAlias(String alias) {
    return $RecurringVersionsTable(attachedDatabase, alias);
  }
}

class RecurringVersionRow extends DataClass
    implements Insertable<RecurringVersionRow> {
  final int id;
  final int itemId;
  final String name;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final int? validFrom;
  final int? validTo;
  const RecurringVersionRow({
    required this.id,
    required this.itemId,
    required this.name,
    required this.amountCents,
    this.day,
    this.paidWithCardId,
    required this.isInvestmentMove,
    this.validFrom,
    this.validTo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_id'] = Variable<int>(itemId);
    map['name'] = Variable<String>(name);
    map['amount_cents'] = Variable<int>(amountCents);
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    if (!nullToAbsent || paidWithCardId != null) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId);
    }
    map['is_investment_move'] = Variable<bool>(isInvestmentMove);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    return map;
  }

  RecurringVersionsCompanion toCompanion(bool nullToAbsent) {
    return RecurringVersionsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      name: Value(name),
      amountCents: Value(amountCents),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      paidWithCardId: paidWithCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(paidWithCardId),
      isInvestmentMove: Value(isInvestmentMove),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
    );
  }

  factory RecurringVersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringVersionRow(
      id: serializer.fromJson<int>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      name: serializer.fromJson<String>(json['name']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      day: serializer.fromJson<int?>(json['day']),
      paidWithCardId: serializer.fromJson<int?>(json['paidWithCardId']),
      isInvestmentMove: serializer.fromJson<bool>(json['isInvestmentMove']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'itemId': serializer.toJson<int>(itemId),
      'name': serializer.toJson<String>(name),
      'amountCents': serializer.toJson<int>(amountCents),
      'day': serializer.toJson<int?>(day),
      'paidWithCardId': serializer.toJson<int?>(paidWithCardId),
      'isInvestmentMove': serializer.toJson<bool>(isInvestmentMove),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
    };
  }

  RecurringVersionRow copyWith({
    int? id,
    int? itemId,
    String? name,
    int? amountCents,
    Value<int?> day = const Value.absent(),
    Value<int?> paidWithCardId = const Value.absent(),
    bool? isInvestmentMove,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
  }) => RecurringVersionRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    name: name ?? this.name,
    amountCents: amountCents ?? this.amountCents,
    day: day.present ? day.value : this.day,
    paidWithCardId: paidWithCardId.present
        ? paidWithCardId.value
        : this.paidWithCardId,
    isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
  );
  RecurringVersionRow copyWithCompanion(RecurringVersionsCompanion data) {
    return RecurringVersionRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      name: data.name.present ? data.name.value : this.name,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      day: data.day.present ? data.day.value : this.day,
      paidWithCardId: data.paidWithCardId.present
          ? data.paidWithCardId.value
          : this.paidWithCardId,
      isInvestmentMove: data.isInvestmentMove.present
          ? data.isInvestmentMove.value
          : this.isInvestmentMove,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringVersionRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('day: $day, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    name,
    amountCents,
    day,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringVersionRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.name == this.name &&
          other.amountCents == this.amountCents &&
          other.day == this.day &&
          other.paidWithCardId == this.paidWithCardId &&
          other.isInvestmentMove == this.isInvestmentMove &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo);
}

class RecurringVersionsCompanion extends UpdateCompanion<RecurringVersionRow> {
  final Value<int> id;
  final Value<int> itemId;
  final Value<String> name;
  final Value<int> amountCents;
  final Value<int?> day;
  final Value<int?> paidWithCardId;
  final Value<bool> isInvestmentMove;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  const RecurringVersionsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.name = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.day = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  });
  RecurringVersionsCompanion.insert({
    this.id = const Value.absent(),
    required int itemId,
    required String name,
    required int amountCents,
    this.day = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  }) : itemId = Value(itemId),
       name = Value(name),
       amountCents = Value(amountCents);
  static Insertable<RecurringVersionRow> custom({
    Expression<int>? id,
    Expression<int>? itemId,
    Expression<String>? name,
    Expression<int>? amountCents,
    Expression<int>? day,
    Expression<int>? paidWithCardId,
    Expression<bool>? isInvestmentMove,
    Expression<int>? validFrom,
    Expression<int>? validTo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (name != null) 'name': name,
      if (amountCents != null) 'amount_cents': amountCents,
      if (day != null) 'day': day,
      if (paidWithCardId != null) 'paid_with_card_id': paidWithCardId,
      if (isInvestmentMove != null) 'is_investment_move': isInvestmentMove,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
    });
  }

  RecurringVersionsCompanion copyWith({
    Value<int>? id,
    Value<int>? itemId,
    Value<String>? name,
    Value<int>? amountCents,
    Value<int?>? day,
    Value<int?>? paidWithCardId,
    Value<bool>? isInvestmentMove,
    Value<int?>? validFrom,
    Value<int?>? validTo,
  }) {
    return RecurringVersionsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      day: day ?? this.day,
      paidWithCardId: paidWithCardId ?? this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (paidWithCardId.present) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId.value);
    }
    if (isInvestmentMove.present) {
      map['is_investment_move'] = Variable<bool>(isInvestmentMove.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringVersionsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('name: $name, ')
          ..write('amountCents: $amountCents, ')
          ..write('day: $day, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }
}

class $AnnualItemsTable extends AnnualItems
    with TableInfo<$AnnualItemsTable, AnnualItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnualItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<FlowKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FlowKind>($AnnualItemsTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthOfYearMeta = const VerificationMeta(
    'monthOfYear',
  );
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
    'month_of_year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paidWithCardIdMeta = const VerificationMeta(
    'paidWithCardId',
  );
  @override
  late final GeneratedColumn<int> paidWithCardId = GeneratedColumn<int>(
    'paid_with_card_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestmentMoveMeta = const VerificationMeta(
    'isInvestmentMove',
  );
  @override
  late final GeneratedColumn<bool> isInvestmentMove = GeneratedColumn<bool>(
    'is_investment_move',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment_move" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    kind,
    name,
    monthOfYear,
    day,
    amountCents,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'annual_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnnualItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
        _monthOfYearMeta,
        monthOfYear.isAcceptableOrUnknown(
          data['month_of_year']!,
          _monthOfYearMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthOfYearMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('paid_with_card_id')) {
      context.handle(
        _paidWithCardIdMeta,
        paidWithCardId.isAcceptableOrUnknown(
          data['paid_with_card_id']!,
          _paidWithCardIdMeta,
        ),
      );
    }
    if (data.containsKey('is_investment_move')) {
      context.handle(
        _isInvestmentMoveMeta,
        isInvestmentMove.isAcceptableOrUnknown(
          data['is_investment_move']!,
          _isInvestmentMoveMeta,
        ),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnnualItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnnualItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      kind: $AnnualItemsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      monthOfYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_of_year'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      paidWithCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid_with_card_id'],
      ),
      isInvestmentMove: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment_move'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
    );
  }

  @override
  $AnnualItemsTable createAlias(String alias) {
    return $AnnualItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FlowKind, String, String> $converterkind =
      const EnumNameConverter<FlowKind>(FlowKind.values);
}

class AnnualItemRow extends DataClass implements Insertable<AnnualItemRow> {
  final int id;
  final int reportId;
  final FlowKind kind;
  final String name;
  final int monthOfYear;
  final int? day;
  final int amountCents;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final int? validFrom;
  final int? validTo;
  const AnnualItemRow({
    required this.id,
    required this.reportId,
    required this.kind,
    required this.name,
    required this.monthOfYear,
    this.day,
    required this.amountCents,
    this.paidWithCardId,
    required this.isInvestmentMove,
    this.validFrom,
    this.validTo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<int>(reportId);
    {
      map['kind'] = Variable<String>(
        $AnnualItemsTable.$converterkind.toSql(kind),
      );
    }
    map['name'] = Variable<String>(name);
    map['month_of_year'] = Variable<int>(monthOfYear);
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    map['amount_cents'] = Variable<int>(amountCents);
    if (!nullToAbsent || paidWithCardId != null) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId);
    }
    map['is_investment_move'] = Variable<bool>(isInvestmentMove);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    return map;
  }

  AnnualItemsCompanion toCompanion(bool nullToAbsent) {
    return AnnualItemsCompanion(
      id: Value(id),
      reportId: Value(reportId),
      kind: Value(kind),
      name: Value(name),
      monthOfYear: Value(monthOfYear),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      amountCents: Value(amountCents),
      paidWithCardId: paidWithCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(paidWithCardId),
      isInvestmentMove: Value(isInvestmentMove),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
    );
  }

  factory AnnualItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnnualItemRow(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<int>(json['reportId']),
      kind: $AnnualItemsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      name: serializer.fromJson<String>(json['name']),
      monthOfYear: serializer.fromJson<int>(json['monthOfYear']),
      day: serializer.fromJson<int?>(json['day']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      paidWithCardId: serializer.fromJson<int?>(json['paidWithCardId']),
      isInvestmentMove: serializer.fromJson<bool>(json['isInvestmentMove']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<int>(reportId),
      'kind': serializer.toJson<String>(
        $AnnualItemsTable.$converterkind.toJson(kind),
      ),
      'name': serializer.toJson<String>(name),
      'monthOfYear': serializer.toJson<int>(monthOfYear),
      'day': serializer.toJson<int?>(day),
      'amountCents': serializer.toJson<int>(amountCents),
      'paidWithCardId': serializer.toJson<int?>(paidWithCardId),
      'isInvestmentMove': serializer.toJson<bool>(isInvestmentMove),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
    };
  }

  AnnualItemRow copyWith({
    int? id,
    int? reportId,
    FlowKind? kind,
    String? name,
    int? monthOfYear,
    Value<int?> day = const Value.absent(),
    int? amountCents,
    Value<int?> paidWithCardId = const Value.absent(),
    bool? isInvestmentMove,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
  }) => AnnualItemRow(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    monthOfYear: monthOfYear ?? this.monthOfYear,
    day: day.present ? day.value : this.day,
    amountCents: amountCents ?? this.amountCents,
    paidWithCardId: paidWithCardId.present
        ? paidWithCardId.value
        : this.paidWithCardId,
    isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
  );
  AnnualItemRow copyWithCompanion(AnnualItemsCompanion data) {
    return AnnualItemRow(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      monthOfYear: data.monthOfYear.present
          ? data.monthOfYear.value
          : this.monthOfYear,
      day: data.day.present ? data.day.value : this.day,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      paidWithCardId: data.paidWithCardId.present
          ? data.paidWithCardId.value
          : this.paidWithCardId,
      isInvestmentMove: data.isInvestmentMove.present
          ? data.isInvestmentMove.value
          : this.isInvestmentMove,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnnualItemRow(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reportId,
    kind,
    name,
    monthOfYear,
    day,
    amountCents,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnnualItemRow &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.monthOfYear == this.monthOfYear &&
          other.day == this.day &&
          other.amountCents == this.amountCents &&
          other.paidWithCardId == this.paidWithCardId &&
          other.isInvestmentMove == this.isInvestmentMove &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo);
}

class AnnualItemsCompanion extends UpdateCompanion<AnnualItemRow> {
  final Value<int> id;
  final Value<int> reportId;
  final Value<FlowKind> kind;
  final Value<String> name;
  final Value<int> monthOfYear;
  final Value<int?> day;
  final Value<int> amountCents;
  final Value<int?> paidWithCardId;
  final Value<bool> isInvestmentMove;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  const AnnualItemsCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.day = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  });
  AnnualItemsCompanion.insert({
    this.id = const Value.absent(),
    required int reportId,
    required FlowKind kind,
    required String name,
    required int monthOfYear,
    this.day = const Value.absent(),
    required int amountCents,
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  }) : reportId = Value(reportId),
       kind = Value(kind),
       name = Value(name),
       monthOfYear = Value(monthOfYear),
       amountCents = Value(amountCents);
  static Insertable<AnnualItemRow> custom({
    Expression<int>? id,
    Expression<int>? reportId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<int>? monthOfYear,
    Expression<int>? day,
    Expression<int>? amountCents,
    Expression<int>? paidWithCardId,
    Expression<bool>? isInvestmentMove,
    Expression<int>? validFrom,
    Expression<int>? validTo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (day != null) 'day': day,
      if (amountCents != null) 'amount_cents': amountCents,
      if (paidWithCardId != null) 'paid_with_card_id': paidWithCardId,
      if (isInvestmentMove != null) 'is_investment_move': isInvestmentMove,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
    });
  }

  AnnualItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? reportId,
    Value<FlowKind>? kind,
    Value<String>? name,
    Value<int>? monthOfYear,
    Value<int?>? day,
    Value<int>? amountCents,
    Value<int?>? paidWithCardId,
    Value<bool>? isInvestmentMove,
    Value<int?>? validFrom,
    Value<int?>? validTo,
  }) {
    return AnnualItemsCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      day: day ?? this.day,
      amountCents: amountCents ?? this.amountCents,
      paidWithCardId: paidWithCardId ?? this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AnnualItemsTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (paidWithCardId.present) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId.value);
    }
    if (isInvestmentMove.present) {
      map['is_investment_move'] = Variable<bool>(isInvestmentMove.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnualItemsCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }
}

class $AnnualVersionsTable extends AnnualVersions
    with TableInfo<$AnnualVersionsTable, AnnualVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnnualVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES annual_items (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<FlowKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FlowKind>($AnnualVersionsTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthOfYearMeta = const VerificationMeta(
    'monthOfYear',
  );
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
    'month_of_year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paidWithCardIdMeta = const VerificationMeta(
    'paidWithCardId',
  );
  @override
  late final GeneratedColumn<int> paidWithCardId = GeneratedColumn<int>(
    'paid_with_card_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestmentMoveMeta = const VerificationMeta(
    'isInvestmentMove',
  );
  @override
  late final GeneratedColumn<bool> isInvestmentMove = GeneratedColumn<bool>(
    'is_investment_move',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment_move" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    kind,
    name,
    monthOfYear,
    day,
    amountCents,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'annual_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnnualVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
        _monthOfYearMeta,
        monthOfYear.isAcceptableOrUnknown(
          data['month_of_year']!,
          _monthOfYearMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_monthOfYearMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('paid_with_card_id')) {
      context.handle(
        _paidWithCardIdMeta,
        paidWithCardId.isAcceptableOrUnknown(
          data['paid_with_card_id']!,
          _paidWithCardIdMeta,
        ),
      );
    }
    if (data.containsKey('is_investment_move')) {
      context.handle(
        _isInvestmentMoveMeta,
        isInvestmentMove.isAcceptableOrUnknown(
          data['is_investment_move']!,
          _isInvestmentMoveMeta,
        ),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnnualVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnnualVersionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}item_id'],
      )!,
      kind: $AnnualVersionsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      monthOfYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_of_year'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      paidWithCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid_with_card_id'],
      ),
      isInvestmentMove: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment_move'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
    );
  }

  @override
  $AnnualVersionsTable createAlias(String alias) {
    return $AnnualVersionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FlowKind, String, String> $converterkind =
      const EnumNameConverter<FlowKind>(FlowKind.values);
}

class AnnualVersionRow extends DataClass
    implements Insertable<AnnualVersionRow> {
  final int id;
  final int itemId;
  final FlowKind kind;
  final String name;
  final int monthOfYear;
  final int? day;
  final int amountCents;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final int? validFrom;
  final int? validTo;
  const AnnualVersionRow({
    required this.id,
    required this.itemId,
    required this.kind,
    required this.name,
    required this.monthOfYear,
    this.day,
    required this.amountCents,
    this.paidWithCardId,
    required this.isInvestmentMove,
    this.validFrom,
    this.validTo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_id'] = Variable<int>(itemId);
    {
      map['kind'] = Variable<String>(
        $AnnualVersionsTable.$converterkind.toSql(kind),
      );
    }
    map['name'] = Variable<String>(name);
    map['month_of_year'] = Variable<int>(monthOfYear);
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    map['amount_cents'] = Variable<int>(amountCents);
    if (!nullToAbsent || paidWithCardId != null) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId);
    }
    map['is_investment_move'] = Variable<bool>(isInvestmentMove);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    return map;
  }

  AnnualVersionsCompanion toCompanion(bool nullToAbsent) {
    return AnnualVersionsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      kind: Value(kind),
      name: Value(name),
      monthOfYear: Value(monthOfYear),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      amountCents: Value(amountCents),
      paidWithCardId: paidWithCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(paidWithCardId),
      isInvestmentMove: Value(isInvestmentMove),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
    );
  }

  factory AnnualVersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnnualVersionRow(
      id: serializer.fromJson<int>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      kind: $AnnualVersionsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      name: serializer.fromJson<String>(json['name']),
      monthOfYear: serializer.fromJson<int>(json['monthOfYear']),
      day: serializer.fromJson<int?>(json['day']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      paidWithCardId: serializer.fromJson<int?>(json['paidWithCardId']),
      isInvestmentMove: serializer.fromJson<bool>(json['isInvestmentMove']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'itemId': serializer.toJson<int>(itemId),
      'kind': serializer.toJson<String>(
        $AnnualVersionsTable.$converterkind.toJson(kind),
      ),
      'name': serializer.toJson<String>(name),
      'monthOfYear': serializer.toJson<int>(monthOfYear),
      'day': serializer.toJson<int?>(day),
      'amountCents': serializer.toJson<int>(amountCents),
      'paidWithCardId': serializer.toJson<int?>(paidWithCardId),
      'isInvestmentMove': serializer.toJson<bool>(isInvestmentMove),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
    };
  }

  AnnualVersionRow copyWith({
    int? id,
    int? itemId,
    FlowKind? kind,
    String? name,
    int? monthOfYear,
    Value<int?> day = const Value.absent(),
    int? amountCents,
    Value<int?> paidWithCardId = const Value.absent(),
    bool? isInvestmentMove,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
  }) => AnnualVersionRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    monthOfYear: monthOfYear ?? this.monthOfYear,
    day: day.present ? day.value : this.day,
    amountCents: amountCents ?? this.amountCents,
    paidWithCardId: paidWithCardId.present
        ? paidWithCardId.value
        : this.paidWithCardId,
    isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
  );
  AnnualVersionRow copyWithCompanion(AnnualVersionsCompanion data) {
    return AnnualVersionRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      monthOfYear: data.monthOfYear.present
          ? data.monthOfYear.value
          : this.monthOfYear,
      day: data.day.present ? data.day.value : this.day,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      paidWithCardId: data.paidWithCardId.present
          ? data.paidWithCardId.value
          : this.paidWithCardId,
      isInvestmentMove: data.isInvestmentMove.present
          ? data.isInvestmentMove.value
          : this.isInvestmentMove,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnnualVersionRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    kind,
    name,
    monthOfYear,
    day,
    amountCents,
    paidWithCardId,
    isInvestmentMove,
    validFrom,
    validTo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnnualVersionRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.monthOfYear == this.monthOfYear &&
          other.day == this.day &&
          other.amountCents == this.amountCents &&
          other.paidWithCardId == this.paidWithCardId &&
          other.isInvestmentMove == this.isInvestmentMove &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo);
}

class AnnualVersionsCompanion extends UpdateCompanion<AnnualVersionRow> {
  final Value<int> id;
  final Value<int> itemId;
  final Value<FlowKind> kind;
  final Value<String> name;
  final Value<int> monthOfYear;
  final Value<int?> day;
  final Value<int> amountCents;
  final Value<int?> paidWithCardId;
  final Value<bool> isInvestmentMove;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  const AnnualVersionsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.day = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  });
  AnnualVersionsCompanion.insert({
    this.id = const Value.absent(),
    required int itemId,
    required FlowKind kind,
    required String name,
    required int monthOfYear,
    this.day = const Value.absent(),
    required int amountCents,
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  }) : itemId = Value(itemId),
       kind = Value(kind),
       name = Value(name),
       monthOfYear = Value(monthOfYear),
       amountCents = Value(amountCents);
  static Insertable<AnnualVersionRow> custom({
    Expression<int>? id,
    Expression<int>? itemId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<int>? monthOfYear,
    Expression<int>? day,
    Expression<int>? amountCents,
    Expression<int>? paidWithCardId,
    Expression<bool>? isInvestmentMove,
    Expression<int>? validFrom,
    Expression<int>? validTo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (day != null) 'day': day,
      if (amountCents != null) 'amount_cents': amountCents,
      if (paidWithCardId != null) 'paid_with_card_id': paidWithCardId,
      if (isInvestmentMove != null) 'is_investment_move': isInvestmentMove,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
    });
  }

  AnnualVersionsCompanion copyWith({
    Value<int>? id,
    Value<int>? itemId,
    Value<FlowKind>? kind,
    Value<String>? name,
    Value<int>? monthOfYear,
    Value<int?>? day,
    Value<int>? amountCents,
    Value<int?>? paidWithCardId,
    Value<bool>? isInvestmentMove,
    Value<int?>? validFrom,
    Value<int?>? validTo,
  }) {
    return AnnualVersionsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      day: day ?? this.day,
      amountCents: amountCents ?? this.amountCents,
      paidWithCardId: paidWithCardId ?? this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AnnualVersionsTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (paidWithCardId.present) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId.value);
    }
    if (isInvestmentMove.present) {
      map['is_investment_move'] = Variable<bool>(isInvestmentMove.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnnualVersionsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }
}

class $CardsTable extends Cards with TableInfo<$CardsTable, CardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastDigitsMeta = const VerificationMeta(
    'lastDigits',
  );
  @override
  late final GeneratedColumn<String> lastDigits = GeneratedColumn<String>(
    'last_digits',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 4),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalCentsMeta = const VerificationMeta(
    'goalCents',
  );
  @override
  late final GeneratedColumn<int> goalCents = GeneratedColumn<int>(
    'goal_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentDayMeta = const VerificationMeta(
    'paymentDay',
  );
  @override
  late final GeneratedColumn<int> paymentDay = GeneratedColumn<int>(
    'payment_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => 1,
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    nickname,
    lastDigits,
    goalCents,
    paymentDay,
    validFrom,
    validTo,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<CardRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    } else if (isInserting) {
      context.missing(_nicknameMeta);
    }
    if (data.containsKey('last_digits')) {
      context.handle(
        _lastDigitsMeta,
        lastDigits.isAcceptableOrUnknown(data['last_digits']!, _lastDigitsMeta),
      );
    }
    if (data.containsKey('goal_cents')) {
      context.handle(
        _goalCentsMeta,
        goalCents.isAcceptableOrUnknown(data['goal_cents']!, _goalCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_goalCentsMeta);
    }
    if (data.containsKey('payment_day')) {
      context.handle(
        _paymentDayMeta,
        paymentDay.isAcceptableOrUnknown(data['payment_day']!, _paymentDayMeta),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      lastDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_digits'],
      ),
      goalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_cents'],
      )!,
      paymentDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_day'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CardsTable createAlias(String alias) {
    return $CardsTable(attachedDatabase, alias);
  }
}

class CardRow extends DataClass implements Insertable<CardRow> {
  final int id;
  final int reportId;
  final String nickname;
  final String? lastDigits;
  final int goalCents;

  /// Sem uso desde a 0.7.4: o dia do pagamento não entra em nada.
  final int paymentDay;
  final int? validFrom;
  final int? validTo;
  final int sortOrder;
  const CardRow({
    required this.id,
    required this.reportId,
    required this.nickname,
    this.lastDigits,
    required this.goalCents,
    required this.paymentDay,
    this.validFrom,
    this.validTo,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<int>(reportId);
    map['nickname'] = Variable<String>(nickname);
    if (!nullToAbsent || lastDigits != null) {
      map['last_digits'] = Variable<String>(lastDigits);
    }
    map['goal_cents'] = Variable<int>(goalCents);
    map['payment_day'] = Variable<int>(paymentDay);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CardsCompanion toCompanion(bool nullToAbsent) {
    return CardsCompanion(
      id: Value(id),
      reportId: Value(reportId),
      nickname: Value(nickname),
      lastDigits: lastDigits == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDigits),
      goalCents: Value(goalCents),
      paymentDay: Value(paymentDay),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
      sortOrder: Value(sortOrder),
    );
  }

  factory CardRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardRow(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<int>(json['reportId']),
      nickname: serializer.fromJson<String>(json['nickname']),
      lastDigits: serializer.fromJson<String?>(json['lastDigits']),
      goalCents: serializer.fromJson<int>(json['goalCents']),
      paymentDay: serializer.fromJson<int>(json['paymentDay']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<int>(reportId),
      'nickname': serializer.toJson<String>(nickname),
      'lastDigits': serializer.toJson<String?>(lastDigits),
      'goalCents': serializer.toJson<int>(goalCents),
      'paymentDay': serializer.toJson<int>(paymentDay),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  CardRow copyWith({
    int? id,
    int? reportId,
    String? nickname,
    Value<String?> lastDigits = const Value.absent(),
    int? goalCents,
    int? paymentDay,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
    int? sortOrder,
  }) => CardRow(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    nickname: nickname ?? this.nickname,
    lastDigits: lastDigits.present ? lastDigits.value : this.lastDigits,
    goalCents: goalCents ?? this.goalCents,
    paymentDay: paymentDay ?? this.paymentDay,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  CardRow copyWithCompanion(CardsCompanion data) {
    return CardRow(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      lastDigits: data.lastDigits.present
          ? data.lastDigits.value
          : this.lastDigits,
      goalCents: data.goalCents.present ? data.goalCents.value : this.goalCents,
      paymentDay: data.paymentDay.present
          ? data.paymentDay.value
          : this.paymentDay,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardRow(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('nickname: $nickname, ')
          ..write('lastDigits: $lastDigits, ')
          ..write('goalCents: $goalCents, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reportId,
    nickname,
    lastDigits,
    goalCents,
    paymentDay,
    validFrom,
    validTo,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardRow &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.nickname == this.nickname &&
          other.lastDigits == this.lastDigits &&
          other.goalCents == this.goalCents &&
          other.paymentDay == this.paymentDay &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo &&
          other.sortOrder == this.sortOrder);
}

class CardsCompanion extends UpdateCompanion<CardRow> {
  final Value<int> id;
  final Value<int> reportId;
  final Value<String> nickname;
  final Value<String?> lastDigits;
  final Value<int> goalCents;
  final Value<int> paymentDay;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  final Value<int> sortOrder;
  const CardsCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.nickname = const Value.absent(),
    this.lastDigits = const Value.absent(),
    this.goalCents = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  CardsCompanion.insert({
    this.id = const Value.absent(),
    required int reportId,
    required String nickname,
    this.lastDigits = const Value.absent(),
    required int goalCents,
    this.paymentDay = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.sortOrder = const Value.absent(),
  }) : reportId = Value(reportId),
       nickname = Value(nickname),
       goalCents = Value(goalCents);
  static Insertable<CardRow> custom({
    Expression<int>? id,
    Expression<int>? reportId,
    Expression<String>? nickname,
    Expression<String>? lastDigits,
    Expression<int>? goalCents,
    Expression<int>? paymentDay,
    Expression<int>? validFrom,
    Expression<int>? validTo,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (nickname != null) 'nickname': nickname,
      if (lastDigits != null) 'last_digits': lastDigits,
      if (goalCents != null) 'goal_cents': goalCents,
      if (paymentDay != null) 'payment_day': paymentDay,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  CardsCompanion copyWith({
    Value<int>? id,
    Value<int>? reportId,
    Value<String>? nickname,
    Value<String?>? lastDigits,
    Value<int>? goalCents,
    Value<int>? paymentDay,
    Value<int?>? validFrom,
    Value<int?>? validTo,
    Value<int>? sortOrder,
  }) {
    return CardsCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      nickname: nickname ?? this.nickname,
      lastDigits: lastDigits ?? this.lastDigits,
      goalCents: goalCents ?? this.goalCents,
      paymentDay: paymentDay ?? this.paymentDay,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (lastDigits.present) {
      map['last_digits'] = Variable<String>(lastDigits.value);
    }
    if (goalCents.present) {
      map['goal_cents'] = Variable<int>(goalCents.value);
    }
    if (paymentDay.present) {
      map['payment_day'] = Variable<int>(paymentDay.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('nickname: $nickname, ')
          ..write('lastDigits: $lastDigits, ')
          ..write('goalCents: $goalCents, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $CardVersionsTable extends CardVersions
    with TableInfo<$CardVersionsTable, CardVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<int> cardId = GeneratedColumn<int>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastDigitsMeta = const VerificationMeta(
    'lastDigits',
  );
  @override
  late final GeneratedColumn<String> lastDigits = GeneratedColumn<String>(
    'last_digits',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 4),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalCentsMeta = const VerificationMeta(
    'goalCents',
  );
  @override
  late final GeneratedColumn<int> goalCents = GeneratedColumn<int>(
    'goal_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentDayMeta = const VerificationMeta(
    'paymentDay',
  );
  @override
  late final GeneratedColumn<int> paymentDay = GeneratedColumn<int>(
    'payment_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => 1,
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  @override
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  @override
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    nickname,
    lastDigits,
    goalCents,
    paymentDay,
    validFrom,
    validTo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'card_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CardVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    } else if (isInserting) {
      context.missing(_nicknameMeta);
    }
    if (data.containsKey('last_digits')) {
      context.handle(
        _lastDigitsMeta,
        lastDigits.isAcceptableOrUnknown(data['last_digits']!, _lastDigitsMeta),
      );
    }
    if (data.containsKey('goal_cents')) {
      context.handle(
        _goalCentsMeta,
        goalCents.isAcceptableOrUnknown(data['goal_cents']!, _goalCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_goalCentsMeta);
    }
    if (data.containsKey('payment_day')) {
      context.handle(
        _paymentDayMeta,
        paymentDay.isAcceptableOrUnknown(data['payment_day']!, _paymentDayMeta),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CardVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardVersionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_id'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      lastDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_digits'],
      ),
      goalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_cents'],
      )!,
      paymentDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}payment_day'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      ),
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
    );
  }

  @override
  $CardVersionsTable createAlias(String alias) {
    return $CardVersionsTable(attachedDatabase, alias);
  }
}

class CardVersionRow extends DataClass implements Insertable<CardVersionRow> {
  final int id;
  final int cardId;
  final String nickname;
  final String? lastDigits;
  final int goalCents;

  /// Sem uso desde a 0.7.4: o dia do pagamento não entra em nada.
  final int paymentDay;
  final int? validFrom;
  final int? validTo;
  const CardVersionRow({
    required this.id,
    required this.cardId,
    required this.nickname,
    this.lastDigits,
    required this.goalCents,
    required this.paymentDay,
    this.validFrom,
    this.validTo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['card_id'] = Variable<int>(cardId);
    map['nickname'] = Variable<String>(nickname);
    if (!nullToAbsent || lastDigits != null) {
      map['last_digits'] = Variable<String>(lastDigits);
    }
    map['goal_cents'] = Variable<int>(goalCents);
    map['payment_day'] = Variable<int>(paymentDay);
    if (!nullToAbsent || validFrom != null) {
      map['valid_from'] = Variable<int>(validFrom);
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    return map;
  }

  CardVersionsCompanion toCompanion(bool nullToAbsent) {
    return CardVersionsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      nickname: Value(nickname),
      lastDigits: lastDigits == null && nullToAbsent
          ? const Value.absent()
          : Value(lastDigits),
      goalCents: Value(goalCents),
      paymentDay: Value(paymentDay),
      validFrom: validFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
    );
  }

  factory CardVersionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardVersionRow(
      id: serializer.fromJson<int>(json['id']),
      cardId: serializer.fromJson<int>(json['cardId']),
      nickname: serializer.fromJson<String>(json['nickname']),
      lastDigits: serializer.fromJson<String?>(json['lastDigits']),
      goalCents: serializer.fromJson<int>(json['goalCents']),
      paymentDay: serializer.fromJson<int>(json['paymentDay']),
      validFrom: serializer.fromJson<int?>(json['validFrom']),
      validTo: serializer.fromJson<int?>(json['validTo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cardId': serializer.toJson<int>(cardId),
      'nickname': serializer.toJson<String>(nickname),
      'lastDigits': serializer.toJson<String?>(lastDigits),
      'goalCents': serializer.toJson<int>(goalCents),
      'paymentDay': serializer.toJson<int>(paymentDay),
      'validFrom': serializer.toJson<int?>(validFrom),
      'validTo': serializer.toJson<int?>(validTo),
    };
  }

  CardVersionRow copyWith({
    int? id,
    int? cardId,
    String? nickname,
    Value<String?> lastDigits = const Value.absent(),
    int? goalCents,
    int? paymentDay,
    Value<int?> validFrom = const Value.absent(),
    Value<int?> validTo = const Value.absent(),
  }) => CardVersionRow(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    nickname: nickname ?? this.nickname,
    lastDigits: lastDigits.present ? lastDigits.value : this.lastDigits,
    goalCents: goalCents ?? this.goalCents,
    paymentDay: paymentDay ?? this.paymentDay,
    validFrom: validFrom.present ? validFrom.value : this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
  );
  CardVersionRow copyWithCompanion(CardVersionsCompanion data) {
    return CardVersionRow(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      lastDigits: data.lastDigits.present
          ? data.lastDigits.value
          : this.lastDigits,
      goalCents: data.goalCents.present ? data.goalCents.value : this.goalCents,
      paymentDay: data.paymentDay.present
          ? data.paymentDay.value
          : this.paymentDay,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardVersionRow(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('nickname: $nickname, ')
          ..write('lastDigits: $lastDigits, ')
          ..write('goalCents: $goalCents, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cardId,
    nickname,
    lastDigits,
    goalCents,
    paymentDay,
    validFrom,
    validTo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardVersionRow &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.nickname == this.nickname &&
          other.lastDigits == this.lastDigits &&
          other.goalCents == this.goalCents &&
          other.paymentDay == this.paymentDay &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo);
}

class CardVersionsCompanion extends UpdateCompanion<CardVersionRow> {
  final Value<int> id;
  final Value<int> cardId;
  final Value<String> nickname;
  final Value<String?> lastDigits;
  final Value<int> goalCents;
  final Value<int> paymentDay;
  final Value<int?> validFrom;
  final Value<int?> validTo;
  const CardVersionsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.nickname = const Value.absent(),
    this.lastDigits = const Value.absent(),
    this.goalCents = const Value.absent(),
    this.paymentDay = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  });
  CardVersionsCompanion.insert({
    this.id = const Value.absent(),
    required int cardId,
    required String nickname,
    this.lastDigits = const Value.absent(),
    required int goalCents,
    this.paymentDay = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
  }) : cardId = Value(cardId),
       nickname = Value(nickname),
       goalCents = Value(goalCents);
  static Insertable<CardVersionRow> custom({
    Expression<int>? id,
    Expression<int>? cardId,
    Expression<String>? nickname,
    Expression<String>? lastDigits,
    Expression<int>? goalCents,
    Expression<int>? paymentDay,
    Expression<int>? validFrom,
    Expression<int>? validTo,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (nickname != null) 'nickname': nickname,
      if (lastDigits != null) 'last_digits': lastDigits,
      if (goalCents != null) 'goal_cents': goalCents,
      if (paymentDay != null) 'payment_day': paymentDay,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
    });
  }

  CardVersionsCompanion copyWith({
    Value<int>? id,
    Value<int>? cardId,
    Value<String>? nickname,
    Value<String?>? lastDigits,
    Value<int>? goalCents,
    Value<int>? paymentDay,
    Value<int?>? validFrom,
    Value<int?>? validTo,
  }) {
    return CardVersionsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      nickname: nickname ?? this.nickname,
      lastDigits: lastDigits ?? this.lastDigits,
      goalCents: goalCents ?? this.goalCents,
      paymentDay: paymentDay ?? this.paymentDay,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<int>(cardId.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (lastDigits.present) {
      map['last_digits'] = Variable<String>(lastDigits.value);
    }
    if (goalCents.present) {
      map['goal_cents'] = Variable<int>(goalCents.value);
    }
    if (paymentDay.present) {
      map['payment_day'] = Variable<int>(paymentDay.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardVersionsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('nickname: $nickname, ')
          ..write('lastDigits: $lastDigits, ')
          ..write('goalCents: $goalCents, ')
          ..write('paymentDay: $paymentDay, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }
}

class $MonthsTable extends Months with TableInfo<$MonthsTable, MonthRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _monthKeyMeta = const VerificationMeta(
    'monthKey',
  );
  @override
  late final GeneratedColumn<int> monthKey = GeneratedColumn<int>(
    'month_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _generatedAtMeta = const VerificationMeta(
    'generatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> generatedAt = GeneratedColumn<DateTime>(
    'generated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta(
    'closedAt',
  );
  @override
  late final GeneratedColumn<DateTime> closedAt = GeneratedColumn<DateTime>(
    'closed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _investmentDeltaCentsMeta =
      const VerificationMeta('investmentDeltaCents');
  @override
  late final GeneratedColumn<int> investmentDeltaCents = GeneratedColumn<int>(
    'investment_delta_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closingBalanceCentsMeta =
      const VerificationMeta('closingBalanceCents');
  @override
  late final GeneratedColumn<int> closingBalanceCents = GeneratedColumn<int>(
    'closing_balance_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    reportId,
    monthKey,
    generatedAt,
    closedAt,
    investmentDeltaCents,
    closingBalanceCents,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'months';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('month_key')) {
      context.handle(
        _monthKeyMeta,
        monthKey.isAcceptableOrUnknown(data['month_key']!, _monthKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_monthKeyMeta);
    }
    if (data.containsKey('generated_at')) {
      context.handle(
        _generatedAtMeta,
        generatedAt.isAcceptableOrUnknown(
          data['generated_at']!,
          _generatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_generatedAtMeta);
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    }
    if (data.containsKey('investment_delta_cents')) {
      context.handle(
        _investmentDeltaCentsMeta,
        investmentDeltaCents.isAcceptableOrUnknown(
          data['investment_delta_cents']!,
          _investmentDeltaCentsMeta,
        ),
      );
    }
    if (data.containsKey('closing_balance_cents')) {
      context.handle(
        _closingBalanceCentsMeta,
        closingBalanceCents.isAcceptableOrUnknown(
          data['closing_balance_cents']!,
          _closingBalanceCentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reportId, monthKey};
  @override
  MonthRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthRow(
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      monthKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_key'],
      )!,
      generatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}generated_at'],
      )!,
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      ),
      investmentDeltaCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}investment_delta_cents'],
      ),
      closingBalanceCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closing_balance_cents'],
      ),
    );
  }

  @override
  $MonthsTable createAlias(String alias) {
    return $MonthsTable(attachedDatabase, alias);
  }
}

class MonthRow extends DataClass implements Insertable<MonthRow> {
  final int reportId;
  final int monthKey;
  final DateTime generatedAt;
  final DateTime? closedAt;
  final int? investmentDeltaCents;
  final int? closingBalanceCents;
  const MonthRow({
    required this.reportId,
    required this.monthKey,
    required this.generatedAt,
    this.closedAt,
    this.investmentDeltaCents,
    this.closingBalanceCents,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['report_id'] = Variable<int>(reportId);
    map['month_key'] = Variable<int>(monthKey);
    map['generated_at'] = Variable<DateTime>(generatedAt);
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<DateTime>(closedAt);
    }
    if (!nullToAbsent || investmentDeltaCents != null) {
      map['investment_delta_cents'] = Variable<int>(investmentDeltaCents);
    }
    if (!nullToAbsent || closingBalanceCents != null) {
      map['closing_balance_cents'] = Variable<int>(closingBalanceCents);
    }
    return map;
  }

  MonthsCompanion toCompanion(bool nullToAbsent) {
    return MonthsCompanion(
      reportId: Value(reportId),
      monthKey: Value(monthKey),
      generatedAt: Value(generatedAt),
      closedAt: closedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAt),
      investmentDeltaCents: investmentDeltaCents == null && nullToAbsent
          ? const Value.absent()
          : Value(investmentDeltaCents),
      closingBalanceCents: closingBalanceCents == null && nullToAbsent
          ? const Value.absent()
          : Value(closingBalanceCents),
    );
  }

  factory MonthRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthRow(
      reportId: serializer.fromJson<int>(json['reportId']),
      monthKey: serializer.fromJson<int>(json['monthKey']),
      generatedAt: serializer.fromJson<DateTime>(json['generatedAt']),
      closedAt: serializer.fromJson<DateTime?>(json['closedAt']),
      investmentDeltaCents: serializer.fromJson<int?>(
        json['investmentDeltaCents'],
      ),
      closingBalanceCents: serializer.fromJson<int?>(
        json['closingBalanceCents'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reportId': serializer.toJson<int>(reportId),
      'monthKey': serializer.toJson<int>(monthKey),
      'generatedAt': serializer.toJson<DateTime>(generatedAt),
      'closedAt': serializer.toJson<DateTime?>(closedAt),
      'investmentDeltaCents': serializer.toJson<int?>(investmentDeltaCents),
      'closingBalanceCents': serializer.toJson<int?>(closingBalanceCents),
    };
  }

  MonthRow copyWith({
    int? reportId,
    int? monthKey,
    DateTime? generatedAt,
    Value<DateTime?> closedAt = const Value.absent(),
    Value<int?> investmentDeltaCents = const Value.absent(),
    Value<int?> closingBalanceCents = const Value.absent(),
  }) => MonthRow(
    reportId: reportId ?? this.reportId,
    monthKey: monthKey ?? this.monthKey,
    generatedAt: generatedAt ?? this.generatedAt,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    investmentDeltaCents: investmentDeltaCents.present
        ? investmentDeltaCents.value
        : this.investmentDeltaCents,
    closingBalanceCents: closingBalanceCents.present
        ? closingBalanceCents.value
        : this.closingBalanceCents,
  );
  MonthRow copyWithCompanion(MonthsCompanion data) {
    return MonthRow(
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      monthKey: data.monthKey.present ? data.monthKey.value : this.monthKey,
      generatedAt: data.generatedAt.present
          ? data.generatedAt.value
          : this.generatedAt,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      investmentDeltaCents: data.investmentDeltaCents.present
          ? data.investmentDeltaCents.value
          : this.investmentDeltaCents,
      closingBalanceCents: data.closingBalanceCents.present
          ? data.closingBalanceCents.value
          : this.closingBalanceCents,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthRow(')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('investmentDeltaCents: $investmentDeltaCents, ')
          ..write('closingBalanceCents: $closingBalanceCents')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    reportId,
    monthKey,
    generatedAt,
    closedAt,
    investmentDeltaCents,
    closingBalanceCents,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthRow &&
          other.reportId == this.reportId &&
          other.monthKey == this.monthKey &&
          other.generatedAt == this.generatedAt &&
          other.closedAt == this.closedAt &&
          other.investmentDeltaCents == this.investmentDeltaCents &&
          other.closingBalanceCents == this.closingBalanceCents);
}

class MonthsCompanion extends UpdateCompanion<MonthRow> {
  final Value<int> reportId;
  final Value<int> monthKey;
  final Value<DateTime> generatedAt;
  final Value<DateTime?> closedAt;
  final Value<int?> investmentDeltaCents;
  final Value<int?> closingBalanceCents;
  final Value<int> rowid;
  const MonthsCompanion({
    this.reportId = const Value.absent(),
    this.monthKey = const Value.absent(),
    this.generatedAt = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.investmentDeltaCents = const Value.absent(),
    this.closingBalanceCents = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MonthsCompanion.insert({
    required int reportId,
    required int monthKey,
    required DateTime generatedAt,
    this.closedAt = const Value.absent(),
    this.investmentDeltaCents = const Value.absent(),
    this.closingBalanceCents = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : reportId = Value(reportId),
       monthKey = Value(monthKey),
       generatedAt = Value(generatedAt);
  static Insertable<MonthRow> custom({
    Expression<int>? reportId,
    Expression<int>? monthKey,
    Expression<DateTime>? generatedAt,
    Expression<DateTime>? closedAt,
    Expression<int>? investmentDeltaCents,
    Expression<int>? closingBalanceCents,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (reportId != null) 'report_id': reportId,
      if (monthKey != null) 'month_key': monthKey,
      if (generatedAt != null) 'generated_at': generatedAt,
      if (closedAt != null) 'closed_at': closedAt,
      if (investmentDeltaCents != null)
        'investment_delta_cents': investmentDeltaCents,
      if (closingBalanceCents != null)
        'closing_balance_cents': closingBalanceCents,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MonthsCompanion copyWith({
    Value<int>? reportId,
    Value<int>? monthKey,
    Value<DateTime>? generatedAt,
    Value<DateTime?>? closedAt,
    Value<int?>? investmentDeltaCents,
    Value<int?>? closingBalanceCents,
    Value<int>? rowid,
  }) {
    return MonthsCompanion(
      reportId: reportId ?? this.reportId,
      monthKey: monthKey ?? this.monthKey,
      generatedAt: generatedAt ?? this.generatedAt,
      closedAt: closedAt ?? this.closedAt,
      investmentDeltaCents: investmentDeltaCents ?? this.investmentDeltaCents,
      closingBalanceCents: closingBalanceCents ?? this.closingBalanceCents,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (monthKey.present) {
      map['month_key'] = Variable<int>(monthKey.value);
    }
    if (generatedAt.present) {
      map['generated_at'] = Variable<DateTime>(generatedAt.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (investmentDeltaCents.present) {
      map['investment_delta_cents'] = Variable<int>(investmentDeltaCents.value);
    }
    if (closingBalanceCents.present) {
      map['closing_balance_cents'] = Variable<int>(closingBalanceCents.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthsCompanion(')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('generatedAt: $generatedAt, ')
          ..write('closedAt: $closedAt, ')
          ..write('investmentDeltaCents: $investmentDeltaCents, ')
          ..write('closingBalanceCents: $closingBalanceCents, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MonthEntriesTable extends MonthEntries
    with TableInfo<$MonthEntriesTable, MonthEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _monthKeyMeta = const VerificationMeta(
    'monthKey',
  );
  @override
  late final GeneratedColumn<int> monthKey = GeneratedColumn<int>(
    'month_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceMonthKeyMeta = const VerificationMeta(
    'referenceMonthKey',
  );
  @override
  late final GeneratedColumn<int> referenceMonthKey = GeneratedColumn<int>(
    'reference_month_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryKind>($MonthEntriesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntrySource>($MonthEntriesTable.$convertersource);
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<int> sourceId = GeneratedColumn<int>(
    'source_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseCentsMeta = const VerificationMeta(
    'baseCents',
  );
  @override
  late final GeneratedColumn<int> baseCents = GeneratedColumn<int>(
    'base_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedCentsMeta = const VerificationMeta(
    'plannedCents',
  );
  @override
  late final GeneratedColumn<int> plannedCents = GeneratedColumn<int>(
    'planned_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualCentsMeta = const VerificationMeta(
    'actualCents',
  );
  @override
  late final GeneratedColumn<int> actualCents = GeneratedColumn<int>(
    'actual_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalCentsMeta = const VerificationMeta(
    'goalCents',
  );
  @override
  late final GeneratedColumn<int> goalCents = GeneratedColumn<int>(
    'goal_cents',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidWithCardIdMeta = const VerificationMeta(
    'paidWithCardId',
  );
  @override
  late final GeneratedColumn<int> paidWithCardId = GeneratedColumn<int>(
    'paid_with_card_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isInvestmentMoveMeta = const VerificationMeta(
    'isInvestmentMove',
  );
  @override
  late final GeneratedColumn<bool> isInvestmentMove = GeneratedColumn<bool>(
    'is_investment_move',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_investment_move" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryStatus>($MonthEntriesTable.$converterstatus);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    monthKey,
    referenceMonthKey,
    kind,
    source,
    sourceId,
    name,
    baseCents,
    plannedCents,
    actualCents,
    goalCents,
    paidWithCardId,
    isInvestmentMove,
    status,
    day,
    note,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'month_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('month_key')) {
      context.handle(
        _monthKeyMeta,
        monthKey.isAcceptableOrUnknown(data['month_key']!, _monthKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_monthKeyMeta);
    }
    if (data.containsKey('reference_month_key')) {
      context.handle(
        _referenceMonthKeyMeta,
        referenceMonthKey.isAcceptableOrUnknown(
          data['reference_month_key']!,
          _referenceMonthKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_referenceMonthKeyMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_cents')) {
      context.handle(
        _baseCentsMeta,
        baseCents.isAcceptableOrUnknown(data['base_cents']!, _baseCentsMeta),
      );
    } else if (isInserting) {
      context.missing(_baseCentsMeta);
    }
    if (data.containsKey('planned_cents')) {
      context.handle(
        _plannedCentsMeta,
        plannedCents.isAcceptableOrUnknown(
          data['planned_cents']!,
          _plannedCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_plannedCentsMeta);
    }
    if (data.containsKey('actual_cents')) {
      context.handle(
        _actualCentsMeta,
        actualCents.isAcceptableOrUnknown(
          data['actual_cents']!,
          _actualCentsMeta,
        ),
      );
    }
    if (data.containsKey('goal_cents')) {
      context.handle(
        _goalCentsMeta,
        goalCents.isAcceptableOrUnknown(data['goal_cents']!, _goalCentsMeta),
      );
    }
    if (data.containsKey('paid_with_card_id')) {
      context.handle(
        _paidWithCardIdMeta,
        paidWithCardId.isAcceptableOrUnknown(
          data['paid_with_card_id']!,
          _paidWithCardIdMeta,
        ),
      );
    }
    if (data.containsKey('is_investment_move')) {
      context.handle(
        _isInvestmentMoveMeta,
        isInvestmentMove.isAcceptableOrUnknown(
          data['is_investment_move']!,
          _isInvestmentMoveMeta,
        ),
      );
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MonthEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      monthKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_key'],
      )!,
      referenceMonthKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reference_month_key'],
      )!,
      kind: $MonthEntriesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      source: $MonthEntriesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_cents'],
      )!,
      plannedCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_cents'],
      )!,
      actualCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_cents'],
      ),
      goalCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goal_cents'],
      ),
      paidWithCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid_with_card_id'],
      ),
      isInvestmentMove: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_investment_move'],
      )!,
      status: $MonthEntriesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MonthEntriesTable createAlias(String alias) {
    return $MonthEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<EntryKind, String, String> $converterkind =
      const EnumNameConverter<EntryKind>(EntryKind.values);
  static JsonTypeConverter2<EntrySource, String, String> $convertersource =
      const EnumNameConverter<EntrySource>(EntrySource.values);
  static JsonTypeConverter2<EntryStatus, String, String> $converterstatus =
      const EnumNameConverter<EntryStatus>(EntryStatus.values);
}

class MonthEntryRow extends DataClass implements Insertable<MonthEntryRow> {
  final int id;
  final int reportId;
  final int monthKey;

  /// Mês de origem do item (igual a `monthKey` quando não foi movido).
  final int referenceMonthKey;
  final EntryKind kind;
  final EntrySource source;

  /// Nulo em avulsos e ajustes (o índice único não os bloqueia).
  final int? sourceId;
  final String name;
  final int baseCents;
  final int plannedCents;
  final int? actualCents;
  final int? goalCents;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final EntryStatus status;
  final int? day;
  final String? note;
  final DateTime updatedAt;
  const MonthEntryRow({
    required this.id,
    required this.reportId,
    required this.monthKey,
    required this.referenceMonthKey,
    required this.kind,
    required this.source,
    this.sourceId,
    required this.name,
    required this.baseCents,
    required this.plannedCents,
    this.actualCents,
    this.goalCents,
    this.paidWithCardId,
    required this.isInvestmentMove,
    required this.status,
    this.day,
    this.note,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<int>(reportId);
    map['month_key'] = Variable<int>(monthKey);
    map['reference_month_key'] = Variable<int>(referenceMonthKey);
    {
      map['kind'] = Variable<String>(
        $MonthEntriesTable.$converterkind.toSql(kind),
      );
    }
    {
      map['source'] = Variable<String>(
        $MonthEntriesTable.$convertersource.toSql(source),
      );
    }
    if (!nullToAbsent || sourceId != null) {
      map['source_id'] = Variable<int>(sourceId);
    }
    map['name'] = Variable<String>(name);
    map['base_cents'] = Variable<int>(baseCents);
    map['planned_cents'] = Variable<int>(plannedCents);
    if (!nullToAbsent || actualCents != null) {
      map['actual_cents'] = Variable<int>(actualCents);
    }
    if (!nullToAbsent || goalCents != null) {
      map['goal_cents'] = Variable<int>(goalCents);
    }
    if (!nullToAbsent || paidWithCardId != null) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId);
    }
    map['is_investment_move'] = Variable<bool>(isInvestmentMove);
    {
      map['status'] = Variable<String>(
        $MonthEntriesTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || day != null) {
      map['day'] = Variable<int>(day);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MonthEntriesCompanion toCompanion(bool nullToAbsent) {
    return MonthEntriesCompanion(
      id: Value(id),
      reportId: Value(reportId),
      monthKey: Value(monthKey),
      referenceMonthKey: Value(referenceMonthKey),
      kind: Value(kind),
      source: Value(source),
      sourceId: sourceId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceId),
      name: Value(name),
      baseCents: Value(baseCents),
      plannedCents: Value(plannedCents),
      actualCents: actualCents == null && nullToAbsent
          ? const Value.absent()
          : Value(actualCents),
      goalCents: goalCents == null && nullToAbsent
          ? const Value.absent()
          : Value(goalCents),
      paidWithCardId: paidWithCardId == null && nullToAbsent
          ? const Value.absent()
          : Value(paidWithCardId),
      isInvestmentMove: Value(isInvestmentMove),
      status: Value(status),
      day: day == null && nullToAbsent ? const Value.absent() : Value(day),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      updatedAt: Value(updatedAt),
    );
  }

  factory MonthEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthEntryRow(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<int>(json['reportId']),
      monthKey: serializer.fromJson<int>(json['monthKey']),
      referenceMonthKey: serializer.fromJson<int>(json['referenceMonthKey']),
      kind: $MonthEntriesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      source: $MonthEntriesTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      sourceId: serializer.fromJson<int?>(json['sourceId']),
      name: serializer.fromJson<String>(json['name']),
      baseCents: serializer.fromJson<int>(json['baseCents']),
      plannedCents: serializer.fromJson<int>(json['plannedCents']),
      actualCents: serializer.fromJson<int?>(json['actualCents']),
      goalCents: serializer.fromJson<int?>(json['goalCents']),
      paidWithCardId: serializer.fromJson<int?>(json['paidWithCardId']),
      isInvestmentMove: serializer.fromJson<bool>(json['isInvestmentMove']),
      status: $MonthEntriesTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      day: serializer.fromJson<int?>(json['day']),
      note: serializer.fromJson<String?>(json['note']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<int>(reportId),
      'monthKey': serializer.toJson<int>(monthKey),
      'referenceMonthKey': serializer.toJson<int>(referenceMonthKey),
      'kind': serializer.toJson<String>(
        $MonthEntriesTable.$converterkind.toJson(kind),
      ),
      'source': serializer.toJson<String>(
        $MonthEntriesTable.$convertersource.toJson(source),
      ),
      'sourceId': serializer.toJson<int?>(sourceId),
      'name': serializer.toJson<String>(name),
      'baseCents': serializer.toJson<int>(baseCents),
      'plannedCents': serializer.toJson<int>(plannedCents),
      'actualCents': serializer.toJson<int?>(actualCents),
      'goalCents': serializer.toJson<int?>(goalCents),
      'paidWithCardId': serializer.toJson<int?>(paidWithCardId),
      'isInvestmentMove': serializer.toJson<bool>(isInvestmentMove),
      'status': serializer.toJson<String>(
        $MonthEntriesTable.$converterstatus.toJson(status),
      ),
      'day': serializer.toJson<int?>(day),
      'note': serializer.toJson<String?>(note),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MonthEntryRow copyWith({
    int? id,
    int? reportId,
    int? monthKey,
    int? referenceMonthKey,
    EntryKind? kind,
    EntrySource? source,
    Value<int?> sourceId = const Value.absent(),
    String? name,
    int? baseCents,
    int? plannedCents,
    Value<int?> actualCents = const Value.absent(),
    Value<int?> goalCents = const Value.absent(),
    Value<int?> paidWithCardId = const Value.absent(),
    bool? isInvestmentMove,
    EntryStatus? status,
    Value<int?> day = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? updatedAt,
  }) => MonthEntryRow(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    monthKey: monthKey ?? this.monthKey,
    referenceMonthKey: referenceMonthKey ?? this.referenceMonthKey,
    kind: kind ?? this.kind,
    source: source ?? this.source,
    sourceId: sourceId.present ? sourceId.value : this.sourceId,
    name: name ?? this.name,
    baseCents: baseCents ?? this.baseCents,
    plannedCents: plannedCents ?? this.plannedCents,
    actualCents: actualCents.present ? actualCents.value : this.actualCents,
    goalCents: goalCents.present ? goalCents.value : this.goalCents,
    paidWithCardId: paidWithCardId.present
        ? paidWithCardId.value
        : this.paidWithCardId,
    isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
    status: status ?? this.status,
    day: day.present ? day.value : this.day,
    note: note.present ? note.value : this.note,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MonthEntryRow copyWithCompanion(MonthEntriesCompanion data) {
    return MonthEntryRow(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      monthKey: data.monthKey.present ? data.monthKey.value : this.monthKey,
      referenceMonthKey: data.referenceMonthKey.present
          ? data.referenceMonthKey.value
          : this.referenceMonthKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      source: data.source.present ? data.source.value : this.source,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      name: data.name.present ? data.name.value : this.name,
      baseCents: data.baseCents.present ? data.baseCents.value : this.baseCents,
      plannedCents: data.plannedCents.present
          ? data.plannedCents.value
          : this.plannedCents,
      actualCents: data.actualCents.present
          ? data.actualCents.value
          : this.actualCents,
      goalCents: data.goalCents.present ? data.goalCents.value : this.goalCents,
      paidWithCardId: data.paidWithCardId.present
          ? data.paidWithCardId.value
          : this.paidWithCardId,
      isInvestmentMove: data.isInvestmentMove.present
          ? data.isInvestmentMove.value
          : this.isInvestmentMove,
      status: data.status.present ? data.status.value : this.status,
      day: data.day.present ? data.day.value : this.day,
      note: data.note.present ? data.note.value : this.note,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthEntryRow(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('referenceMonthKey: $referenceMonthKey, ')
          ..write('kind: $kind, ')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('name: $name, ')
          ..write('baseCents: $baseCents, ')
          ..write('plannedCents: $plannedCents, ')
          ..write('actualCents: $actualCents, ')
          ..write('goalCents: $goalCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('status: $status, ')
          ..write('day: $day, ')
          ..write('note: $note, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reportId,
    monthKey,
    referenceMonthKey,
    kind,
    source,
    sourceId,
    name,
    baseCents,
    plannedCents,
    actualCents,
    goalCents,
    paidWithCardId,
    isInvestmentMove,
    status,
    day,
    note,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthEntryRow &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.monthKey == this.monthKey &&
          other.referenceMonthKey == this.referenceMonthKey &&
          other.kind == this.kind &&
          other.source == this.source &&
          other.sourceId == this.sourceId &&
          other.name == this.name &&
          other.baseCents == this.baseCents &&
          other.plannedCents == this.plannedCents &&
          other.actualCents == this.actualCents &&
          other.goalCents == this.goalCents &&
          other.paidWithCardId == this.paidWithCardId &&
          other.isInvestmentMove == this.isInvestmentMove &&
          other.status == this.status &&
          other.day == this.day &&
          other.note == this.note &&
          other.updatedAt == this.updatedAt);
}

class MonthEntriesCompanion extends UpdateCompanion<MonthEntryRow> {
  final Value<int> id;
  final Value<int> reportId;
  final Value<int> monthKey;
  final Value<int> referenceMonthKey;
  final Value<EntryKind> kind;
  final Value<EntrySource> source;
  final Value<int?> sourceId;
  final Value<String> name;
  final Value<int> baseCents;
  final Value<int> plannedCents;
  final Value<int?> actualCents;
  final Value<int?> goalCents;
  final Value<int?> paidWithCardId;
  final Value<bool> isInvestmentMove;
  final Value<EntryStatus> status;
  final Value<int?> day;
  final Value<String?> note;
  final Value<DateTime> updatedAt;
  const MonthEntriesCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.monthKey = const Value.absent(),
    this.referenceMonthKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.source = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.name = const Value.absent(),
    this.baseCents = const Value.absent(),
    this.plannedCents = const Value.absent(),
    this.actualCents = const Value.absent(),
    this.goalCents = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    this.status = const Value.absent(),
    this.day = const Value.absent(),
    this.note = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MonthEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int reportId,
    required int monthKey,
    required int referenceMonthKey,
    required EntryKind kind,
    required EntrySource source,
    this.sourceId = const Value.absent(),
    required String name,
    required int baseCents,
    required int plannedCents,
    this.actualCents = const Value.absent(),
    this.goalCents = const Value.absent(),
    this.paidWithCardId = const Value.absent(),
    this.isInvestmentMove = const Value.absent(),
    required EntryStatus status,
    this.day = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime updatedAt,
  }) : reportId = Value(reportId),
       monthKey = Value(monthKey),
       referenceMonthKey = Value(referenceMonthKey),
       kind = Value(kind),
       source = Value(source),
       name = Value(name),
       baseCents = Value(baseCents),
       plannedCents = Value(plannedCents),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<MonthEntryRow> custom({
    Expression<int>? id,
    Expression<int>? reportId,
    Expression<int>? monthKey,
    Expression<int>? referenceMonthKey,
    Expression<String>? kind,
    Expression<String>? source,
    Expression<int>? sourceId,
    Expression<String>? name,
    Expression<int>? baseCents,
    Expression<int>? plannedCents,
    Expression<int>? actualCents,
    Expression<int>? goalCents,
    Expression<int>? paidWithCardId,
    Expression<bool>? isInvestmentMove,
    Expression<String>? status,
    Expression<int>? day,
    Expression<String>? note,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (monthKey != null) 'month_key': monthKey,
      if (referenceMonthKey != null) 'reference_month_key': referenceMonthKey,
      if (kind != null) 'kind': kind,
      if (source != null) 'source': source,
      if (sourceId != null) 'source_id': sourceId,
      if (name != null) 'name': name,
      if (baseCents != null) 'base_cents': baseCents,
      if (plannedCents != null) 'planned_cents': plannedCents,
      if (actualCents != null) 'actual_cents': actualCents,
      if (goalCents != null) 'goal_cents': goalCents,
      if (paidWithCardId != null) 'paid_with_card_id': paidWithCardId,
      if (isInvestmentMove != null) 'is_investment_move': isInvestmentMove,
      if (status != null) 'status': status,
      if (day != null) 'day': day,
      if (note != null) 'note': note,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MonthEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? reportId,
    Value<int>? monthKey,
    Value<int>? referenceMonthKey,
    Value<EntryKind>? kind,
    Value<EntrySource>? source,
    Value<int?>? sourceId,
    Value<String>? name,
    Value<int>? baseCents,
    Value<int>? plannedCents,
    Value<int?>? actualCents,
    Value<int?>? goalCents,
    Value<int?>? paidWithCardId,
    Value<bool>? isInvestmentMove,
    Value<EntryStatus>? status,
    Value<int?>? day,
    Value<String?>? note,
    Value<DateTime>? updatedAt,
  }) {
    return MonthEntriesCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      monthKey: monthKey ?? this.monthKey,
      referenceMonthKey: referenceMonthKey ?? this.referenceMonthKey,
      kind: kind ?? this.kind,
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      name: name ?? this.name,
      baseCents: baseCents ?? this.baseCents,
      plannedCents: plannedCents ?? this.plannedCents,
      actualCents: actualCents ?? this.actualCents,
      goalCents: goalCents ?? this.goalCents,
      paidWithCardId: paidWithCardId ?? this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      status: status ?? this.status,
      day: day ?? this.day,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (monthKey.present) {
      map['month_key'] = Variable<int>(monthKey.value);
    }
    if (referenceMonthKey.present) {
      map['reference_month_key'] = Variable<int>(referenceMonthKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $MonthEntriesTable.$converterkind.toSql(kind.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $MonthEntriesTable.$convertersource.toSql(source.value),
      );
    }
    if (sourceId.present) {
      map['source_id'] = Variable<int>(sourceId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseCents.present) {
      map['base_cents'] = Variable<int>(baseCents.value);
    }
    if (plannedCents.present) {
      map['planned_cents'] = Variable<int>(plannedCents.value);
    }
    if (actualCents.present) {
      map['actual_cents'] = Variable<int>(actualCents.value);
    }
    if (goalCents.present) {
      map['goal_cents'] = Variable<int>(goalCents.value);
    }
    if (paidWithCardId.present) {
      map['paid_with_card_id'] = Variable<int>(paidWithCardId.value);
    }
    if (isInvestmentMove.present) {
      map['is_investment_move'] = Variable<bool>(isInvestmentMove.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $MonthEntriesTable.$converterstatus.toSql(status.value),
      );
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthEntriesCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('referenceMonthKey: $referenceMonthKey, ')
          ..write('kind: $kind, ')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('name: $name, ')
          ..write('baseCents: $baseCents, ')
          ..write('plannedCents: $plannedCents, ')
          ..write('actualCents: $actualCents, ')
          ..write('goalCents: $goalCents, ')
          ..write('paidWithCardId: $paidWithCardId, ')
          ..write('isInvestmentMove: $isInvestmentMove, ')
          ..write('status: $status, ')
          ..write('day: $day, ')
          ..write('note: $note, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $InvestmentMovesTable extends InvestmentMoves
    with TableInfo<$InvestmentMovesTable, InvestmentMoveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InvestmentMovesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _monthKeyMeta = const VerificationMeta(
    'monthKey',
  );
  @override
  late final GeneratedColumn<int> monthKey = GeneratedColumn<int>(
    'month_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => 1,
  );
  static const VerificationMeta _amountCentsMeta = const VerificationMeta(
    'amountCents',
  );
  @override
  late final GeneratedColumn<int> amountCents = GeneratedColumn<int>(
    'amount_cents',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    monthKey,
    day,
    amountCents,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'investment_moves';
  @override
  VerificationContext validateIntegrity(
    Insertable<InvestmentMoveRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('month_key')) {
      context.handle(
        _monthKeyMeta,
        monthKey.isAcceptableOrUnknown(data['month_key']!, _monthKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_monthKeyMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    }
    if (data.containsKey('amount_cents')) {
      context.handle(
        _amountCentsMeta,
        amountCents.isAcceptableOrUnknown(
          data['amount_cents']!,
          _amountCentsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountCentsMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InvestmentMoveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InvestmentMoveRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      monthKey: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_key'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      )!,
      amountCents: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_cents'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $InvestmentMovesTable createAlias(String alias) {
    return $InvestmentMovesTable(attachedDatabase, alias);
  }
}

class InvestmentMoveRow extends DataClass
    implements Insertable<InvestmentMoveRow> {
  final int id;
  final int reportId;
  final int monthKey;

  /// Sem uso desde a 0.7.4.
  final int day;
  final int amountCents;
  final String? note;
  const InvestmentMoveRow({
    required this.id,
    required this.reportId,
    required this.monthKey,
    required this.day,
    required this.amountCents,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<int>(reportId);
    map['month_key'] = Variable<int>(monthKey);
    map['day'] = Variable<int>(day);
    map['amount_cents'] = Variable<int>(amountCents);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  InvestmentMovesCompanion toCompanion(bool nullToAbsent) {
    return InvestmentMovesCompanion(
      id: Value(id),
      reportId: Value(reportId),
      monthKey: Value(monthKey),
      day: Value(day),
      amountCents: Value(amountCents),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory InvestmentMoveRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InvestmentMoveRow(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<int>(json['reportId']),
      monthKey: serializer.fromJson<int>(json['monthKey']),
      day: serializer.fromJson<int>(json['day']),
      amountCents: serializer.fromJson<int>(json['amountCents']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<int>(reportId),
      'monthKey': serializer.toJson<int>(monthKey),
      'day': serializer.toJson<int>(day),
      'amountCents': serializer.toJson<int>(amountCents),
      'note': serializer.toJson<String?>(note),
    };
  }

  InvestmentMoveRow copyWith({
    int? id,
    int? reportId,
    int? monthKey,
    int? day,
    int? amountCents,
    Value<String?> note = const Value.absent(),
  }) => InvestmentMoveRow(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    monthKey: monthKey ?? this.monthKey,
    day: day ?? this.day,
    amountCents: amountCents ?? this.amountCents,
    note: note.present ? note.value : this.note,
  );
  InvestmentMoveRow copyWithCompanion(InvestmentMovesCompanion data) {
    return InvestmentMoveRow(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      monthKey: data.monthKey.present ? data.monthKey.value : this.monthKey,
      day: data.day.present ? data.day.value : this.day,
      amountCents: data.amountCents.present
          ? data.amountCents.value
          : this.amountCents,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InvestmentMoveRow(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, reportId, monthKey, day, amountCents, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InvestmentMoveRow &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.monthKey == this.monthKey &&
          other.day == this.day &&
          other.amountCents == this.amountCents &&
          other.note == this.note);
}

class InvestmentMovesCompanion extends UpdateCompanion<InvestmentMoveRow> {
  final Value<int> id;
  final Value<int> reportId;
  final Value<int> monthKey;
  final Value<int> day;
  final Value<int> amountCents;
  final Value<String?> note;
  const InvestmentMovesCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.monthKey = const Value.absent(),
    this.day = const Value.absent(),
    this.amountCents = const Value.absent(),
    this.note = const Value.absent(),
  });
  InvestmentMovesCompanion.insert({
    this.id = const Value.absent(),
    required int reportId,
    required int monthKey,
    this.day = const Value.absent(),
    required int amountCents,
    this.note = const Value.absent(),
  }) : reportId = Value(reportId),
       monthKey = Value(monthKey),
       amountCents = Value(amountCents);
  static Insertable<InvestmentMoveRow> custom({
    Expression<int>? id,
    Expression<int>? reportId,
    Expression<int>? monthKey,
    Expression<int>? day,
    Expression<int>? amountCents,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (monthKey != null) 'month_key': monthKey,
      if (day != null) 'day': day,
      if (amountCents != null) 'amount_cents': amountCents,
      if (note != null) 'note': note,
    });
  }

  InvestmentMovesCompanion copyWith({
    Value<int>? id,
    Value<int>? reportId,
    Value<int>? monthKey,
    Value<int>? day,
    Value<int>? amountCents,
    Value<String?>? note,
  }) {
    return InvestmentMovesCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      monthKey: monthKey ?? this.monthKey,
      day: day ?? this.day,
      amountCents: amountCents ?? this.amountCents,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (monthKey.present) {
      map['month_key'] = Variable<int>(monthKey.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (amountCents.present) {
      map['amount_cents'] = Variable<int>(amountCents.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InvestmentMovesCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('monthKey: $monthKey, ')
          ..write('day: $day, ')
          ..write('amountCents: $amountCents, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $SettingsEntriesTable extends SettingsEntries
    with TableInfo<$SettingsEntriesTable, SettingsEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<int> reportId = GeneratedColumn<int>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [reportId, key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reportId, key};
  @override
  SettingsEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsEntryRow(
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}report_id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsEntriesTable createAlias(String alias) {
    return $SettingsEntriesTable(attachedDatabase, alias);
  }
}

class SettingsEntryRow extends DataClass
    implements Insertable<SettingsEntryRow> {
  final int reportId;
  final String key;
  final String value;
  const SettingsEntryRow({
    required this.reportId,
    required this.key,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['report_id'] = Variable<int>(reportId);
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsEntriesCompanion toCompanion(bool nullToAbsent) {
    return SettingsEntriesCompanion(
      reportId: Value(reportId),
      key: Value(key),
      value: Value(value),
    );
  }

  factory SettingsEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsEntryRow(
      reportId: serializer.fromJson<int>(json['reportId']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reportId': serializer.toJson<int>(reportId),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingsEntryRow copyWith({int? reportId, String? key, String? value}) =>
      SettingsEntryRow(
        reportId: reportId ?? this.reportId,
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SettingsEntryRow copyWithCompanion(SettingsEntriesCompanion data) {
    return SettingsEntryRow(
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntryRow(')
          ..write('reportId: $reportId, ')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(reportId, key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsEntryRow &&
          other.reportId == this.reportId &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsEntriesCompanion extends UpdateCompanion<SettingsEntryRow> {
  final Value<int> reportId;
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsEntriesCompanion({
    this.reportId = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsEntriesCompanion.insert({
    required int reportId,
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : reportId = Value(reportId),
       key = Value(key),
       value = Value(value);
  static Insertable<SettingsEntryRow> custom({
    Expression<int>? reportId,
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (reportId != null) 'report_id': reportId,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsEntriesCompanion copyWith({
    Value<int>? reportId,
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsEntriesCompanion(
      reportId: reportId ?? this.reportId,
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reportId.present) {
      map['report_id'] = Variable<int>(reportId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsEntriesCompanion(')
          ..write('reportId: $reportId, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ReportsTable reports = $ReportsTable(this);
  late final $RecurringItemsTable recurringItems = $RecurringItemsTable(this);
  late final $RecurringVersionsTable recurringVersions =
      $RecurringVersionsTable(this);
  late final $AnnualItemsTable annualItems = $AnnualItemsTable(this);
  late final $AnnualVersionsTable annualVersions = $AnnualVersionsTable(this);
  late final $CardsTable cards = $CardsTable(this);
  late final $CardVersionsTable cardVersions = $CardVersionsTable(this);
  late final $MonthsTable months = $MonthsTable(this);
  late final $MonthEntriesTable monthEntries = $MonthEntriesTable(this);
  late final $InvestmentMovesTable investmentMoves = $InvestmentMovesTable(
    this,
  );
  late final $SettingsEntriesTable settingsEntries = $SettingsEntriesTable(
    this,
  );
  late final Index monthEntriesOrigin = Index(
    'month_entries_origin',
    'CREATE UNIQUE INDEX month_entries_origin ON month_entries (source, source_id, reference_month_key)',
  );
  late final Index monthEntriesMonth = Index(
    'month_entries_month',
    'CREATE INDEX month_entries_month ON month_entries (month_key)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    reports,
    recurringItems,
    recurringVersions,
    annualItems,
    annualVersions,
    cards,
    cardVersions,
    months,
    monthEntries,
    investmentMoves,
    settingsEntries,
    monthEntriesOrigin,
    monthEntriesMonth,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('recurring_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'recurring_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('recurring_versions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('annual_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'annual_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('annual_versions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cards', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cards',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('card_versions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('months', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('month_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('investment_moves', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('settings_entries', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ReportsTableCreateCompanionBuilder =
    ReportsCompanion Function({
      Value<int> id,
      required String name,
      Value<bool> isActive,
    });
typedef $$ReportsTableUpdateCompanionBuilder =
    ReportsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<bool> isActive,
    });

final class $$ReportsTableReferences
    extends BaseReferences<_$AppDatabase, $ReportsTable, ReportRow> {
  $$ReportsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RecurringItemsTable, List<RecurringItemRow>>
  _recurringItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.recurringItems,
    aliasName: 'reports__id__recurring_items__report_id',
  );

  $$RecurringItemsTableProcessedTableManager get recurringItemsRefs {
    final manager = $$RecurringItemsTableTableManager(
      $_db,
      $_db.recurringItems,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_recurringItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AnnualItemsTable, List<AnnualItemRow>>
  _annualItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.annualItems,
    aliasName: 'reports__id__annual_items__report_id',
  );

  $$AnnualItemsTableProcessedTableManager get annualItemsRefs {
    final manager = $$AnnualItemsTableTableManager(
      $_db,
      $_db.annualItems,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_annualItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CardsTable, List<CardRow>> _cardsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.cards,
    aliasName: 'reports__id__cards__report_id',
  );

  $$CardsTableProcessedTableManager get cardsRefs {
    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MonthsTable, List<MonthRow>> _monthsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.months,
    aliasName: 'reports__id__months__report_id',
  );

  $$MonthsTableProcessedTableManager get monthsRefs {
    final manager = $$MonthsTableTableManager(
      $_db,
      $_db.months,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_monthsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MonthEntriesTable, List<MonthEntryRow>>
  _monthEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.monthEntries,
    aliasName: 'reports__id__month_entries__report_id',
  );

  $$MonthEntriesTableProcessedTableManager get monthEntriesRefs {
    final manager = $$MonthEntriesTableTableManager(
      $_db,
      $_db.monthEntries,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_monthEntriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$InvestmentMovesTable, List<InvestmentMoveRow>>
  _investmentMovesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.investmentMoves,
    aliasName: 'reports__id__investment_moves__report_id',
  );

  $$InvestmentMovesTableProcessedTableManager get investmentMovesRefs {
    final manager = $$InvestmentMovesTableTableManager(
      $_db,
      $_db.investmentMoves,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _investmentMovesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SettingsEntriesTable, List<SettingsEntryRow>>
  _settingsEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.settingsEntries,
    aliasName: 'reports__id__settings_entries__report_id',
  );

  $$SettingsEntriesTableProcessedTableManager get settingsEntriesRefs {
    final manager = $$SettingsEntriesTableTableManager(
      $_db,
      $_db.settingsEntries,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _settingsEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ReportsTableFilterComposer
    extends Composer<_$AppDatabase, $ReportsTable> {
  $$ReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> recurringItemsRefs(
    Expression<bool> Function($$RecurringItemsTableFilterComposer f) f,
  ) {
    final $$RecurringItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringItems,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringItemsTableFilterComposer(
            $db: $db,
            $table: $db.recurringItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> annualItemsRefs(
    Expression<bool> Function($$AnnualItemsTableFilterComposer f) f,
  ) {
    final $$AnnualItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annualItems,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualItemsTableFilterComposer(
            $db: $db,
            $table: $db.annualItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cardsRefs(
    Expression<bool> Function($$CardsTableFilterComposer f) f,
  ) {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> monthsRefs(
    Expression<bool> Function($$MonthsTableFilterComposer f) f,
  ) {
    final $$MonthsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.months,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthsTableFilterComposer(
            $db: $db,
            $table: $db.months,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> monthEntriesRefs(
    Expression<bool> Function($$MonthEntriesTableFilterComposer f) f,
  ) {
    final $$MonthEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monthEntries,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthEntriesTableFilterComposer(
            $db: $db,
            $table: $db.monthEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> investmentMovesRefs(
    Expression<bool> Function($$InvestmentMovesTableFilterComposer f) f,
  ) {
    final $$InvestmentMovesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.investmentMoves,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InvestmentMovesTableFilterComposer(
            $db: $db,
            $table: $db.investmentMoves,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settingsEntriesRefs(
    Expression<bool> Function($$SettingsEntriesTableFilterComposer f) f,
  ) {
    final $$SettingsEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settingsEntries,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettingsEntriesTableFilterComposer(
            $db: $db,
            $table: $db.settingsEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReportsTable> {
  $$ReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReportsTable> {
  $$ReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> recurringItemsRefs<T extends Object>(
    Expression<T> Function($$RecurringItemsTableAnnotationComposer a) f,
  ) {
    final $$RecurringItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringItems,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.recurringItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> annualItemsRefs<T extends Object>(
    Expression<T> Function($$AnnualItemsTableAnnotationComposer a) f,
  ) {
    final $$AnnualItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annualItems,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.annualItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cardsRefs<T extends Object>(
    Expression<T> Function($$CardsTableAnnotationComposer a) f,
  ) {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> monthsRefs<T extends Object>(
    Expression<T> Function($$MonthsTableAnnotationComposer a) f,
  ) {
    final $$MonthsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.months,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthsTableAnnotationComposer(
            $db: $db,
            $table: $db.months,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> monthEntriesRefs<T extends Object>(
    Expression<T> Function($$MonthEntriesTableAnnotationComposer a) f,
  ) {
    final $$MonthEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monthEntries,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.monthEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> investmentMovesRefs<T extends Object>(
    Expression<T> Function($$InvestmentMovesTableAnnotationComposer a) f,
  ) {
    final $$InvestmentMovesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.investmentMoves,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$InvestmentMovesTableAnnotationComposer(
            $db: $db,
            $table: $db.investmentMoves,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settingsEntriesRefs<T extends Object>(
    Expression<T> Function($$SettingsEntriesTableAnnotationComposer a) f,
  ) {
    final $$SettingsEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settingsEntries,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettingsEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.settingsEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReportsTable,
          ReportRow,
          $$ReportsTableFilterComposer,
          $$ReportsTableOrderingComposer,
          $$ReportsTableAnnotationComposer,
          $$ReportsTableCreateCompanionBuilder,
          $$ReportsTableUpdateCompanionBuilder,
          (ReportRow, $$ReportsTableReferences),
          ReportRow,
          PrefetchHooks Function({
            bool recurringItemsRefs,
            bool annualItemsRefs,
            bool cardsRefs,
            bool monthsRefs,
            bool monthEntriesRefs,
            bool investmentMovesRefs,
            bool settingsEntriesRefs,
          })
        > {
  $$ReportsTableTableManager(_$AppDatabase db, $ReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => ReportsCompanion(id: id, name: name, isActive: isActive),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<bool> isActive = const Value.absent(),
              }) => ReportsCompanion.insert(
                id: id,
                name: name,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReportsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                recurringItemsRefs = false,
                annualItemsRefs = false,
                cardsRefs = false,
                monthsRefs = false,
                monthEntriesRefs = false,
                investmentMovesRefs = false,
                settingsEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (recurringItemsRefs) db.recurringItems,
                    if (annualItemsRefs) db.annualItems,
                    if (cardsRefs) db.cards,
                    if (monthsRefs) db.months,
                    if (monthEntriesRefs) db.monthEntries,
                    if (investmentMovesRefs) db.investmentMoves,
                    if (settingsEntriesRefs) db.settingsEntries,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (recurringItemsRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          RecurringItemRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._recurringItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).recurringItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (annualItemsRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          AnnualItemRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._annualItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).annualItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (cardsRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          CardRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._cardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(db, table, p0).cardsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (monthsRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          MonthRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._monthsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).monthsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (monthEntriesRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          MonthEntryRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._monthEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).monthEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (investmentMovesRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          InvestmentMoveRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._investmentMovesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).investmentMovesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (settingsEntriesRefs)
                        await $_getPrefetchedData<
                          ReportRow,
                          $ReportsTable,
                          SettingsEntryRow
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableReferences
                              ._settingsEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableReferences(
                                db,
                                table,
                                p0,
                              ).settingsEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReportsTable,
      ReportRow,
      $$ReportsTableFilterComposer,
      $$ReportsTableOrderingComposer,
      $$ReportsTableAnnotationComposer,
      $$ReportsTableCreateCompanionBuilder,
      $$ReportsTableUpdateCompanionBuilder,
      (ReportRow, $$ReportsTableReferences),
      ReportRow,
      PrefetchHooks Function({
        bool recurringItemsRefs,
        bool annualItemsRefs,
        bool cardsRefs,
        bool monthsRefs,
        bool monthEntriesRefs,
        bool investmentMovesRefs,
        bool settingsEntriesRefs,
      })
    >;
typedef $$RecurringItemsTableCreateCompanionBuilder =
    RecurringItemsCompanion Function({
      Value<int> id,
      required int reportId,
      required FlowKind kind,
      required String name,
      required int amountCents,
      Value<int?> day,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
      Value<int> sortOrder,
    });
typedef $$RecurringItemsTableUpdateCompanionBuilder =
    RecurringItemsCompanion Function({
      Value<int> id,
      Value<int> reportId,
      Value<FlowKind> kind,
      Value<String> name,
      Value<int> amountCents,
      Value<int?> day,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
      Value<int> sortOrder,
    });

final class $$RecurringItemsTableReferences
    extends
        BaseReferences<_$AppDatabase, $RecurringItemsTable, RecurringItemRow> {
  $$RecurringItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('recurring_items__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$RecurringVersionsTable, List<RecurringVersionRow>>
  _recurringVersionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.recurringVersions,
        aliasName: 'recurring_items__id__recurring_versions__item_id',
      );

  $$RecurringVersionsTableProcessedTableManager get recurringVersionsRefs {
    final manager = $$RecurringVersionsTableTableManager(
      $_db,
      $_db.recurringVersions,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _recurringVersionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RecurringItemsTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringItemsTable> {
  $$RecurringItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FlowKind, FlowKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> recurringVersionsRefs(
    Expression<bool> Function($$RecurringVersionsTableFilterComposer f) f,
  ) {
    final $$RecurringVersionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.recurringVersions,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringVersionsTableFilterComposer(
            $db: $db,
            $table: $db.recurringVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RecurringItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringItemsTable> {
  $$RecurringItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringItemsTable> {
  $$RecurringItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FlowKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> recurringVersionsRefs<T extends Object>(
    Expression<T> Function($$RecurringVersionsTableAnnotationComposer a) f,
  ) {
    final $$RecurringVersionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.recurringVersions,
          getReferencedColumn: (t) => t.itemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$RecurringVersionsTableAnnotationComposer(
                $db: $db,
                $table: $db.recurringVersions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$RecurringItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringItemsTable,
          RecurringItemRow,
          $$RecurringItemsTableFilterComposer,
          $$RecurringItemsTableOrderingComposer,
          $$RecurringItemsTableAnnotationComposer,
          $$RecurringItemsTableCreateCompanionBuilder,
          $$RecurringItemsTableUpdateCompanionBuilder,
          (RecurringItemRow, $$RecurringItemsTableReferences),
          RecurringItemRow,
          PrefetchHooks Function({bool reportId, bool recurringVersionsRefs})
        > {
  $$RecurringItemsTableTableManager(
    _$AppDatabase db,
    $RecurringItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> reportId = const Value.absent(),
                Value<FlowKind> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => RecurringItemsCompanion(
                id: id,
                reportId: reportId,
                kind: kind,
                name: name,
                amountCents: amountCents,
                day: day,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int reportId,
                required FlowKind kind,
                required String name,
                required int amountCents,
                Value<int?> day = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => RecurringItemsCompanion.insert(
                id: id,
                reportId: reportId,
                kind: kind,
                name: name,
                amountCents: amountCents,
                day: day,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$RecurringItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({reportId = false, recurringVersionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (recurringVersionsRefs) db.recurringVersions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (reportId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.reportId,
                                    referencedTable:
                                        $$RecurringItemsTableReferences
                                            ._reportIdTable(db),
                                    referencedColumn:
                                        $$RecurringItemsTableReferences
                                            ._reportIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (recurringVersionsRefs)
                        await $_getPrefetchedData<
                          RecurringItemRow,
                          $RecurringItemsTable,
                          RecurringVersionRow
                        >(
                          currentTable: table,
                          referencedTable: $$RecurringItemsTableReferences
                              ._recurringVersionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RecurringItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).recurringVersionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.itemId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RecurringItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringItemsTable,
      RecurringItemRow,
      $$RecurringItemsTableFilterComposer,
      $$RecurringItemsTableOrderingComposer,
      $$RecurringItemsTableAnnotationComposer,
      $$RecurringItemsTableCreateCompanionBuilder,
      $$RecurringItemsTableUpdateCompanionBuilder,
      (RecurringItemRow, $$RecurringItemsTableReferences),
      RecurringItemRow,
      PrefetchHooks Function({bool reportId, bool recurringVersionsRefs})
    >;
typedef $$RecurringVersionsTableCreateCompanionBuilder =
    RecurringVersionsCompanion Function({
      Value<int> id,
      required int itemId,
      required String name,
      required int amountCents,
      Value<int?> day,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });
typedef $$RecurringVersionsTableUpdateCompanionBuilder =
    RecurringVersionsCompanion Function({
      Value<int> id,
      Value<int> itemId,
      Value<String> name,
      Value<int> amountCents,
      Value<int?> day,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });

final class $$RecurringVersionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $RecurringVersionsTable,
          RecurringVersionRow
        > {
  $$RecurringVersionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $RecurringItemsTable _itemIdTable(_$AppDatabase db) => db
      .recurringItems
      .createAlias('recurring_versions__item_id__recurring_items__id');

  $$RecurringItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$RecurringItemsTableTableManager(
      $_db,
      $_db.recurringItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RecurringVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $RecurringVersionsTable> {
  $$RecurringVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  $$RecurringItemsTableFilterComposer get itemId {
    final $$RecurringItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.recurringItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringItemsTableFilterComposer(
            $db: $db,
            $table: $db.recurringItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecurringVersionsTable> {
  $$RecurringVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  $$RecurringItemsTableOrderingComposer get itemId {
    final $$RecurringItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.recurringItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringItemsTableOrderingComposer(
            $db: $db,
            $table: $db.recurringItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecurringVersionsTable> {
  $$RecurringVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  $$RecurringItemsTableAnnotationComposer get itemId {
    final $$RecurringItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.recurringItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RecurringItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.recurringItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RecurringVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecurringVersionsTable,
          RecurringVersionRow,
          $$RecurringVersionsTableFilterComposer,
          $$RecurringVersionsTableOrderingComposer,
          $$RecurringVersionsTableAnnotationComposer,
          $$RecurringVersionsTableCreateCompanionBuilder,
          $$RecurringVersionsTableUpdateCompanionBuilder,
          (RecurringVersionRow, $$RecurringVersionsTableReferences),
          RecurringVersionRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$RecurringVersionsTableTableManager(
    _$AppDatabase db,
    $RecurringVersionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringVersionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => RecurringVersionsCompanion(
                id: id,
                itemId: itemId,
                name: name,
                amountCents: amountCents,
                day: day,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int itemId,
                required String name,
                required int amountCents,
                Value<int?> day = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => RecurringVersionsCompanion.insert(
                id: id,
                itemId: itemId,
                name: name,
                amountCents: amountCents,
                day: day,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$RecurringVersionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.itemId,
                                referencedTable:
                                    $$RecurringVersionsTableReferences
                                        ._itemIdTable(db),
                                referencedColumn:
                                    $$RecurringVersionsTableReferences
                                        ._itemIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RecurringVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecurringVersionsTable,
      RecurringVersionRow,
      $$RecurringVersionsTableFilterComposer,
      $$RecurringVersionsTableOrderingComposer,
      $$RecurringVersionsTableAnnotationComposer,
      $$RecurringVersionsTableCreateCompanionBuilder,
      $$RecurringVersionsTableUpdateCompanionBuilder,
      (RecurringVersionRow, $$RecurringVersionsTableReferences),
      RecurringVersionRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$AnnualItemsTableCreateCompanionBuilder =
    AnnualItemsCompanion Function({
      Value<int> id,
      required int reportId,
      required FlowKind kind,
      required String name,
      required int monthOfYear,
      Value<int?> day,
      required int amountCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });
typedef $$AnnualItemsTableUpdateCompanionBuilder =
    AnnualItemsCompanion Function({
      Value<int> id,
      Value<int> reportId,
      Value<FlowKind> kind,
      Value<String> name,
      Value<int> monthOfYear,
      Value<int?> day,
      Value<int> amountCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });

final class $$AnnualItemsTableReferences
    extends BaseReferences<_$AppDatabase, $AnnualItemsTable, AnnualItemRow> {
  $$AnnualItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('annual_items__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$AnnualVersionsTable, List<AnnualVersionRow>>
  _annualVersionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.annualVersions,
    aliasName: 'annual_items__id__annual_versions__item_id',
  );

  $$AnnualVersionsTableProcessedTableManager get annualVersionsRefs {
    final manager = $$AnnualVersionsTableTableManager(
      $_db,
      $_db.annualVersions,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_annualVersionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AnnualItemsTableFilterComposer
    extends Composer<_$AppDatabase, $AnnualItemsTable> {
  $$AnnualItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FlowKind, FlowKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> annualVersionsRefs(
    Expression<bool> Function($$AnnualVersionsTableFilterComposer f) f,
  ) {
    final $$AnnualVersionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annualVersions,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualVersionsTableFilterComposer(
            $db: $db,
            $table: $db.annualVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AnnualItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnualItemsTable> {
  $$AnnualItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnualItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnualItemsTable> {
  $$AnnualItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FlowKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> annualVersionsRefs<T extends Object>(
    Expression<T> Function($$AnnualVersionsTableAnnotationComposer a) f,
  ) {
    final $$AnnualVersionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.annualVersions,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualVersionsTableAnnotationComposer(
            $db: $db,
            $table: $db.annualVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AnnualItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnnualItemsTable,
          AnnualItemRow,
          $$AnnualItemsTableFilterComposer,
          $$AnnualItemsTableOrderingComposer,
          $$AnnualItemsTableAnnotationComposer,
          $$AnnualItemsTableCreateCompanionBuilder,
          $$AnnualItemsTableUpdateCompanionBuilder,
          (AnnualItemRow, $$AnnualItemsTableReferences),
          AnnualItemRow,
          PrefetchHooks Function({bool reportId, bool annualVersionsRefs})
        > {
  $$AnnualItemsTableTableManager(_$AppDatabase db, $AnnualItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnualItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnualItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnualItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> reportId = const Value.absent(),
                Value<FlowKind> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> monthOfYear = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => AnnualItemsCompanion(
                id: id,
                reportId: reportId,
                kind: kind,
                name: name,
                monthOfYear: monthOfYear,
                day: day,
                amountCents: amountCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int reportId,
                required FlowKind kind,
                required String name,
                required int monthOfYear,
                Value<int?> day = const Value.absent(),
                required int amountCents,
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => AnnualItemsCompanion.insert(
                id: id,
                reportId: reportId,
                kind: kind,
                name: name,
                monthOfYear: monthOfYear,
                day: day,
                amountCents: amountCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AnnualItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({reportId = false, annualVersionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (annualVersionsRefs) db.annualVersions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (reportId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.reportId,
                                    referencedTable:
                                        $$AnnualItemsTableReferences
                                            ._reportIdTable(db),
                                    referencedColumn:
                                        $$AnnualItemsTableReferences
                                            ._reportIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (annualVersionsRefs)
                        await $_getPrefetchedData<
                          AnnualItemRow,
                          $AnnualItemsTable,
                          AnnualVersionRow
                        >(
                          currentTable: table,
                          referencedTable: $$AnnualItemsTableReferences
                              ._annualVersionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AnnualItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).annualVersionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.itemId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AnnualItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnnualItemsTable,
      AnnualItemRow,
      $$AnnualItemsTableFilterComposer,
      $$AnnualItemsTableOrderingComposer,
      $$AnnualItemsTableAnnotationComposer,
      $$AnnualItemsTableCreateCompanionBuilder,
      $$AnnualItemsTableUpdateCompanionBuilder,
      (AnnualItemRow, $$AnnualItemsTableReferences),
      AnnualItemRow,
      PrefetchHooks Function({bool reportId, bool annualVersionsRefs})
    >;
typedef $$AnnualVersionsTableCreateCompanionBuilder =
    AnnualVersionsCompanion Function({
      Value<int> id,
      required int itemId,
      required FlowKind kind,
      required String name,
      required int monthOfYear,
      Value<int?> day,
      required int amountCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });
typedef $$AnnualVersionsTableUpdateCompanionBuilder =
    AnnualVersionsCompanion Function({
      Value<int> id,
      Value<int> itemId,
      Value<FlowKind> kind,
      Value<String> name,
      Value<int> monthOfYear,
      Value<int?> day,
      Value<int> amountCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<int?> validFrom,
      Value<int?> validTo,
    });

final class $$AnnualVersionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $AnnualVersionsTable, AnnualVersionRow> {
  $$AnnualVersionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $AnnualItemsTable _itemIdTable(_$AppDatabase db) =>
      db.annualItems.createAlias('annual_versions__item_id__annual_items__id');

  $$AnnualItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<int>('item_id')!;

    final manager = $$AnnualItemsTableTableManager(
      $_db,
      $_db.annualItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AnnualVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $AnnualVersionsTable> {
  $$AnnualVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FlowKind, FlowKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  $$AnnualItemsTableFilterComposer get itemId {
    final $$AnnualItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.annualItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualItemsTableFilterComposer(
            $db: $db,
            $table: $db.annualItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnualVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnnualVersionsTable> {
  $$AnnualVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  $$AnnualItemsTableOrderingComposer get itemId {
    final $$AnnualItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.annualItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualItemsTableOrderingComposer(
            $db: $db,
            $table: $db.annualItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnualVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnnualVersionsTable> {
  $$AnnualVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FlowKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  $$AnnualItemsTableAnnotationComposer get itemId {
    final $$AnnualItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.annualItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnnualItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.annualItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnnualVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnnualVersionsTable,
          AnnualVersionRow,
          $$AnnualVersionsTableFilterComposer,
          $$AnnualVersionsTableOrderingComposer,
          $$AnnualVersionsTableAnnotationComposer,
          $$AnnualVersionsTableCreateCompanionBuilder,
          $$AnnualVersionsTableUpdateCompanionBuilder,
          (AnnualVersionRow, $$AnnualVersionsTableReferences),
          AnnualVersionRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$AnnualVersionsTableTableManager(
    _$AppDatabase db,
    $AnnualVersionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnnualVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnnualVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnnualVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> itemId = const Value.absent(),
                Value<FlowKind> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> monthOfYear = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => AnnualVersionsCompanion(
                id: id,
                itemId: itemId,
                kind: kind,
                name: name,
                monthOfYear: monthOfYear,
                day: day,
                amountCents: amountCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int itemId,
                required FlowKind kind,
                required String name,
                required int monthOfYear,
                Value<int?> day = const Value.absent(),
                required int amountCents,
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => AnnualVersionsCompanion.insert(
                id: id,
                itemId: itemId,
                kind: kind,
                name: name,
                monthOfYear: monthOfYear,
                day: day,
                amountCents: amountCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                validFrom: validFrom,
                validTo: validTo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$AnnualVersionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (itemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.itemId,
                                referencedTable: $$AnnualVersionsTableReferences
                                    ._itemIdTable(db),
                                referencedColumn:
                                    $$AnnualVersionsTableReferences
                                        ._itemIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AnnualVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnnualVersionsTable,
      AnnualVersionRow,
      $$AnnualVersionsTableFilterComposer,
      $$AnnualVersionsTableOrderingComposer,
      $$AnnualVersionsTableAnnotationComposer,
      $$AnnualVersionsTableCreateCompanionBuilder,
      $$AnnualVersionsTableUpdateCompanionBuilder,
      (AnnualVersionRow, $$AnnualVersionsTableReferences),
      AnnualVersionRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$CardsTableCreateCompanionBuilder =
    CardsCompanion Function({
      Value<int> id,
      required int reportId,
      required String nickname,
      Value<String?> lastDigits,
      required int goalCents,
      Value<int> paymentDay,
      Value<int?> validFrom,
      Value<int?> validTo,
      Value<int> sortOrder,
    });
typedef $$CardsTableUpdateCompanionBuilder =
    CardsCompanion Function({
      Value<int> id,
      Value<int> reportId,
      Value<String> nickname,
      Value<String?> lastDigits,
      Value<int> goalCents,
      Value<int> paymentDay,
      Value<int?> validFrom,
      Value<int?> validTo,
      Value<int> sortOrder,
    });

final class $$CardsTableReferences
    extends BaseReferences<_$AppDatabase, $CardsTable, CardRow> {
  $$CardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('cards__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CardVersionsTable, List<CardVersionRow>>
  _cardVersionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.cardVersions,
    aliasName: 'cards__id__card_versions__card_id',
  );

  $$CardVersionsTableProcessedTableManager get cardVersionsRefs {
    final manager = $$CardVersionsTableTableManager(
      $_db,
      $_db.cardVersions,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardVersionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CardsTableFilterComposer extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> cardVersionsRefs(
    Expression<bool> Function($$CardVersionsTableFilterComposer f) f,
  ) {
    final $$CardVersionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cardVersions,
      getReferencedColumn: (t) => t.cardId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardVersionsTableFilterComposer(
            $db: $db,
            $table: $db.cardVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableOrderingComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goalCents =>
      $composableBuilder(column: $table.goalCents, builder: (column) => column);

  GeneratedColumn<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> cardVersionsRefs<T extends Object>(
    Expression<T> Function($$CardVersionsTableAnnotationComposer a) f,
  ) {
    final $$CardVersionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cardVersions,
      getReferencedColumn: (t) => t.cardId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardVersionsTableAnnotationComposer(
            $db: $db,
            $table: $db.cardVersions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardsTable,
          CardRow,
          $$CardsTableFilterComposer,
          $$CardsTableOrderingComposer,
          $$CardsTableAnnotationComposer,
          $$CardsTableCreateCompanionBuilder,
          $$CardsTableUpdateCompanionBuilder,
          (CardRow, $$CardsTableReferences),
          CardRow,
          PrefetchHooks Function({bool reportId, bool cardVersionsRefs})
        > {
  $$CardsTableTableManager(_$AppDatabase db, $CardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> reportId = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> lastDigits = const Value.absent(),
                Value<int> goalCents = const Value.absent(),
                Value<int> paymentDay = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CardsCompanion(
                id: id,
                reportId: reportId,
                nickname: nickname,
                lastDigits: lastDigits,
                goalCents: goalCents,
                paymentDay: paymentDay,
                validFrom: validFrom,
                validTo: validTo,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int reportId,
                required String nickname,
                Value<String?> lastDigits = const Value.absent(),
                required int goalCents,
                Value<int> paymentDay = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => CardsCompanion.insert(
                id: id,
                reportId: reportId,
                nickname: nickname,
                lastDigits: lastDigits,
                goalCents: goalCents,
                paymentDay: paymentDay,
                validFrom: validFrom,
                validTo: validTo,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$CardsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback:
              ({reportId = false, cardVersionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (cardVersionsRefs) db.cardVersions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (reportId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.reportId,
                                    referencedTable: $$CardsTableReferences
                                        ._reportIdTable(db),
                                    referencedColumn: $$CardsTableReferences
                                        ._reportIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (cardVersionsRefs)
                        await $_getPrefetchedData<
                          CardRow,
                          $CardsTable,
                          CardVersionRow
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences
                              ._cardVersionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(
                                db,
                                table,
                                p0,
                              ).cardVersionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.cardId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardsTable,
      CardRow,
      $$CardsTableFilterComposer,
      $$CardsTableOrderingComposer,
      $$CardsTableAnnotationComposer,
      $$CardsTableCreateCompanionBuilder,
      $$CardsTableUpdateCompanionBuilder,
      (CardRow, $$CardsTableReferences),
      CardRow,
      PrefetchHooks Function({bool reportId, bool cardVersionsRefs})
    >;
typedef $$CardVersionsTableCreateCompanionBuilder =
    CardVersionsCompanion Function({
      Value<int> id,
      required int cardId,
      required String nickname,
      Value<String?> lastDigits,
      required int goalCents,
      Value<int> paymentDay,
      Value<int?> validFrom,
      Value<int?> validTo,
    });
typedef $$CardVersionsTableUpdateCompanionBuilder =
    CardVersionsCompanion Function({
      Value<int> id,
      Value<int> cardId,
      Value<String> nickname,
      Value<String?> lastDigits,
      Value<int> goalCents,
      Value<int> paymentDay,
      Value<int?> validFrom,
      Value<int?> validTo,
    });

final class $$CardVersionsTableReferences
    extends BaseReferences<_$AppDatabase, $CardVersionsTable, CardVersionRow> {
  $$CardVersionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _cardIdTable(_$AppDatabase db) =>
      db.cards.createAlias('card_versions__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<int>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CardVersionsTableFilterComposer
    extends Composer<_$AppDatabase, $CardVersionsTable> {
  $$CardVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardVersionsTableOrderingComposer
    extends Composer<_$AppDatabase, $CardVersionsTable> {
  $$CardVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardVersionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardVersionsTable> {
  $$CardVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get lastDigits => $composableBuilder(
    column: $table.lastDigits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goalCents =>
      $composableBuilder(column: $table.goalCents, builder: (column) => column);

  GeneratedColumn<int> get paymentDay => $composableBuilder(
    column: $table.paymentDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardVersionsTable,
          CardVersionRow,
          $$CardVersionsTableFilterComposer,
          $$CardVersionsTableOrderingComposer,
          $$CardVersionsTableAnnotationComposer,
          $$CardVersionsTableCreateCompanionBuilder,
          $$CardVersionsTableUpdateCompanionBuilder,
          (CardVersionRow, $$CardVersionsTableReferences),
          CardVersionRow,
          PrefetchHooks Function({bool cardId})
        > {
  $$CardVersionsTableTableManager(_$AppDatabase db, $CardVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cardId = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String?> lastDigits = const Value.absent(),
                Value<int> goalCents = const Value.absent(),
                Value<int> paymentDay = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => CardVersionsCompanion(
                id: id,
                cardId: cardId,
                nickname: nickname,
                lastDigits: lastDigits,
                goalCents: goalCents,
                paymentDay: paymentDay,
                validFrom: validFrom,
                validTo: validTo,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int cardId,
                required String nickname,
                Value<String?> lastDigits = const Value.absent(),
                required int goalCents,
                Value<int> paymentDay = const Value.absent(),
                Value<int?> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
              }) => CardVersionsCompanion.insert(
                id: id,
                cardId: cardId,
                nickname: nickname,
                lastDigits: lastDigits,
                goalCents: goalCents,
                paymentDay: paymentDay,
                validFrom: validFrom,
                validTo: validTo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CardVersionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cardId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.cardId,
                                referencedTable: $$CardVersionsTableReferences
                                    ._cardIdTable(db),
                                referencedColumn: $$CardVersionsTableReferences
                                    ._cardIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CardVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardVersionsTable,
      CardVersionRow,
      $$CardVersionsTableFilterComposer,
      $$CardVersionsTableOrderingComposer,
      $$CardVersionsTableAnnotationComposer,
      $$CardVersionsTableCreateCompanionBuilder,
      $$CardVersionsTableUpdateCompanionBuilder,
      (CardVersionRow, $$CardVersionsTableReferences),
      CardVersionRow,
      PrefetchHooks Function({bool cardId})
    >;
typedef $$MonthsTableCreateCompanionBuilder =
    MonthsCompanion Function({
      required int reportId,
      required int monthKey,
      required DateTime generatedAt,
      Value<DateTime?> closedAt,
      Value<int?> investmentDeltaCents,
      Value<int?> closingBalanceCents,
      Value<int> rowid,
    });
typedef $$MonthsTableUpdateCompanionBuilder =
    MonthsCompanion Function({
      Value<int> reportId,
      Value<int> monthKey,
      Value<DateTime> generatedAt,
      Value<DateTime?> closedAt,
      Value<int?> investmentDeltaCents,
      Value<int?> closingBalanceCents,
      Value<int> rowid,
    });

final class $$MonthsTableReferences
    extends BaseReferences<_$AppDatabase, $MonthsTable, MonthRow> {
  $$MonthsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('months__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MonthsTableFilterComposer
    extends Composer<_$AppDatabase, $MonthsTable> {
  $$MonthsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get investmentDeltaCents => $composableBuilder(
    column: $table.investmentDeltaCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get closingBalanceCents => $composableBuilder(
    column: $table.closingBalanceCents,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthsTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthsTable> {
  $$MonthsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get investmentDeltaCents => $composableBuilder(
    column: $table.investmentDeltaCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closingBalanceCents => $composableBuilder(
    column: $table.closingBalanceCents,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthsTable> {
  $$MonthsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get monthKey =>
      $composableBuilder(column: $table.monthKey, builder: (column) => column);

  GeneratedColumn<DateTime> get generatedAt => $composableBuilder(
    column: $table.generatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<int> get investmentDeltaCents => $composableBuilder(
    column: $table.investmentDeltaCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get closingBalanceCents => $composableBuilder(
    column: $table.closingBalanceCents,
    builder: (column) => column,
  );

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthsTable,
          MonthRow,
          $$MonthsTableFilterComposer,
          $$MonthsTableOrderingComposer,
          $$MonthsTableAnnotationComposer,
          $$MonthsTableCreateCompanionBuilder,
          $$MonthsTableUpdateCompanionBuilder,
          (MonthRow, $$MonthsTableReferences),
          MonthRow,
          PrefetchHooks Function({bool reportId})
        > {
  $$MonthsTableTableManager(_$AppDatabase db, $MonthsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> reportId = const Value.absent(),
                Value<int> monthKey = const Value.absent(),
                Value<DateTime> generatedAt = const Value.absent(),
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int?> investmentDeltaCents = const Value.absent(),
                Value<int?> closingBalanceCents = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthsCompanion(
                reportId: reportId,
                monthKey: monthKey,
                generatedAt: generatedAt,
                closedAt: closedAt,
                investmentDeltaCents: investmentDeltaCents,
                closingBalanceCents: closingBalanceCents,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int reportId,
                required int monthKey,
                required DateTime generatedAt,
                Value<DateTime?> closedAt = const Value.absent(),
                Value<int?> investmentDeltaCents = const Value.absent(),
                Value<int?> closingBalanceCents = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MonthsCompanion.insert(
                reportId: reportId,
                monthKey: monthKey,
                generatedAt: generatedAt,
                closedAt: closedAt,
                investmentDeltaCents: investmentDeltaCents,
                closingBalanceCents: closingBalanceCents,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$MonthsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable: $$MonthsTableReferences
                                    ._reportIdTable(db),
                                referencedColumn: $$MonthsTableReferences
                                    ._reportIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MonthsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthsTable,
      MonthRow,
      $$MonthsTableFilterComposer,
      $$MonthsTableOrderingComposer,
      $$MonthsTableAnnotationComposer,
      $$MonthsTableCreateCompanionBuilder,
      $$MonthsTableUpdateCompanionBuilder,
      (MonthRow, $$MonthsTableReferences),
      MonthRow,
      PrefetchHooks Function({bool reportId})
    >;
typedef $$MonthEntriesTableCreateCompanionBuilder =
    MonthEntriesCompanion Function({
      Value<int> id,
      required int reportId,
      required int monthKey,
      required int referenceMonthKey,
      required EntryKind kind,
      required EntrySource source,
      Value<int?> sourceId,
      required String name,
      required int baseCents,
      required int plannedCents,
      Value<int?> actualCents,
      Value<int?> goalCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      required EntryStatus status,
      Value<int?> day,
      Value<String?> note,
      required DateTime updatedAt,
    });
typedef $$MonthEntriesTableUpdateCompanionBuilder =
    MonthEntriesCompanion Function({
      Value<int> id,
      Value<int> reportId,
      Value<int> monthKey,
      Value<int> referenceMonthKey,
      Value<EntryKind> kind,
      Value<EntrySource> source,
      Value<int?> sourceId,
      Value<String> name,
      Value<int> baseCents,
      Value<int> plannedCents,
      Value<int?> actualCents,
      Value<int?> goalCents,
      Value<int?> paidWithCardId,
      Value<bool> isInvestmentMove,
      Value<EntryStatus> status,
      Value<int?> day,
      Value<String?> note,
      Value<DateTime> updatedAt,
    });

final class $$MonthEntriesTableReferences
    extends BaseReferences<_$AppDatabase, $MonthEntriesTable, MonthEntryRow> {
  $$MonthEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('month_entries__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MonthEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $MonthEntriesTable> {
  $$MonthEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get referenceMonthKey => $composableBuilder(
    column: $table.referenceMonthKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryKind, EntryKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<EntrySource, EntrySource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseCents => $composableBuilder(
    column: $table.baseCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get plannedCents => $composableBuilder(
    column: $table.plannedCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualCents => $composableBuilder(
    column: $table.actualCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntryStatus, EntryStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthEntriesTable> {
  $$MonthEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get referenceMonthKey => $composableBuilder(
    column: $table.referenceMonthKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseCents => $composableBuilder(
    column: $table.baseCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get plannedCents => $composableBuilder(
    column: $table.plannedCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualCents => $composableBuilder(
    column: $table.actualCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goalCents => $composableBuilder(
    column: $table.goalCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthEntriesTable> {
  $$MonthEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthKey =>
      $composableBuilder(column: $table.monthKey, builder: (column) => column);

  GeneratedColumn<int> get referenceMonthKey => $composableBuilder(
    column: $table.referenceMonthKey,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EntryKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntrySource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get baseCents =>
      $composableBuilder(column: $table.baseCents, builder: (column) => column);

  GeneratedColumn<int> get plannedCents => $composableBuilder(
    column: $table.plannedCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualCents => $composableBuilder(
    column: $table.actualCents,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goalCents =>
      $composableBuilder(column: $table.goalCents, builder: (column) => column);

  GeneratedColumn<int> get paidWithCardId => $composableBuilder(
    column: $table.paidWithCardId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isInvestmentMove => $composableBuilder(
    column: $table.isInvestmentMove,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EntryStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthEntriesTable,
          MonthEntryRow,
          $$MonthEntriesTableFilterComposer,
          $$MonthEntriesTableOrderingComposer,
          $$MonthEntriesTableAnnotationComposer,
          $$MonthEntriesTableCreateCompanionBuilder,
          $$MonthEntriesTableUpdateCompanionBuilder,
          (MonthEntryRow, $$MonthEntriesTableReferences),
          MonthEntryRow,
          PrefetchHooks Function({bool reportId})
        > {
  $$MonthEntriesTableTableManager(_$AppDatabase db, $MonthEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> reportId = const Value.absent(),
                Value<int> monthKey = const Value.absent(),
                Value<int> referenceMonthKey = const Value.absent(),
                Value<EntryKind> kind = const Value.absent(),
                Value<EntrySource> source = const Value.absent(),
                Value<int?> sourceId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> baseCents = const Value.absent(),
                Value<int> plannedCents = const Value.absent(),
                Value<int?> actualCents = const Value.absent(),
                Value<int?> goalCents = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                Value<EntryStatus> status = const Value.absent(),
                Value<int?> day = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => MonthEntriesCompanion(
                id: id,
                reportId: reportId,
                monthKey: monthKey,
                referenceMonthKey: referenceMonthKey,
                kind: kind,
                source: source,
                sourceId: sourceId,
                name: name,
                baseCents: baseCents,
                plannedCents: plannedCents,
                actualCents: actualCents,
                goalCents: goalCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                status: status,
                day: day,
                note: note,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int reportId,
                required int monthKey,
                required int referenceMonthKey,
                required EntryKind kind,
                required EntrySource source,
                Value<int?> sourceId = const Value.absent(),
                required String name,
                required int baseCents,
                required int plannedCents,
                Value<int?> actualCents = const Value.absent(),
                Value<int?> goalCents = const Value.absent(),
                Value<int?> paidWithCardId = const Value.absent(),
                Value<bool> isInvestmentMove = const Value.absent(),
                required EntryStatus status,
                Value<int?> day = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime updatedAt,
              }) => MonthEntriesCompanion.insert(
                id: id,
                reportId: reportId,
                monthKey: monthKey,
                referenceMonthKey: referenceMonthKey,
                kind: kind,
                source: source,
                sourceId: sourceId,
                name: name,
                baseCents: baseCents,
                plannedCents: plannedCents,
                actualCents: actualCents,
                goalCents: goalCents,
                paidWithCardId: paidWithCardId,
                isInvestmentMove: isInvestmentMove,
                status: status,
                day: day,
                note: note,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MonthEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable: $$MonthEntriesTableReferences
                                    ._reportIdTable(db),
                                referencedColumn: $$MonthEntriesTableReferences
                                    ._reportIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MonthEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthEntriesTable,
      MonthEntryRow,
      $$MonthEntriesTableFilterComposer,
      $$MonthEntriesTableOrderingComposer,
      $$MonthEntriesTableAnnotationComposer,
      $$MonthEntriesTableCreateCompanionBuilder,
      $$MonthEntriesTableUpdateCompanionBuilder,
      (MonthEntryRow, $$MonthEntriesTableReferences),
      MonthEntryRow,
      PrefetchHooks Function({bool reportId})
    >;
typedef $$InvestmentMovesTableCreateCompanionBuilder =
    InvestmentMovesCompanion Function({
      Value<int> id,
      required int reportId,
      required int monthKey,
      Value<int> day,
      required int amountCents,
      Value<String?> note,
    });
typedef $$InvestmentMovesTableUpdateCompanionBuilder =
    InvestmentMovesCompanion Function({
      Value<int> id,
      Value<int> reportId,
      Value<int> monthKey,
      Value<int> day,
      Value<int> amountCents,
      Value<String?> note,
    });

final class $$InvestmentMovesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $InvestmentMovesTable,
          InvestmentMoveRow
        > {
  $$InvestmentMovesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('investment_moves__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$InvestmentMovesTableFilterComposer
    extends Composer<_$AppDatabase, $InvestmentMovesTable> {
  $$InvestmentMovesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentMovesTableOrderingComposer
    extends Composer<_$AppDatabase, $InvestmentMovesTable> {
  $$InvestmentMovesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthKey => $composableBuilder(
    column: $table.monthKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentMovesTableAnnotationComposer
    extends Composer<_$AppDatabase, $InvestmentMovesTable> {
  $$InvestmentMovesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get monthKey =>
      $composableBuilder(column: $table.monthKey, builder: (column) => column);

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get amountCents => $composableBuilder(
    column: $table.amountCents,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$InvestmentMovesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InvestmentMovesTable,
          InvestmentMoveRow,
          $$InvestmentMovesTableFilterComposer,
          $$InvestmentMovesTableOrderingComposer,
          $$InvestmentMovesTableAnnotationComposer,
          $$InvestmentMovesTableCreateCompanionBuilder,
          $$InvestmentMovesTableUpdateCompanionBuilder,
          (InvestmentMoveRow, $$InvestmentMovesTableReferences),
          InvestmentMoveRow,
          PrefetchHooks Function({bool reportId})
        > {
  $$InvestmentMovesTableTableManager(
    _$AppDatabase db,
    $InvestmentMovesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InvestmentMovesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InvestmentMovesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InvestmentMovesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> reportId = const Value.absent(),
                Value<int> monthKey = const Value.absent(),
                Value<int> day = const Value.absent(),
                Value<int> amountCents = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => InvestmentMovesCompanion(
                id: id,
                reportId: reportId,
                monthKey: monthKey,
                day: day,
                amountCents: amountCents,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int reportId,
                required int monthKey,
                Value<int> day = const Value.absent(),
                required int amountCents,
                Value<String?> note = const Value.absent(),
              }) => InvestmentMovesCompanion.insert(
                id: id,
                reportId: reportId,
                monthKey: monthKey,
                day: day,
                amountCents: amountCents,
                note: note,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$InvestmentMovesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable:
                                    $$InvestmentMovesTableReferences
                                        ._reportIdTable(db),
                                referencedColumn:
                                    $$InvestmentMovesTableReferences
                                        ._reportIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$InvestmentMovesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InvestmentMovesTable,
      InvestmentMoveRow,
      $$InvestmentMovesTableFilterComposer,
      $$InvestmentMovesTableOrderingComposer,
      $$InvestmentMovesTableAnnotationComposer,
      $$InvestmentMovesTableCreateCompanionBuilder,
      $$InvestmentMovesTableUpdateCompanionBuilder,
      (InvestmentMoveRow, $$InvestmentMovesTableReferences),
      InvestmentMoveRow,
      PrefetchHooks Function({bool reportId})
    >;
typedef $$SettingsEntriesTableCreateCompanionBuilder =
    SettingsEntriesCompanion Function({
      required int reportId,
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsEntriesTableUpdateCompanionBuilder =
    SettingsEntriesCompanion Function({
      Value<int> reportId,
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

final class $$SettingsEntriesTableReferences
    extends
        BaseReferences<_$AppDatabase, $SettingsEntriesTable, SettingsEntryRow> {
  $$SettingsEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReportsTable _reportIdTable(_$AppDatabase db) =>
      db.reports.createAlias('settings_entries__report_id__reports__id');

  $$ReportsTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<int>('report_id')!;

    final manager = $$ReportsTableTableManager(
      $_db,
      $_db.reports,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SettingsEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableFilterComposer get reportId {
    final $$ReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableFilterComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettingsEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableOrderingComposer get reportId {
    final $$ReportsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableOrderingComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettingsEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsEntriesTable> {
  $$SettingsEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  $$ReportsTableAnnotationComposer get reportId {
    final $$ReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reports,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.reports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettingsEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsEntriesTable,
          SettingsEntryRow,
          $$SettingsEntriesTableFilterComposer,
          $$SettingsEntriesTableOrderingComposer,
          $$SettingsEntriesTableAnnotationComposer,
          $$SettingsEntriesTableCreateCompanionBuilder,
          $$SettingsEntriesTableUpdateCompanionBuilder,
          (SettingsEntryRow, $$SettingsEntriesTableReferences),
          SettingsEntryRow,
          PrefetchHooks Function({bool reportId})
        > {
  $$SettingsEntriesTableTableManager(
    _$AppDatabase db,
    $SettingsEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> reportId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsEntriesCompanion(
                reportId: reportId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int reportId,
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsEntriesCompanion.insert(
                reportId: reportId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SettingsEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable:
                                    $$SettingsEntriesTableReferences
                                        ._reportIdTable(db),
                                referencedColumn:
                                    $$SettingsEntriesTableReferences
                                        ._reportIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SettingsEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsEntriesTable,
      SettingsEntryRow,
      $$SettingsEntriesTableFilterComposer,
      $$SettingsEntriesTableOrderingComposer,
      $$SettingsEntriesTableAnnotationComposer,
      $$SettingsEntriesTableCreateCompanionBuilder,
      $$SettingsEntriesTableUpdateCompanionBuilder,
      (SettingsEntryRow, $$SettingsEntriesTableReferences),
      SettingsEntryRow,
      PrefetchHooks Function({bool reportId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ReportsTableTableManager get reports =>
      $$ReportsTableTableManager(_db, _db.reports);
  $$RecurringItemsTableTableManager get recurringItems =>
      $$RecurringItemsTableTableManager(_db, _db.recurringItems);
  $$RecurringVersionsTableTableManager get recurringVersions =>
      $$RecurringVersionsTableTableManager(_db, _db.recurringVersions);
  $$AnnualItemsTableTableManager get annualItems =>
      $$AnnualItemsTableTableManager(_db, _db.annualItems);
  $$AnnualVersionsTableTableManager get annualVersions =>
      $$AnnualVersionsTableTableManager(_db, _db.annualVersions);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db, _db.cards);
  $$CardVersionsTableTableManager get cardVersions =>
      $$CardVersionsTableTableManager(_db, _db.cardVersions);
  $$MonthsTableTableManager get months =>
      $$MonthsTableTableManager(_db, _db.months);
  $$MonthEntriesTableTableManager get monthEntries =>
      $$MonthEntriesTableTableManager(_db, _db.monthEntries);
  $$InvestmentMovesTableTableManager get investmentMoves =>
      $$InvestmentMovesTableTableManager(_db, _db.investmentMoves);
  $$SettingsEntriesTableTableManager get settingsEntries =>
      $$SettingsEntriesTableTableManager(_db, _db.settingsEntries);
}
