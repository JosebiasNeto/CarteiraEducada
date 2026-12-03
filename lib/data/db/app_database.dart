import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/models.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Reports,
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
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _insertDefaultReport();
    },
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
      if (from < 3) await _addReports(m);
      if (from < 4) await _settleClosedMonths();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _insertDefaultReport() => into(reports).insert(
    ReportsCompanion.insert(
      id: const Value(defaultReportId),
      name: defaultReportName,
      isActive: const Value(true),
    ),
  );

  /// v4: o valor investido passa a vir do que foi executado. O que estava só
  /// previsto num mês fechado já tinha entrado nele pelo fechamento.
  Future<void> _settleClosedMonths() => customStatement(
    "UPDATE month_entries SET status = 'done' WHERE status = 'pending' "
    'AND EXISTS (SELECT 1 FROM months m WHERE m.closed_at IS NOT NULL '
    'AND m.report_id = month_entries.report_id '
    'AND m.month_key = month_entries.month_key)',
  );

  /// v3: tudo o que existe passa a ser do "Relatório padrão".
  Future<void> _addReports(Migrator m) async {
    // Sem isto, recriar `months` esbarraria nos lançamentos. Só funciona fora
    // da transação; o `beforeOpen` liga de novo.
    await customStatement('PRAGMA foreign_keys = OFF');
    await transaction(() async {
      await m.createTable(reports);
      await _insertDefaultReport();
      for (final table in const [
        'recurring_items',
        'annual_items',
        'cards',
        'investment_moves',
      ]) {
        await customStatement(
          'ALTER TABLE $table ADD COLUMN report_id INTEGER '
          'NOT NULL DEFAULT $defaultReportId '
          'REFERENCES reports (id) ON DELETE CASCADE',
        );
      }
      // A chave destas três muda, então elas são recriadas com os dados.
      const owner = Constant(defaultReportId);
      await m.alterTable(
        TableMigration(months, columnTransformer: {months.reportId: owner}),
      );
      await m.alterTable(
        TableMigration(
          monthEntries,
          columnTransformer: {monthEntries.reportId: owner},
        ),
      );
      await m.alterTable(
        TableMigration(
          settingsEntries,
          columnTransformer: {settingsEntries.reportId: owner},
        ),
      );
    });
  }
}
