// Gera imagens do Início, do Mês atual e das páginas dos analisadores, nos
// temas claro e escuro, com os dados fictícios do Modo Demonstração. Não abre
// simulador. Uso:
//   CAPTURAS=/pasta/de/saida flutter test tool/screenshots/paginas_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/repositories/demo_finance_data_source.dart';
import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:carteira_educada/domain/models/home_analyzers.dart';
import 'package:carteira_educada/features/settings/store/ui_preferences_store.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _loadFonts() async {
  final sans = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    sans.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await sans.load();
  final flutter = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  await (FontLoader('MaterialIcons')
        ..addFont(icons.readAsBytes().then(ByteData.sublistView)))
      .load();
}

void main() {
  final out = Platform.environment['CAPTURAS'];

  for (final theme in [AppThemePreference.light, AppThemePreference.dark]) {
    testWidgets('capturas ${theme.name}', skip: out == null, (tester) async {
      const month = MonthKey(2026, 12);
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      addTearDown(getIt.reset);
      await tester.runAsync(() async {
        await _loadFonts();
        await setupDependencies(
          useDemo: true,
          dataSource: DemoFinanceDataSource(
            today: () => month,
            now: () => DateTime(2026, 12, 10, 12),
          ),
          today: () => month,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      const boundary = Key('captura');
      await tester.pumpWidget(
        const RepaintBoundary(key: boundary, child: CarteiraEducadaApp()),
      );
      await getIt<UiPreferencesStore>().setThemeMode(theme);
      await tester.pumpAndSettle();

      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final box = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundary),
        );
        await tester.runAsync(() async {
          final image = await box.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$out/${theme.name}-$name.png').writeAsBytes(
            data!.buffer.asUint8List(),
          );
        });
      }

      final home = find.descendant(
        of: find.byKey(const Key('home-analyzers')),
        matching: find.byType(Scrollable),
      );
      await shot('inicio-1');
      await tester.drag(home, const Offset(0, -620));
      await shot('inicio-2');
      await tester.drag(home, const Offset(0, -2000));
      await shot('inicio-3');
      await tester.drag(home, const Offset(0, 4000));
      await tester.pumpAndSettle();
      for (final a in HomeAnalyzer.values) {
        final card = find.byKey(Key('analyzer-card-${a.name}'));
        await tester.scrollUntilVisible(card, 200, scrollable: home);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: card, matching: find.text(a.label)).first,
        );
        await shot('pagina-${a.name}');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Mês atual'));
      await shot('mes-atual');
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-analyzers')));
      await shot('analisadores');
    });
  }
}
