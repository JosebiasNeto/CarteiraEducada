import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/models.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    RecurringItems,
    RecurringVersions,
    AnnualItems,
    AnnualVersions,
    Cards,
    CardVersions,
    Months,
    MonthEntries,
    InvestmentMoves,
    SettingsEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'carteira_educada'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(recurringVersions);
        await m.createTable(annualVersions);
        await m.createTable(cardVersions);
        await customStatement(
          'ALTER TABLE month_entries '
          'ADD COLUMN reference_month_key INTEGER NOT NULL DEFAULT 0',
        );
        await customStatement(
          'UPDATE month_entries SET reference_month_key = month_key',
        );
        await customStatement('DROP INDEX IF EXISTS month_entries_origin');
        await m.createIndex(monthEntriesOrigin);
        await m.createIndex(monthEntriesMonth);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
