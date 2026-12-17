import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('AppTheme expõe AppColors, paletas e fonte local PlusJakartaSans', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();
    final emerald = AppTheme.light(
      preset: AppColorPreset.emerald,
      density: AppDensity.compact,
    );

    expect(light.extension<AppColors>(), isNotNull);
    expect(dark.extension<AppColors>(), isNotNull);
    expect(emerald.visualDensity, VisualDensity.compact);
    expect(
      emerald.extension<AppColors>()!.brandGold,
      isNot(light.extension<AppColors>()!.brandGold),
    );
    expect(light.textTheme.bodyMedium?.fontFamily, AppTypography.fontFamily);
    expect(dark.textTheme.bodyMedium?.fontFamily, AppTypography.fontFamily);
    expect(light.scaffoldBackgroundColor, AppPalette.canvasLight);
    expect(dark.scaffoldBackgroundColor, AppPalette.canvasDark);
  });

  testWidgets('componentes do Design System renderizam em claro e escuro', (
    tester,
  ) async {
    for (final theme in [
      AppTheme.light(),
      AppTheme.dark(preset: AppColorPreset.sapphire),
    ]) {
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
                      AppAllocationBar(
                        segments: [
                          AppAllocationSegment(
                            label: 'Fixas',
                            valueCents: 200000,
                            color: context.appColors.negative,
                          ),
                          AppAllocationSegment(
                            label: 'Sobra',
                            valueCents: 300000,
                            color: context.appColors.positive,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const AppSparklineChart(
                        points: [
                          AppSparklinePoint(label: 'Hoje', valueCents: 100000),
                          AppSparklinePoint(label: '5a', valueCents: 350000),
                        ],
                      ),
                      const CollapsibleSection(
                        title: 'Fixas',
                        totalCents: 120000,
                        children: [
                          ListTile(title: Text('Aluguel')),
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
      expect(find.text('Aluguel'), findsOneWidget);
    }
  });
}
