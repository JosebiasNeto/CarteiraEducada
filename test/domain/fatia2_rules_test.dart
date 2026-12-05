import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/domain/rules/base_versioning.dart';
import 'package:carteira_educada/domain/rules/entry_move.dart';
import 'package:carteira_educada/domain/rules/month_generator.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);
const feb = MonthKey(2027, 2);
const mar = MonthKey(2027, 3);

void main() {
  group('base_versioning (D6)', () {
    test('applyFromOptions começa no mês atual', () {
      expect(applyFromOptions(dec, count: 3), [dec, jan, feb]);
    });

    test('applyFromOptions pode incluir meses anteriores, do mais antigo', () {
      expect(applyFromOptions(dec, count: 2, earliest: const MonthKey(2026, 10)), [
        const MonthKey(2026, 10),
        nov,
        dec,
        jan,
      ]);
    });

    test('mês anterior: o que veio do mês base só conta se confirmado', () {
      MonthEntry e(EntryStatus status, EntrySource source) => MonthEntry(
        monthKey: nov,
        kind: EntryKind.income,
        source: source,
        name: 'Salário',
        baseCents: 1000,
        plannedCents: 1000,
        status: status,
      );
      final entries = [
        e(EntryStatus.pending, EntrySource.recurring),
        e(EntryStatus.done, EntrySource.recurring),
        e(EntryStatus.pending, EntrySource.oneOff),
      ];
      expect(totalOf(entries), 3000);
      expect(totalOf(entries, today: dec), 2000);
      expect(MonthSummary.of(entries, today: dec).incomesCents, 2000);
      expect(MonthSummary.of(entries, today: nov).incomesCents, 3000);
    });

    test('editar a partir de um mês futuro preserva meses anteriores', () {
      const initial = [
        RecurringVersion(
          itemId: 1,
          name: 'Salário',
          amountCents: 500000,
        ),
      ];
      final v2 = applyRecurringVersion(
        initial,
        const RecurringVersion(
          itemId: 1,
          name: 'Salário',
          amountCents: 550000,
        ),
        jan,
      );
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 550000,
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
        RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 200000),
      ];
      final afterJan = applyRecurringVersion(
        v1,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 220000),
        jan,
      );
      final afterMar = applyRecurringVersion(
        afterJan,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 240000),
        mar,
      );
      final correctedJan = applyRecurringVersion(
        afterMar,
        const RecurringVersion(itemId: 1, name: 'Aluguel', amountCents: 215000),
        jan,
      );
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 215000,
        versions: correctedJan,
      );
      expect(item.versions.length, 2);
      expect(item.at(dec)!.amountCents, 200000);
      expect(item.at(jan)!.amountCents, 215000);
      expect(item.at(mar)!.amountCents, 215000);
    });

    test('encerrar a partir de um mês mantém o histórico anterior', () {
      const v1 = [
        RecurringVersion(itemId: 1, name: 'Academia', amountCents: 12000),
      ];
      final ended = endRecurringFrom(v1, jan);
      final item = RecurringItem(
        id: 1,
        kind: FlowKind.expense,
        name: 'Academia',
        amountCents: 12000,
        versions: ended,
      );
      expect(item.at(dec), isNotNull);
      expect(item.at(jan), isNull);
      expect(item.at(feb), isNull);
    });

    test('cartão versionado mantém o mesmo id para despesas pagas nele', () {
      final cardVersions = applyCardVersion(
        const [
          CardVersion(cardId: 10, nickname: 'Roxinho', goalCents: 100000),
        ],
        const CardVersion(cardId: 10, nickname: 'Roxinho', goalCents: 150000),
        jan,
      );
      final card = CreditCard(
        id: 10,
        nickname: 'Roxinho',
        goalCents: 150000,
        versions: cardVersions,
      );
      const streaming = RecurringItem(
        id: 2,
        kind: FlowKind.expense,
        name: 'Streaming',
        amountCents: 5000,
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
      expect(janCard.goalCents, 150000);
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
          ),
        ],
        const AnnualVersion(
          itemId: 5,
          kind: FlowKind.expense,
          name: 'IPVA',
          monthOfYear: 1,
          amountCents: 230000,
        ),
        const MonthKey(2028, 1),
      );
      final item = AnnualItem(
        id: 5,
        kind: FlowKind.expense,
        name: 'IPVA',
        monthOfYear: 1,
        amountCents: 230000,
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
    );

    test('move preserva referenceMonthKey', () {
      final inJan = moveEntryToMonth(rentDec, jan);
      expect(inJan.monthKey, jan);
      expect(inJan.referenceMonthKey, dec);
      expect(inJan.isMoved, isTrue);

      final inFeb = moveEntryToMonth(inJan, feb);
      expect(inFeb.monthKey, feb);
      expect(inFeb.referenceMonthKey, dec, reason: 'mantém origem original');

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
      expect((s.expensesCents, s.invoicesCents), (0, 200000));
      expect(s.cards.length, 2);
      expect(s.cards[0].detailCents, 0);
      expect(s.cards[1].detailCents, 5000);
    });
  });

  group('backup_codec (D8)', () {
    test('serializa, valida e restaura sem perda', () {
      final data = BackupData(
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
            versions: [
              RecurringVersion(
                id: 1,
                itemId: 1,
                name: 'Salário',
                amountCents: 500000,
                validTo: dec,
              ),
              RecurringVersion(
                id: 2,
                itemId: 1,
                name: 'Salário',
                amountCents: 550000,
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
          ),
        ],
        cards: const [
          CreditCard(
            id: 10,
            nickname: 'Roxinho',
            lastDigits: '1234',
            goalCents: 100000,
          ),
        ],
        months: const [dec, jan],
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
          ),
        ],
        investmentMoves: const [
          InvestmentMove(
            id: 1,
            monthKey: dec,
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

    test('lembrete de 30 dias', () {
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
}
