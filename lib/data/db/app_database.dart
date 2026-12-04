import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../domain/models/models.dart';
import '../../domain/rules/card_expenses.dart';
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
  int get schemaVersion => 5;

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
      if (from < 5) await _moveCardsOutOfExpenses();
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

  /// v5: cartão cadastrado como despesa fixa passa para os cartões, com o
  /// histórico e os lançamentos dele. Nenhum valor muda. Equivale a
  /// `separateCards`, usado na importação.
  Future<void> _moveCardsOutOfExpenses() => transaction(() async {
    final cards = await customSelect(
      'SELECT report_id, nickname FROM cards',
    ).get();
    const attached = 'paid_with_card_id IS NOT NULL OR is_investment_move = 1';
    final items = await customSelect(
      "SELECT id, report_id, name FROM recurring_items WHERE kind = 'expense' "
      'AND NOT ($attached) '
      'AND id NOT IN (SELECT item_id FROM recurring_versions WHERE $attached) '
      'AND id NOT IN (SELECT source_id FROM month_entries '
      "WHERE source = 'recurring' AND source_id IS NOT NULL AND ($attached))",
    ).get();
    for (final item in items) {
      final id = item.read<int>('id');
      final isCard = isCardExpenseName(item.read<String>('name'), [
        for (final c in cards)
          if (c.read<int>('report_id') == item.read<int>('report_id'))
            c.read<String>('nickname'),
      ]);
      if (!isCard) continue;
      final cardId = await customInsert(
        'INSERT INTO cards (report_id, nickname, goal_cents, payment_day, '
        'valid_from, valid_to, sort_order) SELECT report_id, name, '
        'amount_cents, COALESCE(day, 1), valid_from, valid_to, sort_order '
        'FROM recurring_items WHERE id = ?',
        variables: [Variable(id)],
      );
      for (final sql in [
        'INSERT INTO card_versions (card_id, nickname, goal_cents, '
            'payment_day, valid_from, valid_to) SELECT $cardId, name, '
            'amount_cents, COALESCE(day, 1), valid_from, valid_to '
            'FROM recurring_versions WHERE item_id = $id ORDER BY id',
        "UPDATE month_entries SET kind = 'card', source = 'card', "
            'source_id = $cardId, goal_cents = base_cents '
            "WHERE source = 'recurring' AND source_id = $id",
        'DELETE FROM recurring_versions WHERE item_id = $id',
        'DELETE FROM recurring_items WHERE id = $id',
      ]) {
        await customStatement(sql);
      }
    }
  });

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
