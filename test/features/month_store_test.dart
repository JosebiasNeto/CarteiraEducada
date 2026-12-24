import 'dart:io';

import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/ai/store/ai_history_store.dart';
import 'package:carteira_educada/features/home/store/month_store.dart';
import 'package:carteira_educada/features/investments/store/investment_store.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late MonthStore month;
  late BaseStore base;
  late InvestmentStore investment;
  late AiHistoryStore aiHistory;
  late Future<int> Function() selic;

  setUp(() async {
    selic = () async => 1450;
    await setupDependencies(
      useDemo: true,
      today: () => dec,
      selicFetcher: () => selic(),
    );
    month = getIt<MonthStore>();
    base = getIt<BaseStore>();
    investment = getIt<InvestmentStore>();
    aiHistory = getIt<AiHistoryStore>();
    await settle();
  });

  tearDown(() => getIt.reset());

  test('abre no mês atual com dados gravados e mês futuro como projeção', () async {
    expect(month.selectedMonth.value, dec);
    expect(month.isProjection.value, isFalse);
    expect(month.entries.value, isNotEmpty);

    month.selectMonth(dec.next.next);
    await settle();
    expect(month.isProjection.value, isTrue);
    expect(month.entries.value, isNotEmpty);
  });

  test('separa o realizado do que falta em qualquer mês', () async {
    List<String> names(List<MonthEntry> list) => [for (final e in list) e.name];

    // Mês atual (dez): Salário e Aluguel feitos; o resto ainda é esperado.
    expect(names(month.realizedIncomes.value), [
      'Salário',
      'Venda da bicicleta',
    ]);
    expect(month.pendingIncomes.value, isEmpty);
    expect(names(month.realizedExpenses.value), [
      'Aluguel',
      'Conserto do chuveiro',
      'Farmácia',
    ]);
    expect(names(month.pendingExpenses.value), ['Condomínio e Energia']);
    expect(month.summary.value.cards.length, 2);

    // Mês passado: as faturas ficam fora das listas de despesas (aparecem consolidadas).
    month.goPrevious();
    await settle();
    expect(names(month.realizedExpenses.value), [
      'Aluguel',
      'Condomínio e Energia',
      'Presente de aniversário',
      'Farmácia',
    ]);
    expect(month.pendingExpenses.value, isEmpty);
    expect(month.summary.value.paidInvoicesCents, 347000);

    // Mês futuro: nada realizado, tudo esperado (com o anual do mês).
    month.selectMonth(dec.next);
    await settle();
    expect(month.realizedIncomes.value, isEmpty);
    expect(month.realizedExpenses.value, isEmpty);
    expect(names(month.pendingIncomes.value), ['Salário']);
    expect(names(month.pendingExpenses.value), contains('IPVA'));
    expect(
      month.pendingExpenses.value.where((e) => e.kind == EntryKind.card),
      isEmpty,
    );
  });

  test('valor investido é o informado; o futuro é só projeção', () async {
    expect(investment.investedIn(dec.previous)?.totalCents, 1810000);
    expect(investment.investedIn(dec)?.totalCents, 2050000);
    expect(investment.projectedIn(dec), isNull);

    expect(investment.investedIn(dec.next)?.totalCents, 2050000);
    expect(investment.projectedIn(dec.next)?.projectedCents, 2050000 + 235000);
    expect(investment.startingCentsFor(dec.next), 2050000 + 235000);

    // Desfazer o valor do mês volta ao último informado antes dele.
    await aiHistory.undoMutation('mut_1');
    await settle();
    expect(investment.investedIn(dec)?.totalCents, 1810000);
  });

  test('expõe o relatório padrão em modo leitura', () async {
    expect(base.activeReport.value?.id, 1);
    expect(base.reports.value.single.name, 'Relatório padrão');
    await base.selectReport(1);
    await settle();
    expect(base.activeReport.value?.isActive, isTrue);
  });

  test(
    'Selic em modo simulação: aplica taxa temporária e trata erro sem perder dado salvo',
    () async {
      expect(base.settings.value.annualRateBps, 1375);
      expect(investment.effectiveAnnualRateBps.value, 1375);

      await investment.updateSelicPreview();
      await settle();
      expect(investment.effectiveAnnualRateBps.value, 1450);
      // Dado persistido permanece intocado pelo app (100% leitura).
      expect(base.settings.value.annualRateBps, 1375);

      investment.clearSimulation();
      expect(investment.effectiveAnnualRateBps.value, 1375);

      selic = () => throw const SocketException('sem internet');
      await investment.updateSelicPreview();
      await settle();
      expect(base.notice.value, contains('Confira a internet'));
      expect(investment.updatingSelic.value, isFalse);
    },
  );

  test('desfazer mutação raiz aplica cascata reversa no DemoFinanceDataSource', () async {
    final beforeMutations = aiHistory.appliedMutations.value.length;
    final ok = await aiHistory.undoMutation('mut_4');
    expect(ok, isTrue);
    await settle();
    expect(aiHistory.appliedMutations.value.length, beforeMutations - 2);
  });
}
