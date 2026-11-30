import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/investment_balance.dart';
import 'package:carteira_educada/domain/rules/month_closing.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

MonthEntry income(int cents, {MonthKey month = dec}) => MonthEntry(
  monthKey: month,
  kind: EntryKind.income,
  source: EntrySource.oneOff,
  name: 'Receita',
  baseCents: cents,
  plannedCents: cents,
  status: EntryStatus.done,
);

MonthEntry expense(int cents, {MonthKey month = dec}) => MonthEntry(
  monthKey: month,
  kind: EntryKind.expense,
  source: EntrySource.oneOff,
  name: 'Despesa',
  baseCents: cents,
  plannedCents: cents,
  status: EntryStatus.done,
);

InvestmentLedger ledger({
  MonthKey first = nov,
  int initial = 1000000,
  List<MonthRecord> months = const [],
  List<InvestmentMove> moves = const [],
}) => InvestmentLedger(
  settings: AppSettings(firstMonth: first, initialInvestmentCents: initial),
  months: months,
  moves: moves,
);

final closedNov = MonthRecord(
  monthKey: nov,
  closedAt: DateTime(2026, 12, 1),
  investmentDeltaCents: 200000,
  closingBalanceCents: 1200000,
);

void main() {
  group('InvestmentLedger', () {
    test('saldo = inicial + meses fechados + rendimentos', () {
      final l = ledger(
        months: [
          closedNov,
          const MonthRecord(monthKey: dec),
        ],
        moves: const [
          InvestmentMove(id: 1, monthKey: dec, day: 10, amountCents: 5000),
        ],
      );
      expect(l.currentBalanceCents, 1205000);
      expect(l.balanceAtStartOf(dec), 1200000);
      expect(l.expectedEndOf(dec, 100000), 1305000);
      expect(l.statement.map((s) => s.type), [
        StatementLineType.initial,
        StatementLineType.monthResult,
        StatementLineType.yield,
      ]);
    });

    test('meses antes do primeiro mês não contam', () {
      final l = ledger(
        first: dec,
        months: [closedNov],
        moves: const [
          InvestmentMove(id: 1, monthKey: nov, day: 1, amountCents: 999),
        ],
      );
      expect(l.currentBalanceCents, 1000000);
    });
  });

  group('checkClosing', () {
    test('fecha quando tudo bate', () {
      final c = checkClosing(
        month: dec,
        today: dec,
        entries: [income(500000), expense(300000)],
        ledger: ledger(months: [closedNov]),
        informedBalanceCents: 1400000,
      );
      expect(c.blockers, isEmpty);
      expect(c.deltaCents, 200000);
      expect(c.expectedBalanceCents, 1400000);
      expect(c.canClose, isTrue);
    });

    test('mês anterior aberto trava o fechamento', () {
      final c = checkClosing(
        month: dec,
        today: dec,
        entries: const [],
        ledger: ledger(months: const [MonthRecord(monthKey: nov)]),
      );
      expect(c.canClose, isFalse);
      expect(c.blockers.single, contains('novembro de 2026'));
    });

    test('mês futuro e mês antes do primeiro não fecham', () {
      final future = checkClosing(
        month: jan,
        today: dec,
        entries: const [],
        ledger: ledger(first: jan),
      );
      expect(future.blockers.single, contains('futuro'));
      final before = checkClosing(
        month: nov,
        today: dec,
        entries: const [],
        ledger: ledger(first: dec),
      );
      expect(before.blockers.single, contains('primeiro mês'));
    });

    test('primeiro mês fecha sem mês anterior', () {
      final c = checkClosing(
        month: nov,
        today: dec,
        entries: const [],
        ledger: ledger(),
      );
      expect(c.canClose, isTrue);
    });

    test('saldo real maior sugere receita extra', () {
      final c = checkClosing(
        month: dec,
        today: dec,
        entries: [income(500000)],
        ledger: ledger(months: [closedNov]),
        informedBalanceCents: 1710000,
      );
      expect(c.canClose, isFalse);
      expect(c.adjustment!.kind, FlowKind.income);
      expect(c.adjustment!.amountCents, 10000);
    });

    test('perda no investimento: saldo real menor sugere despesa extra', () {
      final c = checkClosing(
        month: dec,
        today: dec,
        entries: [income(500000)],
        ledger: ledger(months: [closedNov]),
        informedBalanceCents: 1650000,
      );
      expect(c.adjustment!.kind, FlowKind.expense);
      expect(c.adjustment!.amountCents, 50000);
    });

    test('déficit maior que o saldo sugere receita extra', () {
      final c = checkClosing(
        month: nov,
        today: dec,
        entries: [expense(1300000, month: nov)],
        ledger: ledger(),
      );
      expect(c.expectedBalanceCents, -300000);
      expect(c.adjustment!.kind, FlowKind.income);
      expect(c.adjustment!.amountCents, 300000);
    });

    test('pendências são só aviso', () {
      final pending = income(100).copyWith(status: EntryStatus.pending);
      final c = checkClosing(
        month: nov,
        today: dec,
        entries: [pending.copyWith(monthKey: nov)],
        ledger: ledger(),
      );
      expect(c.warnings, isNotEmpty);
      expect(c.canClose, isTrue);
    });
  });

  group('monthsToReopen', () {
    final closedDec = MonthRecord(monthKey: dec, closedAt: DateTime(2027));
    test('editar mês fechado reabre ele e os fechados depois', () {
      expect(monthsToReopen(nov, [closedNov, closedDec]), [nov, dec]);
      expect(monthsToReopen(dec, [closedNov, closedDec]), [dec]);
    });

    test('editar mês aberto ou não gravado não reabre nada', () {
      expect(monthsToReopen(jan, [closedNov, closedDec]), isEmpty);
      expect(
        monthsToReopen(jan, [closedNov, const MonthRecord(monthKey: jan)]),
        isEmpty,
      );
    });
  });
}
