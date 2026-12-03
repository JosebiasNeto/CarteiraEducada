import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/repositories/finance_repository.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/backup_import.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);
const feb = MonthKey(2027, 2);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FinanceRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = FinanceRepository(db, today: () => dec);
  });

  tearDown(() => db.close());

  Future<void> seedBase() async {
    await repo.saveRecurring(
      const RecurringItem(
        id: 0,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 500000,
        day: 5,
      ),
    );
    await repo.saveCard(
      const CreditCard(
        id: 0,
        nickname: 'Azul',
        goalCents: 80000,
        paymentDay: 10,
      ),
    );
  }

  test('bootstrap grava o primeiro mês e o mês atual', () async {
    await repo.bootstrap();
    final settings = await repo.readSettings();
    expect(settings.firstMonth, dec);
    expect(settings.onboardingCompleted, isFalse);
    expect((await repo.readMonths()).map((m) => m.monthKey), [dec]);
  });

  test('ensureMonth é idempotente', () async {
    await seedBase();
    await repo.ensureMonth(jan);
    await repo.ensureMonth(jan);
    expect((await repo.readEntries(jan)).length, 2);
  });

  test('mês base novo entra no mês aberto gravado', () async {
    await repo.bootstrap();
    await seedBase();
    final entries = await repo.readEntries(dec);
    expect(entries.map((e) => e.name), containsAll(['Salário', 'Azul']));
  });

  test('editar mês futuro (projeção) grava o mês', () async {
    await repo.bootstrap();
    await seedBase();
    final projected = await repo.generateProjection(jan);
    final salary = projected.singleWhere((e) => e.name == 'Salário');
    await repo.saveEntry(salary.copyWith(plannedCents: 520000));
    final saved = await repo.readEntries(jan);
    expect(saved.length, 2);
    expect(saved.singleWhere((e) => e.name == 'Salário').plannedCents, 520000);
  });

  test('mudança no mês base preserva lançamento alterado', () async {
    await repo.bootstrap();
    await seedBase();
    final salary = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    await repo.saveEntry(salary.copyWith(status: EntryStatus.done));
    await repo.saveRecurring(
      RecurringItem(
        id: salary.sourceId!,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 600000,
        day: 5,
      ),
    );
    final after = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    expect(after.plannedCents, 500000);
  });

  test('D6: editar mês base com applyFrom futuro não altera meses anteriores', () async {
    await repo.bootstrap();
    await seedBase();
    await repo.ensureMonth(jan);
    final salary = (await repo.readRecurring()).single;

    await repo.saveRecurring(
      RecurringItem(
        id: salary.id,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 600000,
        day: 5,
      ),
      applyFrom: jan,
    );

    final decSalary = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    final janSalary = (await repo.readEntries(
      jan,
    )).singleWhere((e) => e.name == 'Salário');
    final febProjection = (await repo.generateProjection(
      feb,
    )).singleWhere((e) => e.name == 'Salário');
    final novProjection = (await repo.generateProjection(
      nov,
    )).singleWhere((e) => e.name == 'Salário');

    expect(novProjection.plannedCents, 500000);
    expect(decSalary.plannedCents, 500000);
    expect(janSalary.plannedCents, 600000);
    expect(febProjection.plannedCents, 600000);
  });

  test('D6: encerrar item a partir de janeiro mantém dezembro e remove janeiro', () async {
    await repo.bootstrap();
    await seedBase();
    await repo.ensureMonth(jan);
    final salary = (await repo.readRecurring()).single;

    await repo.archiveRecurring(salary, endFrom: jan);

    expect(
      (await repo.readEntries(dec)).any((e) => e.name == 'Salário'),
      isTrue,
    );
    expect(
      (await repo.readEntries(jan)).any((e) => e.name == 'Salário'),
      isFalse,
    );
  });

  test('mover pagamento para o mês seguinte preserva origem e evita duplicar', () async {
    await repo.bootstrap();
    await seedBase();
    final decSalary = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');

    await repo.moveEntry(decSalary, jan);

    final decAfter = await repo.readEntries(dec);
    final janAfter = await repo.readEntries(jan);
    expect(decAfter.any((e) => e.name == 'Salário'), isFalse);
    final janSalaries = janAfter.where((e) => e.name == 'Salário').toList();
    expect(janSalaries.length, 2);
    expect(janSalaries.where((e) => e.isMoved).single.referenceMonthKey, dec);

    // Editar o mês base depois não deve regerar Salário em dezembro.
    final baseSalary = (await repo.readRecurring()).single;
    await repo.saveRecurring(
      RecurringItem(
        id: baseSalary.id,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 550000,
        day: 5,
      ),
      applyFrom: dec,
    );
    expect(
      (await repo.readEntries(dec)).any((e) => e.name == 'Salário'),
      isFalse,
    );
  });

  test('mover item de mês fechado reabre origem e meses fechados depois', () async {
    await repo.bootstrap();
    await seedBase();
    await repo.closeMonth(dec, deltaCents: 1, closingBalanceCents: 1);
    await repo.ensureMonth(jan);
    await repo.closeMonth(jan, deltaCents: 1, closingBalanceCents: 1);

    final decSalary = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    final reopened = await repo.moveEntry(decSalary, jan);
    expect(reopened, [dec, jan]);
    expect((await repo.readMonths()).any((m) => m.isClosed), isFalse);
  });

  test('editar mês fechado reabre ele e os seguintes', () async {
    await repo.bootstrap();
    await seedBase();
    await repo.closeMonth(dec, deltaCents: 1, closingBalanceCents: 1);
    await repo.ensureMonth(jan);
    await repo.closeMonth(jan, deltaCents: 1, closingBalanceCents: 1);
    final entry = (await repo.readEntries(dec)).first;
    final reopened = await repo.saveEntry(
      entry.copyWith(status: EntryStatus.done),
    );
    expect(reopened, [dec, jan]);
    expect((await repo.readMonths()).any((m) => m.isClosed), isFalse);
  });

  test('avulso, rendimento e exclusão de rendimento em mês fechado', () async {
    await repo.bootstrap();
    await repo.addEntry(
      const MonthEntry(
        monthKey: jan,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Viagem',
        baseCents: 300000,
        plannedCents: 300000,
        day: 20,
      ),
    );
    expect((await repo.readEntries(jan)).single.name, 'Viagem');
    await repo.addYield(dec, 31, 1500, note: 'CDB');
    final moves = await repo.watchMoves().first;
    expect(moves.single.amountCents, 1500);
    expect(moves.single.note, 'CDB');

    await repo.closeMonth(dec, deltaCents: 0, closingBalanceCents: 1500);
    final reopened = await repo.deleteYield(moves.single);
    expect(reopened, [dec]);
    expect(await repo.watchMoves().first, isEmpty);
  });

  test('onboarding salva investimento, cartões e despesas vinculadas', () async {
    await repo.bootstrap();
    await repo.completeOnboarding(
      initialInvestmentCents: 1200000,
      cards: const [
        CreditCard(
          id: -1,
          nickname: 'Roxinho',
          lastDigits: '9999',
          goalCents: 150000,
          paymentDay: 12,
        ),
      ],
      recurring: const [
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: 'Salário',
          amountCents: 600000,
          day: 5,
        ),
        RecurringItem(
          id: 0,
          kind: FlowKind.expense,
          name: 'Streaming',
          amountCents: 5000,
          day: 8,
          paidWithCardId: -1,
        ),
      ],
    );
    final settings = await repo.readSettings();
    expect(settings.onboardingCompleted, isTrue);
    expect(settings.initialInvestmentCents, 1200000);
    final cards = await repo.readCards();
    final entries = await repo.readEntries(dec);
    final streaming = entries.singleWhere((e) => e.name == 'Streaming');
    expect(streaming.paidWithCardId, cards.single.id);
    expect(entries.any((e) => e.name == 'Roxinho •9999'), isTrue);
  });

  test('backup JSON ida e volta restaura todo o banco fielmente', () async {
    await repo.bootstrap();
    await repo.completeOnboarding(
      initialInvestmentCents: 500000,
      cards: const [
        CreditCard(
          id: -1,
          nickname: 'Azul',
          goalCents: 80000,
          paymentDay: 10,
        ),
      ],
      recurring: const [
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: 'Salário',
          amountCents: 500000,
          day: 5,
        ),
      ],
    );
    final salary = (await repo.readRecurring()).single;
    await repo.saveRecurring(
      RecurringItem(
        id: salary.id,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 550000,
        day: 5,
      ),
      applyFrom: jan,
    );
    await repo.addYield(dec, 20, 7500, note: 'CDI');
    final decCard = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.kind == EntryKind.card);
    await repo.moveEntry(decCard, jan);

    final exported = encodeBackupJson(await repo.exportBackupData());
    final parsed = parseAndValidateBackup(exported) as BackupParseSuccess;

    // Restaura num banco completamente novo.
    final db2 = AppDatabase(NativeDatabase.memory());
    addTearDown(db2.close);
    final repo2 = FinanceRepository(db2, today: () => dec);
    await repo2.restoreBackupData(parsed.data);

    final s2 = await repo2.readSettings();
    expect(s2.initialInvestmentCents, 500000);
    expect(s2.onboardingCompleted, isTrue);
    expect((await repo2.readRecurring()).single.versions.length, 2);
    expect((await repo2.watchMoves().first).single.amountCents, 7500);
    final jan2 = await repo2.readEntries(jan);
    expect(jan2.where((e) => e.kind == EntryKind.card).length, 2);
    expect(
      jan2.where((e) => e.isMoved).single.referenceMonthKey,
      dec,
    );
  });

  test('arquivo da IA: reimportar não muda nada e cartão novo é gravado', () async {
    await repo.bootstrap();
    await repo.completeOnboarding(
      initialInvestmentCents: 500000,
      cards: const [
        CreditCard(id: -1, nickname: 'Azul', goalCents: 80000, paymentDay: 31),
      ],
      recurring: const [
        RecurringItem(
          id: 0,
          kind: FlowKind.expense,
          name: 'Streaming',
          amountCents: 4000,
          paidWithCardId: -1,
        ),
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: 'Bico',
          amountCents: 10000,
        ),
      ],
    );
    final bico = (await repo.readRecurring()).last;
    await repo.archiveRecurring(bico);
    final invoice = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.kind == EntryKind.card);
    await repo.moveEntry(invoice, jan);

    Future<BackupImport> preview(String json) async {
      final current = await repo.exportBackupData();
      final parsed = parseAndValidateBackup(json, current: current, today: dec);
      return planImport(
        current: current,
        incoming: (parsed as BackupParseSuccess).data,
        today: dec,
      );
    }

    final same = await preview(encodeBackupJson(await repo.exportBackupData()));
    expect(same.changes, isEmpty);

    final plan = await preview(
      '{"cartoes": [{"id": 1}, {"id": null, "apelido": "Verde", '
      '"metaCentavos": 30000, "diaPagamento": 8}]}',
    );
    await repo.restoreBackupData(plan.data);
    expect((await repo.readCards()).map((c) => c.nickname), ['Azul', 'Verde']);
    expect(
      (await repo.readEntries(dec)).where((e) => e.name == 'Verde').single.day,
      8,
    );
    // O que foi gravado é exatamente o que a prévia mostrou.
    expect(diffBackups(plan.data, await repo.exportBackupData()), isEmpty);
  });

  test('migração de banco v1 para v2 preserva dados e permite mover itens', () async {
    final upgraded = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA user_version = 1;');
          rawDb.execute('''
            CREATE TABLE recurring_items (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              kind TEXT NOT NULL,
              name TEXT NOT NULL,
              amount_cents INTEGER NOT NULL,
              day INTEGER NULL,
              paid_with_card_id INTEGER NULL,
              is_investment_move INTEGER NOT NULL DEFAULT 0,
              valid_from INTEGER NULL,
              valid_to INTEGER NULL,
              sort_order INTEGER NOT NULL DEFAULT 0
            );
          ''');
          rawDb.execute('''
            CREATE TABLE annual_items (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              kind TEXT NOT NULL,
              name TEXT NOT NULL,
              month_of_year INTEGER NOT NULL,
              day INTEGER NULL,
              amount_cents INTEGER NOT NULL,
              paid_with_card_id INTEGER NULL,
              is_investment_move INTEGER NOT NULL DEFAULT 0,
              valid_from INTEGER NULL,
              valid_to INTEGER NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE cards (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              nickname TEXT NOT NULL,
              last_digits TEXT NULL,
              goal_cents INTEGER NOT NULL,
              payment_day INTEGER NOT NULL,
              valid_from INTEGER NULL,
              valid_to INTEGER NULL,
              sort_order INTEGER NOT NULL DEFAULT 0
            );
          ''');
          rawDb.execute('''
            CREATE TABLE months (
              month_key INTEGER NOT NULL PRIMARY KEY,
              generated_at INTEGER NOT NULL,
              closed_at INTEGER NULL,
              investment_delta_cents INTEGER NULL,
              closing_balance_cents INTEGER NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE month_entries (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              month_key INTEGER NOT NULL REFERENCES months(month_key),
              kind TEXT NOT NULL,
              source TEXT NOT NULL,
              source_id INTEGER NULL,
              name TEXT NOT NULL,
              base_cents INTEGER NOT NULL,
              planned_cents INTEGER NOT NULL,
              actual_cents INTEGER NULL,
              goal_cents INTEGER NULL,
              paid_with_card_id INTEGER NULL,
              is_investment_move INTEGER NOT NULL DEFAULT 0,
              status TEXT NOT NULL,
              day INTEGER NULL,
              note TEXT NULL,
              updated_at INTEGER NOT NULL
            );
          ''');
          rawDb.execute(
            'CREATE UNIQUE INDEX month_entries_origin '
            'ON month_entries (month_key, source, source_id);',
          );
          rawDb.execute('''
            CREATE TABLE investment_moves (
              id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
              month_key INTEGER NOT NULL,
              day INTEGER NOT NULL,
              amount_cents INTEGER NOT NULL,
              note TEXT NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE settings_entries (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL
            );
          ''');
          rawDb.execute(
            "INSERT INTO recurring_items (id, kind, name, amount_cents, day) "
            "VALUES (1, 'income', 'Salário', 500000, 5);",
          );
          rawDb.execute(
            'INSERT INTO months (month_key, generated_at) VALUES (202612, 1796083200);',
          );
          rawDb.execute(
            "INSERT INTO month_entries (month_key, kind, source, source_id, name, "
            "base_cents, planned_cents, status, day, updated_at) "
            "VALUES (202612, 'income', 'recurring', 1, 'Salário', 500000, 500000, 'pending', 5, 1796083200);",
          );
          rawDb.execute(
            "INSERT INTO settings_entries (key, value) VALUES ('firstMonth', '202612');",
          );
        },
      ),
    );
    addTearDown(upgraded.close);

    final upgradedRepo = FinanceRepository(upgraded, today: () => dec);
    await upgradedRepo.bootstrap();
    // Usuário já tinha dados na v1 -> onboarding é marcado como concluído.
    expect((await upgradedRepo.readSettings()).onboardingCompleted, isTrue);

    final decEntry = (await upgradedRepo.readEntries(dec)).single;
    expect(decEntry.isMoved, isFalse);

    // Consegue mover o lançamento migrado para janeiro sem colisão de índice único.
    await upgradedRepo.moveEntry(decEntry, jan);
    final janEntries = await upgradedRepo.readEntries(jan);
    expect(janEntries.length, 2);
    expect(janEntries.where((e) => e.isMoved).single.referenceMonthKey, dec);
  });
}
