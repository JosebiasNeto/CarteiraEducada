import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
import 'package:carteira_educada/features/investments/store/investment_store.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);

/// Espera os streams do Drift chegarem nos signals.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late MonthStore month;
  late BaseStore base;
  late InvestmentStore investment;

  setUp(() async {
    await setupDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      today: () => dec,
    );
    month = getIt<MonthStore>();
    base = getIt<BaseStore>();
    investment = getIt<InvestmentStore>();
    await base.saveRecurring(
      const RecurringItem(
        id: 0,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 500000,
        day: 5,
      ),
    );
    await base.saveRecurring(
      const RecurringItem(
        id: 0,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 200000,
        day: 10,
      ),
    );
    await base.setInitialInvestment(1000000);
    await settle();
  });

  tearDown(() => getIt.reset());

  test('abre no mês atual com o mês base', () {
    expect(month.selectedMonth.value, dec);
    expect(month.isProjection.value, isFalse);
    expect(month.summary.value.balanceCents, 300000);
  });

  test('mês futuro é projeção até ser editado', () async {
    month.goNext();
    await settle();
    expect(month.isProjection.value, isTrue);
    expect(month.entries.value.length, 2);
    final salary = month.incomes.value.single;
    await month.savePlanned(salary, plannedCents: 550000);
    await settle();
    expect(month.isProjection.value, isFalse);
    expect(month.summary.value.incomesCents, 550000);
  });

  test('fechar o mês leva a sobra ao investimento', () async {
    final check = await month.close(informedBalanceCents: 1300000);
    expect(check.canClose, isTrue);
    await settle();
    expect(month.isClosed.value, isTrue);
    expect(investment.currentBalance.value, 1300000);
  });

  test('saldo real menor: lança despesa extra e fecha', () async {
    final first = month.checkClose(informedBalanceCents: 1250000);
    expect(first.adjustment!.kind, FlowKind.expense);
    await month.addAdjustment(first.adjustment!);
    await settle();
    final check = await month.close(informedBalanceCents: 1250000);
    expect(check.canClose, isTrue);
    await settle();
    expect(investment.currentBalance.value, 1250000);
  });

  test('editar mês fechado reabre e avisa', () async {
    await month.close();
    await settle();
    await month.confirm(month.incomes.value.single);
    await settle();
    expect(month.isClosed.value, isFalse);
    expect(base.notice.value, contains('reaberto'));
  });
}
