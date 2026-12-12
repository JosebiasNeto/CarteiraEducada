import 'package:carteira_educada/design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppTheme expõe AppColors e fonte local PlusJakartaSans', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    expect(light.extension<AppColors>(), isNotNull);
    expect(dark.extension<AppColors>(), isNotNull);
    expect(light.textTheme.bodyMedium?.fontFamily, AppTypography.fontFamily);
    expect(dark.textTheme.bodyMedium?.fontFamily, AppTypography.fontFamily);
    expect(light.scaffoldBackgroundColor, AppPalette.canvasLight);
    expect(dark.scaffoldBackgroundColor, AppPalette.canvasDark);
  });

  testWidgets('componentes do Design System renderizam em claro e escuro', (
    tester,
  ) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                expect(
                  balanceColor(context, 100),
                  context.appColors.positive,
                );
                expect(
                  balanceColor(context, -100),
                  context.appColors.negative,
                );
                return SingleChildScrollView(
                  padding: AppSpacing.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppBrandLockup(markSize: 48),
                      const SizedBox(height: 12),
                      const AppCard(
                        tone: AppCardTone.hero,
                        padding: AppSpacing.heroPadding,
                        child: Row(
                          children: [
                            AppBrandMark(size: 32, onDark: true),
                            SizedBox(width: 8),
                            AppBadge('Ativo', tone: AppBadgeTone.onHero),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const TotalCard(
                        'Receitas totais',
                        500000,
                        icon: Icons.arrow_upward_rounded,
                        tone: AppTotalTone.income,
                      ),
                      CollapsibleSection(
                        title: 'Fixas',
                        totalCents: 120000,
                        children: [
                          AddTile(label: 'Adicionar item', onTap: () {}),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppBrandMark), findsNWidgets(2));
      expect(find.text('Carteira Educada'), findsOneWidget);
      expect(find.text('Ativo'), findsOneWidget);
      expect(find.text('Receitas totais'), findsOneWidget);
      expect(find.text('Fixas'), findsOneWidget);
      expect(find.text('Adicionar item'), findsOneWidget);
    }
  });
}
