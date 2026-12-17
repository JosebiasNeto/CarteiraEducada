import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const dec = MonthKey(2026, 12);

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    await setupDependencies(useDemo: true, today: () => dec);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpWidget(const CarteiraEducadaApp());
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets('cinco abas em português no modo demonstração, abrindo no Início', (
    tester,
  ) async {
    await pumpApp(tester);
    for (final label in [
      'Início',
      'Mês atual',
      'Mês base',
      'Investimentos',
      'Configurações',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('dezembro de 2026'), findsOneWidget);
    expect(find.text('Resumo do mês'), findsOneWidget);
    expect(find.text('Metas dos cartões'), findsOneWidget);
  });

  testWidgets('setas navegam entre meses e "Hoje" volta', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Próximo mês').first);
    await tester.pumpAndSettle();
    expect(find.text('janeiro de 2027'), findsWidgets);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.tap(find.byTooltip('Mês anterior').first);
    await tester.pumpAndSettle();
    expect(find.text('novembro de 2026'), findsWidgets);
    await tester.tap(find.text('Hoje').first);
    await tester.pumpAndSettle();
    expect(find.text('dezembro de 2026'), findsWidgets);
  });

  testWidgets('aba Mês atual é 100% leitura e exibe lançamentos da IA', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mês atual'));
    await tester.pumpAndSettle();
    expect(find.text('Salário'), findsOneWidget);
    expect(find.textContaining('Executado'), findsWidgets);
    expect(find.byType(Dismissible), findsNothing);
    expect(find.textContaining('Adicionar'), findsNothing);
  });
}
