import 'dart:io';

import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/repositories/finance_repository.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/backup_import.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FinanceRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = FinanceRepository(db, today: () => dec);
    await repo.bootstrap();
    await repo.completeOnboarding(
      initialInvestmentCents: 500000,
      cards: const [
        CreditCard(id: -1, nickname: 'Azul', goalCents: 80000, paymentDay: 10),
      ],
      recurring: const [
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: 'Salário',
          amountCents: 500000,
          day: 5,
        ),
        RecurringItem(
          id: 0,
          kind: FlowKind.expense,
          name: 'Streaming',
          amountCents: 4000,
          day: 8,
          paidWithCardId: -1,
        ),
      ],
    );
    await repo.saveAnnual(
      const AnnualItem(
        id: 0,
        kind: FlowKind.expense,
        name: 'IPVA',
        monthOfYear: 1,
        amountCents: 180000,
      ),
    );
    await repo.addMove(dec, 20, 7500);
  });

  tearDown(() => db.close());

  /// Importa o texto como a tela faz, sem tornar o relatório ativo.
  Future<int> import(String json, {String name = 'Importado'}) {
    final parsed = parseAndValidateBackup(json, today: dec);
    final plan = planReport(
      name: name,
      incoming: (parsed as BackupParseSuccess).data,
      today: dec,
    );
    return repo.createReport(plan.name, plan.data);
  }

  /// Conteúdo do relatório ativo sem os ids, que são próprios de cada um.
  Future<String> content() async =>
      encodeBackupJson(await repo.exportBackupData())
          .replaceAll(RegExp(r'"(id|origemId|cartaoId|pagoNoCartaoId)":\d+'), '')
          .replaceAll(RegExp(r'"nomeRelatorio": .*'), '');

  Future<int> countAll() async {
    var total = 0;
    for (final table in db.allTables) {
      final row = await db
          .customSelect('SELECT COUNT(*) AS n FROM ${table.actualTableName}')
          .getSingle();
      total += row.read<int>('n');
    }
    return total;
  }

  test('começa com o Relatório padrão ativo', () async {
    final report = (await repo.readReports()).single;
    expect(report.name, 'Relatório padrão');
    expect((report.id, report.isActive), (defaultReportId, true));
  });

  test('importar cria um relatório novo e completo, sem tocar no ativo', () async {
    final before = await content();
    final id = await import(encodeBackupJson(await repo.exportBackupData()));
    expect((await repo.readActiveReport()).id, defaultReportId);
    expect(await content(), before);

    await repo.selectReport(id);
    expect(await content(), before);
    // As ligações apontam para o cartão do próprio relatório.
    final card = (await repo.readCards()).single;
    final entries = await repo.readEntries(dec);
    final streaming = entries.singleWhere((e) => e.name == 'Streaming');
    expect(streaming.paidWithCardId, card.id);
    expect(entries.singleWhere((e) => e.name == 'Azul').sourceId, card.id);
    expect((await repo.readRecurring()).last.paidWithCardId, card.id);
  });

  test('arquivo parcial não herda nada de outro relatório', () async {
    final id = await import(
      '{"cartoes": [{"apelido": "Verde", "metaCentavos": 1, "diaPagamento": 8}]}',
    );
    await repo.selectReport(id);
    expect((await repo.readCards()).single.nickname, 'Verde');
    expect(await repo.readRecurring(), isEmpty);
    expect(await repo.readAnnual(), isEmpty);
    expect((await repo.readEntries(dec)).single.name, 'Verde');
    final settings = await repo.readSettings();
    expect(settings.initialInvestmentCents, 0);
    expect(settings.onboardingCompleted, isTrue);
  });

  test('editar um relatório não muda o outro', () async {
    final id = await import(encodeBackupJson(await repo.exportBackupData()));
    final before = await content();
    await repo.selectReport(id);

    final salary = (await repo.readRecurring()).first;
    await repo.saveRecurring(
      RecurringItem(
        id: salary.id,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 900000,
        day: 5,
      ),
    );
    await repo.saveCard(
      const CreditCard(id: 0, nickname: 'X', goalCents: 1, paymentDay: 1),
    );
    await repo.archiveAnnual((await repo.readAnnual()).single);
    await repo.setInitialInvestment(1, nov);
    await repo.addMove(dec, 1, 1);
    final invoice = (await repo.readEntries(
      dec,
    )).firstWhere((e) => e.kind == EntryKind.card);
    await repo.moveEntry(invoice, jan);
    expect(await content(), isNot(before));

    await repo.selectReport(defaultReportId);
    expect(await content(), before);
    expect(await repo.readMonths(), [dec]);
  });

  test('trocar de relatório atualiza as leituras reativas', () async {
    final id = await import('{"cartoes": []}');
    final names = repo.watchCards().map((l) => l.map((c) => c.nickname).join());
    final entries = repo.watchEntries(dec).map((l) => l.length);
    final moves = repo.watchMoves().map((l) => l.length);
    final initial = repo.watchSettings().map((s) => s.initialInvestmentCents);
    final expectations = [
      expectLater(names, emitsInOrder(['Azul', ''])),
      expectLater(entries, emitsInOrder([3, 0])),
      expectLater(moves, emitsInOrder([1, 0])),
      expectLater(initial, emitsInOrder([500000, 0])),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await repo.selectReport(id);
    await Future.wait(expectations);
  });

  test('nome repetido ganha sufixo ao importar e ao renomear', () async {
    await import('{"cartoes": []}', name: 'Casa');
    final second = await import('{"cartoes": []}', name: 'Casa');
    Future<List<String>> names() async =>
        (await repo.readReports()).map((r) => r.name).toList();
    expect(await names(), ['Relatório padrão', 'Casa', 'Casa (2)']);
    await repo.renameReport(defaultReportId, 'Casa');
    expect(await names(), ['Casa (3)', 'Casa', 'Casa (2)']);
    await repo.renameReport(second, 'Casa (2)');
    expect((await names()).last, 'Casa (2)');
  });

  test('excluir o ativo passa para outro e apaga só os dados dele', () async {
    final rows = await countAll();
    final before = await content();
    final id = await import(encodeBackupJson(await repo.exportBackupData()));
    await repo.selectReport(id);
    await repo.deleteReport(id);
    expect((await repo.readReports()).single.id, defaultReportId);
    expect((await repo.readActiveReport()).id, defaultReportId);
    expect(await content(), before);
    expect(await countAll(), rows);
  });

  test('o padrão pode ser excluído, e o primeiro dos outros vira o ativo', () async {
    final first = await import(
      '{"cartoes": [{"apelido": "Verde", "metaCentavos": 1, "diaPagamento": 8}]}',
    );
    await import('{"cartoes": []}');
    await repo.deleteReport(defaultReportId);
    expect(await repo.readReports(), hasLength(2));
    expect((await repo.readActiveReport()).id, first);
    expect((await repo.readCards()).single.nickname, 'Verde');
    expect((await repo.readEntries(dec)).single.name, 'Verde');
  });

  test('excluir um relatório que não é o ativo mantém o ativo', () async {
    final id = await import('{"cartoes": []}');
    await repo.selectReport(id);
    await repo.deleteReport(defaultReportId);
    expect((await repo.readReports()).single.id, id);
    expect((await repo.readActiveReport()).id, id);
  });

  test('excluir o único deixa um Relatório padrão novo e vazio', () async {
    await repo.renameReport(defaultReportId, 'Casa');
    await repo.deleteReport(defaultReportId);
    final report = (await repo.readReports()).single;
    expect((report.name, report.isActive), ('Relatório padrão', true));
    expect(report.id, isNot(defaultReportId));
    expect(await repo.readCards(), isEmpty);
    expect(await repo.readEntries(dec), isEmpty);
    final settings = await repo.readSettings();
    expect(settings.initialInvestmentCents, 0);
    expect(settings.onboardingCompleted, isFalse);
    // Sobram só o relatório, o mês atual, o primeiro mês e a data de início.
    expect(await countAll(), 4);
  });

  test('fatura de cartão que não veio não se liga a um cartão futuro', () async {
    final exported = await repo.exportBackupData();
    final withoutCard = BackupData(
      appVersion: exported.appVersion,
      settings: exported.settings,
      recurringItems: const [],
      annualItems: const [],
      cards: const [],
      months: exported.months,
      entries: exported.entries,
      investmentMoves: const [],
    );
    await repo.selectReport(await repo.createReport('Sem cartão', withoutCard));
    final invoice = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.kind == EntryKind.card);
    final newCard = await repo.saveCard(
      const CreditCard(id: 0, nickname: 'Novo', goalCents: 1, paymentDay: 1),
    );
    expect(invoice.sourceId, isNot(newCard));
  });

  test('migração da 0.6.1 (v3 → v4): nada se perde e o investido não muda', () async {
    final upgraded = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(File('test/fixtures/banco_0_6_1.sql').readAsStringSync())
          ..execute('PRAGMA user_version = 3'),
      ),
    );
    addTearDown(upgraded.close);
    final migrated = FinanceRepository(upgraded, today: () => dec);

    expect(await migrated.readMonths(), [nov, dec, jan]);
    expect(await migrated.readRecurring(), hasLength(4));
    expect((await migrated.readCards()).single.goalCents, 100000);
    expect((await migrated.readAnnual()).single.name, 'IPVA');

    // Novembro estava fechado: o previsto vira executado; o removido, não.
    final november = await migrated.readEntries(nov);
    expect(november, hasLength(6));
    for (final e in november) {
      expect(e.isDone, e.name != 'Multa', reason: e.name);
    }
    // Dezembro e janeiro estavam abertos e continuam como estavam.
    final open = [
      ...await migrated.readEntries(dec),
      ...await migrated.readEntries(jan),
    ];
    expect(open, hasLength(11));
    expect(open.map((e) => e.status), everyElement(EntryStatus.pending));
    expect(
      open.firstWhere((e) => e.kind == EntryKind.card).actualCents,
      35000,
    );

    final ledger = InvestmentLedger(
      settings: await migrated.readSettings(),
      entries: await migrated.watchDoneEntries().first,
      moves: await migrated.watchMoves().first,
    );
    // Saldo que a 0.6.1 mostrava com os mesmos dados.
    expect(ledger.balanceAtEndOf(nov), 1217500);
    expect(ledger.balanceAtEndOf(dec), 1217500);
    expect(
      await upgraded.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });

  test('migração v4 → v5: cartão em despesas fixas vira cartão, sem perdas', () async {
    final upgraded = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(File('test/fixtures/banco_0_6_1.sql').readAsStringSync())
          ..execute(_misplacedCard)
          ..execute('PRAGMA user_version = 4'),
      ),
    );
    addTearDown(upgraded.close);
    final migrated = FinanceRepository(upgraded, today: () => dec);

    expect((await migrated.readRecurring()).map((r) => r.name), [
      'Salário',
      'Aluguel',
      'Streaming',
      'Aporte',
    ]);
    final card = (await migrated.readCards()).last;
    expect((card.nickname, card.paymentDay), ('Cartão Azul', 12));
    expect(card.versions.map((v) => (v.goalCents, v.validFrom, v.validTo)), [
      (70000, null, nov),
      (80000, dec, null),
    ]);

    final november = (await migrated.readEntries(
      nov,
    )).singleWhere((e) => e.name == 'Cartão Azul');
    expect((november.kind, november.sourceId), (EntryKind.card, card.id));
    expect((november.valueCents, november.goalCents), (65000, 70000));
    expect((november.isDone, november.note), (true, 'pix'));

    // O mês base continua atualizando a fatura, sem criar outra.
    await migrated.bootstrap();
    await migrated.saveCard(
      CreditCard(
        id: card.id,
        nickname: card.nickname,
        goalCents: 90000,
        paymentDay: 12,
      ),
    );
    final december = (await migrated.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Cartão Azul');
    expect(december.plannedCents, 90000);
    expect(
      await upgraded.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });

  test('migração v2 → v3: tudo vira o Relatório padrão, sem perder dados', () async {
    final upgraded = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _schemaV2) {
            raw.execute(sql);
          }
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
    addTearDown(upgraded.close);
    final migrated = FinanceRepository(upgraded, today: () => dec);

    // Antes do bootstrap: só o que a migração trouxe.
    final report = await migrated.readActiveReport();
    expect((report.id, report.name), (defaultReportId, 'Relatório padrão'));
    final settings = await migrated.readSettings();
    expect(settings.firstMonth, nov);
    expect(settings.initialInvestmentCents, 100000);
    expect(settings.onboardingCompleted, isTrue);
    expect((await migrated.readCards()).single.versions.single.goalCents, 80000);
    final rent = (await migrated.readRecurring()).single;
    expect(rent.versions.map((v) => v.amountCents), [190000, 200000]);
    expect((await migrated.readAnnual()).single.versions, hasLength(1));
    expect(await migrated.readMonths(), [nov, dec]);
    final entry = (await migrated.readEntries(dec)).single;
    expect((entry.id, entry.actualCents, entry.note), (7, 195000, 'pix'));
    expect((await migrated.watchMoves().first).single.amountCents, 500);

    expect(
      await upgraded.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
    final indexes = await upgraded
        .customSelect(
          "SELECT name FROM sqlite_schema WHERE type = 'index' "
          "AND name LIKE 'month_entries%' ORDER BY name",
        )
        .get();
    expect(indexes.map((r) => r.read<String>('name')), [
      'month_entries_month',
      'month_entries_origin',
    ]);

    // O banco migrado aceita outro relatório com os mesmos meses.
    await migrated.bootstrap();
    final id = await migrated.createReport(
      'Cópia',
      await migrated.exportBackupData(),
    );
    await migrated.selectReport(id);
    expect(await migrated.readEntries(dec), isNotEmpty);
    await migrated.deleteReport(id);
    expect((await migrated.readEntries(dec)).map((e) => e.id), contains(7));
  });
}

/// Um cartão cadastrado como despesa fixa, já pago em novembro.
const _misplacedCard = '''
INSERT INTO recurring_items VALUES(5,1,'expense','Cartão Azul',80000,12,NULL,0,NULL,NULL,0);
INSERT INTO recurring_versions VALUES(5,5,'Cartão Azul',70000,12,NULL,0,NULL,202611);
INSERT INTO recurring_versions VALUES(6,5,'Cartão Azul',80000,12,NULL,0,202612,NULL);
INSERT INTO month_entries VALUES(18,1,202611,202611,'expense','recurring',5,'Cartão Azul',70000,70000,65000,NULL,NULL,0,'done',12,'pix',1797303600);
INSERT INTO month_entries VALUES(19,1,202612,202612,'expense','recurring',5,'Cartão Azul',80000,80000,NULL,NULL,NULL,0,'pending',12,NULL,1797303600);
''';

/// Esquema da versão 0.5.0, com dados em todas as tabelas.
const _schemaV2 = [
  'CREATE TABLE "recurring_items" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "amount_cents" INTEGER NOT NULL, "day" INTEGER NULL, "paid_with_card_id" INTEGER NULL, "is_investment_move" INTEGER NOT NULL DEFAULT 0 CHECK ("is_investment_move" IN (0, 1)), "valid_from" INTEGER NULL, "valid_to" INTEGER NULL, "sort_order" INTEGER NOT NULL DEFAULT 0)',
  'CREATE TABLE "recurring_versions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "item_id" INTEGER NOT NULL REFERENCES recurring_items (id) ON DELETE CASCADE, "name" TEXT NOT NULL, "amount_cents" INTEGER NOT NULL, "day" INTEGER NULL, "paid_with_card_id" INTEGER NULL, "is_investment_move" INTEGER NOT NULL DEFAULT 0 CHECK ("is_investment_move" IN (0, 1)), "valid_from" INTEGER NULL, "valid_to" INTEGER NULL)',
  'CREATE TABLE "annual_items" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "month_of_year" INTEGER NOT NULL, "day" INTEGER NULL, "amount_cents" INTEGER NOT NULL, "paid_with_card_id" INTEGER NULL, "is_investment_move" INTEGER NOT NULL DEFAULT 0 CHECK ("is_investment_move" IN (0, 1)), "valid_from" INTEGER NULL, "valid_to" INTEGER NULL)',
  'CREATE TABLE "annual_versions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "item_id" INTEGER NOT NULL REFERENCES annual_items (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "month_of_year" INTEGER NOT NULL, "day" INTEGER NULL, "amount_cents" INTEGER NOT NULL, "paid_with_card_id" INTEGER NULL, "is_investment_move" INTEGER NOT NULL DEFAULT 0 CHECK ("is_investment_move" IN (0, 1)), "valid_from" INTEGER NULL, "valid_to" INTEGER NULL)',
  'CREATE TABLE "cards" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "nickname" TEXT NOT NULL, "last_digits" TEXT NULL, "goal_cents" INTEGER NOT NULL, "payment_day" INTEGER NOT NULL, "valid_from" INTEGER NULL, "valid_to" INTEGER NULL, "sort_order" INTEGER NOT NULL DEFAULT 0)',
  'CREATE TABLE "card_versions" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "card_id" INTEGER NOT NULL REFERENCES cards (id) ON DELETE CASCADE, "nickname" TEXT NOT NULL, "last_digits" TEXT NULL, "goal_cents" INTEGER NOT NULL, "payment_day" INTEGER NOT NULL, "valid_from" INTEGER NULL, "valid_to" INTEGER NULL)',
  'CREATE TABLE "months" ("month_key" INTEGER NOT NULL, "generated_at" INTEGER NOT NULL, "closed_at" INTEGER NULL, "investment_delta_cents" INTEGER NULL, "closing_balance_cents" INTEGER NULL, PRIMARY KEY ("month_key"))',
  'CREATE TABLE "month_entries" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "month_key" INTEGER NOT NULL REFERENCES months (month_key), "reference_month_key" INTEGER NOT NULL, "kind" TEXT NOT NULL, "source" TEXT NOT NULL, "source_id" INTEGER NULL, "name" TEXT NOT NULL, "base_cents" INTEGER NOT NULL, "planned_cents" INTEGER NOT NULL, "actual_cents" INTEGER NULL, "goal_cents" INTEGER NULL, "paid_with_card_id" INTEGER NULL, "is_investment_move" INTEGER NOT NULL DEFAULT 0 CHECK ("is_investment_move" IN (0, 1)), "status" TEXT NOT NULL, "day" INTEGER NULL, "note" TEXT NULL, "updated_at" INTEGER NOT NULL)',
  'CREATE TABLE "investment_moves" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "month_key" INTEGER NOT NULL, "day" INTEGER NOT NULL, "amount_cents" INTEGER NOT NULL, "note" TEXT NULL)',
  'CREATE TABLE "settings_entries" ("key" TEXT NOT NULL, "value" TEXT NOT NULL, PRIMARY KEY ("key"))',
  'CREATE UNIQUE INDEX month_entries_origin ON month_entries (source, source_id, reference_month_key)',
  'CREATE INDEX month_entries_month ON month_entries (month_key)',
  "INSERT INTO settings_entries VALUES ('firstMonth', '202611'), ('initialInvestmentCents', '100000'), ('onboardingCompleted', 'true')",
  "INSERT INTO cards (id, nickname, goal_cents, payment_day) VALUES (3, 'Azul', 80000, 10)",
  "INSERT INTO card_versions (card_id, nickname, goal_cents, payment_day) VALUES (3, 'Azul', 80000, 10)",
  "INSERT INTO recurring_items (id, kind, name, amount_cents, day) VALUES (2, 'expense', 'Aluguel', 200000, 10)",
  "INSERT INTO recurring_versions (item_id, name, amount_cents, day, valid_from, valid_to) VALUES (2, 'Aluguel', 190000, 10, NULL, 202611), (2, 'Aluguel', 200000, 10, 202612, NULL)",
  "INSERT INTO annual_items (id, kind, name, month_of_year, amount_cents) VALUES (1, 'expense', 'IPVA', 1, 180000)",
  "INSERT INTO annual_versions (item_id, kind, name, month_of_year, amount_cents) VALUES (1, 'expense', 'IPVA', 1, 180000)",
  'INSERT INTO months VALUES (202611, 1793500000, 1796000000, -10000, 90000), (202612, 1796083200, NULL, NULL, NULL)',
  "INSERT INTO month_entries (id, month_key, reference_month_key, kind, source, source_id, name, base_cents, planned_cents, actual_cents, status, day, note, updated_at) VALUES (7, 202612, 202612, 'expense', 'recurring', 2, 'Aluguel', 200000, 200000, 195000, 'done', 10, 'pix', 1796083200)",
  'INSERT INTO investment_moves (month_key, day, amount_cents) VALUES (202612, 20, 500)',
];
