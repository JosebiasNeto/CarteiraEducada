import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/firebase/firestore_finance_data_source.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/one_off_expenses.dart';
import 'package:carteira_educada/domain/rules/payment_history.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);

MonthEntry entry(
  String name, {
  MonthKey month = dec,
  EntryKind kind = EntryKind.expense,
  EntrySource source = EntrySource.oneOff,
  EntryStatus status = EntryStatus.done,
  int cents = 1000,
  bool isInvestmentMove = false,
  int? paidWithCardId,
  DateTime? paidOn,
}) => MonthEntry(
  monthKey: month,
  kind: kind,
  source: source,
  name: name,
  baseCents: cents,
  plannedCents: cents,
  status: status,
  isInvestmentMove: isInvestmentMove,
  paidWithCardId: paidWithCardId,
  paidOn: paidOn,
);

void main() {
  test('avulsa é a despesa do caixa que não é fixa nem anual', () {
    expect(isOneOffExpense(entry('a')), isTrue);
    expect(isOneOffExpense(entry('a', source: EntrySource.adjustment)), isTrue);
    expect(isOneOffExpense(entry('a', source: EntrySource.recurring)), isFalse);
    expect(isOneOffExpense(entry('a', source: EntrySource.annual)), isFalse);
    expect(isOneOffExpense(entry('a', kind: EntryKind.income)), isFalse);
    expect(isOneOffExpense(entry('a', status: EntryStatus.skipped)), isFalse);
    expect(isOneOffExpense(entry('a', isInvestmentMove: true)), isFalse);
    expect(isOneOffExpense(entry('a', paidWithCardId: 1)), isFalse);
  });

  test('histórico conta só o que foi pago, do mais recente ao mais antigo', () {
    final history = PaymentHistory.of({
      nov: [entry('nov', month: nov, cents: 500)],
      dec: [
        entry('sem dia'),
        entry('dia 3', paidOn: DateTime(2026, 12, 3)),
        entry('dia 9', paidOn: DateTime(2026, 12, 9)),
        entry('a pagar', status: EntryStatus.pending),
      ],
      dec.next: [entry('futuro', status: EntryStatus.pending)],
    }, isOneOffExpense);

    expect([for (final m in history.months) m.month], [dec, nov]);
    expect(
      [for (final e in history.months.first.payments) e.name],
      ['dia 9', 'dia 3', 'sem dia'],
    );
    expect(history.count, 4);
    expect(history.totalCents, 3500);
  });

  test('dia do pagamento vem do campo ou da nota das importações antigas', () {
    const parse = FirestoreFinanceDataSource.parsePaidOn;
    expect(parse('2026-12-05', null), DateTime(2026, 12, 5));
    expect(
      parse(null, 'Importado do extrato (2026-11-07)'),
      DateTime(2026, 11, 7),
    );
    expect(parse(null, 'Pago em 05/12'), isNull);
    expect(parse(null, null), isNull);
  });
}
