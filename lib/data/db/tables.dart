import 'package:drift/drift.dart';

import '../../domain/models/models.dart';

// Dinheiro sempre em centavos (int). Mês como int `yyyymm`.

/// Receitas e despesas recorrentes do mês base.
@DataClassName('RecurringItemRow')
class RecurringItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<FlowKind>()();
  TextColumn get name => text()();
  IntColumn get amountCents => integer()();
  IntColumn get day => integer().nullable()();
  IntColumn get paidWithCardId => integer().nullable()();
  BoolColumn get isInvestmentMove =>
      boolean().withDefault(const Constant(false))();
  IntColumn get validFrom => integer().nullable()();
  IntColumn get validTo => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Itens anuais: entram inteiros no mês deles.
@DataClassName('AnnualItemRow')
class AnnualItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<FlowKind>()();
  TextColumn get name => text()();
  IntColumn get monthOfYear => integer()();
  IntColumn get day => integer().nullable()();
  IntColumn get amountCents => integer()();
  IntColumn get paidWithCardId => integer().nullable()();
  BoolColumn get isInvestmentMove =>
      boolean().withDefault(const Constant(false))();
  IntColumn get validFrom => integer().nullable()();
  IntColumn get validTo => integer().nullable()();
}

/// Cartões de crédito com meta e dia de pagamento.
@DataClassName('CardRow')
class Cards extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nickname => text()();
  TextColumn get lastDigits => text().withLength(max: 4).nullable()();
  IntColumn get goalCents => integer()();
  IntColumn get paymentDay => integer()();
  IntColumn get validFrom => integer().nullable()();
  IntColumn get validTo => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Meses gravados. Mês sem linha aqui é projeção (calculado na hora).
@DataClassName('MonthRow')
class Months extends Table {
  IntColumn get monthKey => integer()();
  DateTimeColumn get generatedAt => dateTime()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  IntColumn get investmentDeltaCents => integer().nullable()();
  IntColumn get closingBalanceCents => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {monthKey};
}

/// Lançamentos de cada mês gravado.
@TableIndex(
  name: 'month_entries_origin',
  columns: {#monthKey, #source, #sourceId},
  unique: true,
)
@DataClassName('MonthEntryRow')
class MonthEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get monthKey => integer().references(Months, #monthKey)();
  TextColumn get kind => textEnum<EntryKind>()();
  TextColumn get source => textEnum<EntrySource>()();

  /// Nulo em avulsos e ajustes (o índice único não os bloqueia).
  IntColumn get sourceId => integer().nullable()();
  TextColumn get name => text()();
  IntColumn get baseCents => integer()();
  IntColumn get plannedCents => integer()();
  IntColumn get actualCents => integer().nullable()();
  IntColumn get goalCents => integer().nullable()();
  IntColumn get paidWithCardId => integer().nullable()();
  BoolColumn get isInvestmentMove =>
      boolean().withDefault(const Constant(false))();
  TextColumn get status => textEnum<EntryStatus>()();
  IntColumn get day => integer().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Movimentos diretos no investimento (no MVP, só rendimentos).
@DataClassName('InvestmentMoveRow')
class InvestmentMoves extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get monthKey => integer()();
  IntColumn get day => integer()();
  IntColumn get amountCents => integer()();
  TextColumn get note => text().nullable()();
}

/// Configurações em chave/valor.
@DataClassName('SettingsEntryRow')
class SettingsEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
