import 'dart:io';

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
  late Future<int> Function() selic;

  MonthEntry entry(String name) =>
      month.entries.value.singleWhere((e) => e.name == name);

  setUp(() async {
    selic = () async => 1450;
    await setupDependencies(
      database: AppDatabase(NativeDatabase.memory()),
      today: () => dec,
      selicFetcher: () => selic(),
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
    await base.setInitialInvestment(1000000, dec);
    await settle();
  });

  tearDown(() => getIt.reset());

  test('abre no mês atual com o mês base', () {
    expect(month.selectedMonth.value, dec);
    expect(month.isProjection.value, isFalse);
    expect(month.summary.value.forecastBalanceCents, 300000);
  });

  test('mês futuro é projeção até ser editado', () async {
    month.goNext();
    await settle();
    expect(month.isProjection.value, isTrue);
    expect(month.entries.value.length, 2);
    await month.adjust(entry('Salário'), valueCents: 550000);
    await settle();
    expect(month.isProjection.value, isFalse);
    expect(month.summary.value.incomesCents, 550000);
  });

  test('executar muda o investido; desfazer volta', () async {
    int balance() => investment.ledger.value.balanceAtEndOf(dec);
    await month.confirm(entry('Salário'), valueCents: 510000);
    await month.confirm(entry('Aluguel'));
    await settle();
    expect(balance(), 1310000);

    // Ajustar depois de executado corrige o valor e mantém a situação.
    await month.adjust(entry('Aluguel'), valueCents: 190000);
    await settle();
    expect(entry('Aluguel').isDone, isTrue);
    expect(balance(), 1320000);

    await month.undo(entry('Salário'));
    await settle();
    expect(balance(), 810000);
  });

  test('remover só deste mês não mexe no mês base nem nos outros', () async {
    await month.skip(entry('Aluguel'));
    await settle();
    expect(month.summary.value.expensesCents, 0);
    month.goNext();
    await settle();
    expect(month.summary.value.expensesCents, 200000);
    expect(base.activeRecurring.value, hasLength(2));
  });

  test('Selic: atualiza quando dá certo e mantém a taxa quando falha', () async {
    expect(base.settings.value.annualRateBps, defaultAnnualRateBps);
    await investment.updateSelic();
    await settle();
    expect(base.settings.value.annualRateBps, 1450);
    expect(base.settings.value.selicUpdatedAt, isNotNull);

    selic = () => throw const SocketException('sem internet');
    await investment.updateSelic();
    await settle();
    expect(base.settings.value.annualRateBps, 1450);
    expect(base.notice.value, contains('Confira a internet'));
    expect(investment.updatingSelic.value, isFalse);
  });
}
