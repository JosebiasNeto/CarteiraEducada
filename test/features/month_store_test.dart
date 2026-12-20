import 'dart:io';

import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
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

  test('realizedEntries traz apenas done no presente/passado e zera no futuro', () async {
    // Mês atual (dec): demo tem Salário e Aluguel done; Condomínio pending.
    expect(month.realizedIncomes.value.map((e) => e.name), ['Salário']);
    expect(month.realizedExpenses.value.map((e) => e.name), ['Aluguel']);
    expect(month.realizedIncomesCents.value, 950000);
    expect(month.realizedExpensesCents.value, 240000);

    // Mês passado sem dados gravados (out/2026): vazio.
    month.selectMonth(const MonthKey(2026, 10));
    await settle();
    expect(month.realizedEntries.value, isEmpty);
    expect(month.realizedIncomesCents.value, 0);
    expect(month.realizedExpensesCents.value, 0);

    // Mês futuro (jan/2027): obrigatoriamente zerado.
    month.selectMonth(dec.next);
    await settle();
    expect(month.isFuture.value, isTrue);
    expect(month.realizedEntries.value, isEmpty);
    expect(month.realizedIncomesCents.value, 0);
    expect(month.realizedExpensesCents.value, 0);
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
