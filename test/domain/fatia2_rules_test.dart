import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/base_versioning.dart';
import 'package:carteira_educada/domain/rules/entry_move.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:carteira_educada/domain/rules/month_generator.dart';
import 'package:carteira_educada/domain/rules/month_pendencies.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const oct = MonthKey(2026, 10);
const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);
const feb = MonthKey(2027, 2);
const mar = MonthKey(2027, 3);

void main() {
  group('base_versioning (D6)', () {
    test('defaultApplyFromMonth avança quando o mês atual está fechado', () {
      expect(
        defaultApplyFromMonth(today: dec, months: const [MonthRecord(monthKey: dec)]),
        dec,
      );
      expect(
        defaultApplyFromMonth(
          today: dec,
          months: [
            MonthRecord(monthKey: dec, closedAt: DateTime(2026, 12, 31)),
          ],
        ),
        jan,
      );
      expect(
        defaultApplyFromMonth(
          today: dec,
          months: [
            MonthRecord(monthKey: dec, closedAt: DateTime(2026, 12, 31)),
            MonthRecord(monthKey: jan, closedAt: DateTime(2027, 1, 31)),
          ],
        ),
        feb,
      );
    });

    test('applyFromOptions gera meses abertos consecutivos', () {
      final options = applyFromOptions(
        today: dec,
        months: [MonthRecord(monthKey: dec, closedAt: DateTime(2026, 12, 31))],
        count: 3,
      );
      expect(options, [jan, feb, mar]);
    });

    test('editar a partir de um mês futuro preserva meses anteriores', () {
      const initial = [
        RecurringVersion(
          itemId: 1,
          name: 'Salário',
          amountCents: 500000,
          day: 5,
        ),
      ];
      final v2 = applyRecurringVersion(
        initial,
        const RecurringVersion(
          itemId: 1,
          name: 'Salário',
          amountCents: 550000,
          day: 5,
        ),
        jan,
      );
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 550000,
        day: 5,
        versions: v2,
      );
      expect(item.at(nov)!.amountCents, 500000);
      expect(item.at(dec)!.amountCents, 500000);
      expect(item.at(jan)!.amountCents, 550000);
      expect(item.at(feb)!.amountCents, 550000);
      expect(item.nextChangeAfter(dec)!.validFrom, jan);
      expect(item.nextChangeAfter(dec)!.amountCents, 550000);
    });

    test('edições sequenciais e sobrescrita no mesmo mês mantêm vigência íntegra', () {
      const v1 = [
        RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 200000, day: 10),
      ];
      final afterJan = applyRecurringVersion(
        v1,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 220000, day: 10),
        jan,
      );
      final afterMar = applyRecurringVersion(
        afterJan,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 240000, day: 10),
        mar,
      );
      final correctedJan = applyRecurringVersion(
        afterMar,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 215000, day: 10),
        jan,
      );
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 215000,
        day: 10,
        versions: correctedJan,
      );
      expect(item.versions.length, 2);
      expect(item.at(dec)!.amountCents, 200000);
      expect(item.at(jan)!.amountCents, 215000);
      expect(item.at(mar)!.amountCents, 215000);
    });

    test('encerrar a partir de um mês mantém o histórico anterior', () {
      const v1 = [
        RecurringVersion(itemId: 1, name: 'Academia', amountCents: 12000, day: 5),
      ];
      final ended = endRecurringFrom(v1, jan);
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.expense,
        name: 'Academia',
        amountCents: 12000,
        day: 5,
        versions: ended,
      );
      expect(item.at(dec), isNotNull);
      expect(item.at(jan), isNull);
      expect(item.at(feb), isNull);
    });

    test('cartão versionado mantém o mesmo id para despesas pagas nele', () {
      final cardVersions = applyCardVersion(
        const [
          CardVersion(cardId: 10, nickname: 'Roxinho', goalCents: 100000, paymentDay: 15),
        ],
        const CardVersion(cardId: 10, nickname: 'Roxinho', goalCents: 150000, paymentDay: 20),
        jan,
      );
      final card = CreditCard(
        id: 10,
        nickname: 'Roxinho',
        goalCents: 150000,
        paymentDay: 20,
        versions: cardVersions,
      );
      const streaming = RecurringItem(
        id: 2,
        kind: FlowKind.expense,
        name: 'Streaming',
        amountCents: 5000,
        day: 10,
        paidWithCardId: 10,
      );
      final decEntries = generateMonth(
        month: dec,
        recurring: const [streaming],
        annual: const [],
        cards: [card],
      );
      final janEntries = generateMonth(
        month: jan,
        recurring: const [streaming],
        annual: const [],
        cards: [card],
      );
      final decCard = decEntries.singleWhere((e) => e.kind == EntryKind.card);
      final janCard = janEntries.singleWhere((e) => e.kind == EntryKind.card);
      expect(decCard.goalCents, 100000);
      expect(decCard.day, 15);
      expect(janCard.goalCents, 150000);
      expect(janCard.day, 20);
      expect(
        janEntries.singleWhere((e) => e.name == 'Streaming').paidWithCardId,
        10,
      );
    });

    test('item anual versionado altera valor só a partir da vigência', () {
      final versions = applyAnnualVersion(
        const [
          AnnualVersion(
            itemId: 5,
            kind: FlowKind.expense,
            name: 'IPVA',
            monthOfYear: 1,
            amountCents: 200000,
            day: 20,
          ),
        ],
        const AnnualVersion(
          itemId: 5,
          kind: FlowKind.expense,
          name: 'IPVA',
          monthOfYear: 1,
          amountCents: 230000,
          day: 20,
        ),
        const MonthKey(2028, 1),
      );
      final item = AnnualItem(
        id: 5,
        kind: FlowKind.expense,
        name: 'IPVA',
        monthOfYear: 1,
        amountCents: 230000,
        day: 20,
        versions: versions,
      );
      expect(item.at(jan)!.amountCents, 200000);
      expect(item.at(const MonthKey(2028, 1))!.amountCents, 230000);
    });
  });

  group('entry_move (pagamento que passa para outro mês)', () {
    const rentDec = MonthEntry(
      id: 1,
      monthKey: dec,
      kind: EntryKind.expense,
      source: EntrySource.recurring,
      sourceId: 2,
      name: 'Aluguel',
      baseCents: 200000,
      plannedCents: 200000,
      day: 31,
    );

    test('move preserva referenceMonthKey e ajusta dia em fevereiro', () {
      final inJan = moveEntryToMonth(rentDec, jan);
      expect(inJan.monthKey, jan);
      expect(inJan.referenceMonthKey, dec);
      expect(inJan.isMoved, isTrue);
      expect(inJan.day, 31);

      final inFeb = moveEntryToMonth(inJan, feb);
      expect(inFeb.monthKey, feb);
      expect(inFeb.referenceMonthKey, dec, reason: 'mantém origem original');
      expect(inFeb.day, 28);

      final back = moveEntryToMonth(inFeb, dec);
      expect(back.monthKey, dec);
      expect(back.referenceMonthKey, isNull);
      expect(back.isMoved, isFalse);
    });

    test('reconcileMonth não regera item movido nem altera item recebido', () {
      const rentJan = MonthEntry(
        id: 2,
        monthKey: jan,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 2,
        name: 'Aluguel',
        baseCents: 200000,
        plannedCents: 200000,
        day: 10,
      );
      final movedFromDec = moveEntryToMonth(rentDec, jan);

      // No mês de origem (dec), o item foi movido para fora: não reinserir.
      final originPlan = reconcileMonth(
        existing: const [],
        generated: const [rentDec],
        movedOutOriginKeys: {'recurring:2'},
      );
      expect(originPlan.isEmpty, isTrue);

      // No mês de destino (jan), atualiza apenas o item de jan e preserva o de dec.
      final destPlan = reconcileMonth(
        existing: [movedFromDec, rentJan],
        generated: [rentJan.copyWith(baseCents: 210000, plannedCents: 210000)],
      );
      expect(destPlan.toDelete, isEmpty);
      expect(destPlan.toInsert, isEmpty);
      expect(destPlan.toUpdate.single.id, 2);
      expect(destPlan.toUpdate.single.plannedCents, 210000);
    });

    test('duas faturas do mesmo cartão no destino somam sem duplicar detalhes', () {
      const decCard = MonthEntry(
        id: 1,
        monthKey: jan,
        referenceMonthKey: dec,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 10,
        name: 'Roxinho',
        baseCents: 100000,
        plannedCents: 100000,
        goalCents: 100000,
        day: 5,
      );
      const janCard = MonthEntry(
        id: 2,
        monthKey: jan,
        kind: EntryKind.card,
        source: EntrySource.card,
        sourceId: 10,
        name: 'Roxinho',
        baseCents: 100000,
        plannedCents: 100000,
        goalCents: 100000,
        day: 15,
      );
      const janDetail = MonthEntry(
        id: 3,
        monthKey: jan,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 3,
        name: 'Streaming',
        baseCents: 5000,
        plannedCents: 5000,
        paidWithCardId: 10,
      );
      final s = MonthSummary.of(const [decCard, janCard, janDetail]);
      expect(s.cardsTotalCents, 200000);
      expect(s.expensesCents, 200000);
      expect(s.cards.length, 2);
      expect(s.cards[0].detailCents, 0);
      expect(s.cards[1].detailCents, 5000);
    });

    test('monthsToReopenForMove reabre origem e destino quando fechados', () {
      final months = [
        MonthRecord(monthKey: nov, closedAt: DateTime(2026, 12, 1)),
        MonthRecord(monthKey: dec, closedAt: DateTime(2027, 1, 1)),
        const MonthRecord(monthKey: jan),
      ];
      expect(monthsToReopenForMove(dec, jan, months), [dec]);
      expect(monthsToReopenForMove(nov, dec, months), [nov, dec]);
      expect(monthsToReopenForMove(jan, feb, months), isEmpty);
    });
  });

  group('month_pendencies (Início e virada de mês D5)', () {
    const entries = [
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        sourceId: 1,
        name: 'Salário',
        baseCents: 500000,
        plannedCents: 500000,
        day: 5,
      ),
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 2,
        name: 'Aluguel',
        baseCents: 200000,
        plannedCents: 200000,
        day: 20,
      ),
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.recurring,
        sourceId: 3,
        name: 'Streaming',
        baseCents: 5000,
        plannedCents: 5000,
        paidWithCardId: 10,
        day: 2,
      ),
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Já pago',
        baseCents: 10000,
        plannedCents: 10000,
        status: EntryStatus.done,
        day: 1,
      ),
      MonthEntry(
        monthKey: dec,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Cancelado',
        baseCents: 10000,
        plannedCents: 10000,
        status: EntryStatus.skipped,
        day: 1,
      ),
    ];

    test('separa atrasados e próximos, ignorando pagos, pulados e detalhe no cartão', () {
      final p = pendingItemsOf(
        month: dec,
        entries: entries,
        today: dec,
        todayDay: 15,
      );
      expect(p.overdue.map((i) => i.entry.name), ['Salário']);
      expect(p.upcoming.map((i) => i.entry.name), ['Aluguel']);
      expect(p.totalCount, 2);
      expect(p.overdueCount, 1);
    });

    test('mês passado: todos pendentes são atrasados; mês futuro: nenhum atrasado', () {
      final past = pendingItemsOf(
        month: nov,
        entries: [entries[1].copyWith(monthKey: nov)],
        today: dec,
        todayDay: 1,
      );
      expect(past.overdueCount, 1);
      final future = pendingItemsOf(
        month: jan,
        entries: [entries[0].copyWith(monthKey: jan)],
        today: dec,
        todayDay: 31,
      );
      expect(future.overdueCount, 0);
      expect(future.upcoming.length, 1);
    });

    test('unclosedPreviousMonths detecta meses anteriores abertos (D5)', () {
      expect(
        unclosedPreviousMonths(
          currentMonth: dec,
          firstMonth: oct,
          months: [
            MonthRecord(monthKey: oct, closedAt: DateTime(2026, 11, 1)),
            const MonthRecord(monthKey: nov),
            const MonthRecord(monthKey: dec),
          ],
        ),
        [nov],
      );
      expect(
        unclosedPreviousMonths(
          currentMonth: dec,
          firstMonth: dec,
          months: const [MonthRecord(monthKey: dec)],
        ),
        isEmpty,
      );
    });
  });

  group('backup_codec (D8)', () {
    test('serializa, valida e restaura sem perda', () {
      final data = BackupData(
        schemaVersion: backupSchemaVersion,
        appVersion: backupAppVersion,
        exportedAt: DateTime(2026, 12, 15, 10, 30),
        settings: const {
          'firstMonth': '202611',
          'initialInvestmentCents': '1000000',
          'onboardingCompleted': 'true',
        },
        recurringItems: const [
          RecurringItem(
            id: 1,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 550000,
            day: 5,
            versions: [
              RecurringVersion(
                id: 1,
                itemId: 1,
                name: 'Salário',
                amountCents: 500000,
                day: 5,
                validTo: dec,
              ),
              RecurringVersion(
                id: 2,
                itemId: 1,
                name: 'Salário',
                amountCents: 550000,
                day: 5,
                validFrom: jan,
              ),
            ],
          ),
        ],
        annualItems: const [
          AnnualItem(
            id: 2,
            kind: FlowKind.expense,
            name: 'IPVA',
            monthOfYear: 1,
            amountCents: 200000,
            day: 20,
          ),
        ],
        cards: const [
          CreditCard(
            id: 10,
            nickname: 'Roxinho',
            lastDigits: '1234',
            goalCents: 100000,
            paymentDay: 15,
          ),
        ],
        months: [
          MonthRecord(
            monthKey: dec,
            generatedAt: DateTime(2026, 12, 1),
            closedAt: DateTime(2026, 12, 31),
            investmentDeltaCents: 300000,
            closingBalanceCents: 1300000,
          ),
          MonthRecord(monthKey: jan, generatedAt: DateTime(2027, 1, 1)),
        ],
        entries: const [
          MonthEntry(
            id: 1,
            monthKey: jan,
            referenceMonthKey: dec,
            kind: EntryKind.expense,
            source: EntrySource.recurring,
            sourceId: 2,
            name: 'Aluguel',
            baseCents: 200000,
            plannedCents: 200000,
            day: 5,
          ),
        ],
        investmentMoves: const [
          InvestmentMove(
            id: 1,
            monthKey: dec,
            day: 20,
            amountCents: 12000,
            note: 'CDB',
          ),
        ],
      );

      final encoded = encodeBackupJson(data);
      final parsed = parseAndValidateBackup(encoded);
      expect(parsed, isA<BackupParseSuccess>());
      final out = (parsed as BackupParseSuccess).data;
      expect(out.recurringItems.single.versions.length, 2);
      expect(out.entries.single.referenceMonthKey, dec);
      expect(out.investmentMoves.single.note, 'CDB');
      expect(out.months.first.closingBalanceCents, 1300000);
      expect(parsed.summary.description, contains('1 cartão'));
      expect(parsed.summary.description, contains('2 meses'));
      expect(parsed.summary.description, contains('1 rendimento'));
    });

    test('rejeita JSON malformado, outro app, versão futura e mês ausente', () {
      expect(parseAndValidateBackup('{invalido'), isA<BackupParseFailure>());
      expect(parseAndValidateBackup('[]'), isA<BackupParseFailure>());
      expect(
        parseAndValidateBackup('{"app":"outro"}'),
        isA<BackupParseFailure>(),
      );
      expect(
        parseAndValidateBackup(
          '{"app":"carteira_educada","schemaVersion":99,"appVersion":"9.0.0",'
          '"exportedAt":"2026-12-01T00:00:00","settings":{},"recurringItems":[],'
          '"annualItems":[],"cards":[],"months":[],"entries":[],"investmentMoves":[]}',
        ),
        isA<BackupParseFailure>(),
      );
      expect(
        parseAndValidateBackup(
          '{"app":"carteira_educada","schemaVersion":2,"appVersion":"0.3.0",'
          '"exportedAt":"2026-12-01T00:00:00","settings":{},"recurringItems":[],'
          '"annualItems":[],"cards":[],"months":[],"entries":[{"monthKey":202612,'
          '"kind":"income","source":"oneOff","name":"X","baseCents":1,'
          '"plannedCents":1,"status":"pending"}],"investmentMoves":[]}',
        ),
        isA<BackupParseFailure>(),
      );
    });

    test('nome do arquivo e lembrete de 30 dias', () {
      expect(
        backupFileName(DateTime(2026, 12, 5)),
        'carteira-educada-2026-12-05.json',
      );
      expect(
        isBackupReminderDue(
          lastBackupAt: DateTime(2026, 11, 15),
          installedAt: DateTime(2026, 1, 1),
          now: DateTime(2026, 12, 10),
        ),
        isFalse,
      );
      expect(
        isBackupReminderDue(
          lastBackupAt: DateTime(2026, 11, 1),
          installedAt: DateTime(2026, 1, 1),
          now: DateTime(2026, 12, 5),
        ),
        isTrue,
      );
      expect(
        isBackupReminderDue(
          lastBackupAt: null,
          installedAt: DateTime(2026, 10, 1),
          now: DateTime(2026, 12, 5),
        ),
        isTrue,
      );
    });
  });

  test('extrato do investimento expõe o InvestmentMove para exclusão', () {
    const move = InvestmentMove(
      id: 7,
      monthKey: dec,
      day: 12,
      amountCents: 4500,
      note: 'Tesouro',
    );
    const ledger = InvestmentLedger(
      settings: AppSettings(firstMonth: dec, initialInvestmentCents: 100000),
      months: [],
      moves: [move],
    );
    final yieldLine = ledger.statement.singleWhere(
      (l) => l.type == StatementLineType.yield,
    );
    expect(yieldLine.move, same(move));
  });
}
