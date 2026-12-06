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
      ),
    );
    await base.saveRecurring(
      const RecurringItem(
        id: 0,
        kind: FlowKind.expense,
        name: 'Aluguel',
        amountCents: 200000,
      ),
    );
    await base.setInitialInvestment(1000000, dec);
    await settle();
  });

  tearDown(() => getIt.reset());

  test(
    'mudar o mês base a partir de um lançamento vale daqui para frente',
    () async {
      final rent = entry('Aluguel');
      expect(month.suggestsBaseChange(rent, 210000), isTrue);
      expect(month.suggestsBaseChange(rent, 200000), isFalse);
      final updated = await month.updateBaseValue(rent, 210000);
      await month.adjust(updated, valueCents: 210000);
      await settle();
      // Dezembro: vale o novo valor e não aparece como ajustado.
      final dezEntry = entry('Aluguel');
      expect(dezEntry.baseCents, 210000);
      expect(dezEntry.forecastCents, 210000);
      expect(dezEntry.plannedCents, dezEntry.baseCents);
      // Janeiro, ainda projeção, já vem com o novo valor.
      month.selectMonth(dec.next);
      await settle();
      expect(entry('Aluguel').baseCents, 210000);
    },
  );

  test('pagar uma fatura sem valor informado deixa o gasto em zero', () async {
    await base.saveCard(
      const CreditCard(id: 0, nickname: 'Neto', goalCents: 40000),
    );
    await settle();
    final card = month.entries.value.singleWhere(
      (e) => e.kind == EntryKind.card,
    );
    await month.confirm(card);
    await settle();
    final paid = month.entries.value.singleWhere(
      (e) => e.kind == EntryKind.card,
    );
    expect(paid.isDone, isTrue);
    expect(paid.valueCents, 0);
    expect(month.summary.value.spentCents, 0);
    expect(month.summary.value.invoicesCents, 0);
    // Com valor informado, vale o real.
    await month.undo(paid);
    await month.confirm(paid, valueCents: 12000);
    await settle();
    expect(month.summary.value.spentCents, 12000);
  });

  test('lançamento avulso não sugere mudar o mês base', () async {
    await month.addOneOff(
      kind: EntryKind.expense,
      name: 'Notebook',
      amountCents: 58000,
    );
    await settle();
    expect(month.suggestsBaseChange(entry('Notebook'), 60000), isFalse);
  });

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

  test(
    'Selic: atualiza quando dá certo e mantém a taxa quando falha',
    () async {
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
    },
  );
}
