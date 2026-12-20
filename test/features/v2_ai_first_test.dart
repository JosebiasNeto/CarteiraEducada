import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/auth/auth_service.dart';
import 'package:carteira_educada/data/platform/ai_launcher.dart';
import 'package:carteira_educada/data/repositories/demo_finance_data_source.dart';
import 'package:carteira_educada/design_system/design_system.dart';
import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:carteira_educada/features/ai/store/ai_history_store.dart';
import 'package:carteira_educada/features/settings/store/ui_preferences_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const dec = MonthKey(2026, 12);

class _RecordingAiLauncher implements AiLauncher {
  final List<Uri> opened = [];

  @override
  Future<bool> openUrl(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

void main() {
  tearDown(() => getIt.reset());

  testWidgets(
    'fluxo completo v2 AI-first: Auth -> Demo -> Read-Only -> 10 Modos/Cores -> MCP -> Undo cascata',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map?;
              if (args?['text'] is String) {
                copiedTexts.add(args!['text'] as String);
              }
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final launcher = _RecordingAiLauncher();
      await tester.runAsync(() async {
        await setupDependencies(
          authService: DemoAuthService(),
          dataSource: DemoFinanceDataSource(today: () => dec),
          aiLauncher: launcher,
          today: () => dec,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });

      await tester.pumpWidget(const CarteiraEducadaApp());
      await tester.pumpAndSettle();

      // 1. Tela inicial de Auth -> entrar no Modo Demonstração.
      expect(find.byKey(const Key('enter-demo-mode')), findsOneWidget);
      await tester.tap(find.byKey(const Key('enter-demo-mode')));
      await tester.pumpAndSettle();

      // 2. AppShell em Início (100% leitura) com insights da IA.
      expect(
        find.text('Modo Demonstração (100% leitura · alimentado por IA)'),
        findsOneWidget,
      );
      expect(find.text('Cartão Nubank em 78% da meta'), findsOneWidget);
      expect(find.textContaining('Adicionar'), findsNothing);

      // Navega nas demais abas financeiras confirmando zero escrita.
      for (final tab in ['Mês atual', 'Mês base', 'Investimentos']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(find.textContaining('Adicionar'), findsNothing);
        expect(find.byType(Dismissible), findsNothing);
      }

      // 3. Configurações -> Aparência e interface: muda paleta, tema, 10 modos e categorizador.
      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-appearance')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('color-preset-emerald')));
      await tester.tap(find.text('Escuro'));

      final visualTile = find.byKey(const Key('layout-preset-visual'));
      await tester.scrollUntilVisible(
        visualTile,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(visualTile);
      await tester.pumpAndSettle();
      await tester.tap(visualTile);
      await tester.pumpAndSettle();

      final uiStore = getIt<UiPreferencesStore>();
      final prefs = uiStore.preferences.value;
      expect(prefs.colorPreset, AppColorPreset.emerald);
      expect(prefs.themeMode, AppThemePreference.dark);
      expect(prefs.layoutPreset, AppLayoutPreset.visual);
      expect(AppLayoutPreset.values, hasLength(10));

      final scaffoldCtx = tester.element(find.byType(Scaffold).last);
      expect(
        scaffoldCtx.appColors.brandGold,
        AppColors.forPreset(AppColorPreset.emerald, Brightness.dark).brandGold,
      );

      // Volta para Início e valida os modos visuais e cores granulares ao vivo.
      Navigator.of(scaffoldCtx).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('visual-allocation-card')), findsOneWidget);

      await uiStore.setLayoutPreset(AppLayoutPreset.cardFocus);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-focus-hero')), findsOneWidget);

      await uiStore.setLayoutPreset(AppLayoutPreset.categoryRadar);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('category-breakdown-card')), findsOneWidget);

      await uiStore.setLayoutPreset(AppLayoutPreset.investorFirst);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('investor-first-card')), findsOneWidget);

      await uiStore.setLayoutPreset(AppLayoutPreset.minimalZen);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('minimal-zen-card')), findsOneWidget);

      await uiStore.setLayoutPreset(AppLayoutPreset.budgetEnvelope);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('budget-envelopes-card')), findsOneWidget);

      // Customização de variância/cartão/categoria reflete no store e tema.
      await uiStore.setShowCategoryBreakdown(true);
      await uiStore.setVarianceColors(positiveHex: '#22C55E');
      await uiStore.setCardColor('Nubank •1234', '#820AD1');
      await uiStore.setCategoryColor('Alimentação', '#F97316');
      await tester.pumpAndSettle();
      expect(uiStore.preferences.value.variancePositiveHex, '#22C55E');
      expect(
        uiStore.preferences.value.cardColors['Nubank •1234'],
        '#820AD1',
      );
      expect(
        uiStore.preferences.value.categoryColors['Alimentação'],
        '#F97316',
      );
      expect(find.byKey(const Key('category-breakdown-card')), findsOneWidget);

      // 4. Conectar IA (MCP): valida botões Claude/ChatGPT com prompt guiado, URL e Belvo.
      await tester.tap(find.byKey(const Key('home-connect-ai')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('open-claude-mcp')), findsOneWidget);
      expect(find.byKey(const Key('open-chatgpt-mcp')), findsOneWidget);
      expect(find.textContaining('Gemini'), findsNothing);
      expect(find.byKey(const Key('mcp-endpoint-url')), findsOneWidget);
      expect(find.text('https://carteiraeducada.web.app/mcp'), findsOneWidget);
      expect(find.textContaining('Belvo'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-claude-mcp')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-chatgpt-mcp')));
      await tester.pumpAndSettle();

      expect(launcher.opened, hasLength(2));
      expect(copiedTexts, hasLength(2));
      expect(launcher.opened[0].host, 'claude.ai');
      expect(launcher.opened[0].path, '/new');
      expect(
        launcher.opened[0].queryParameters['q'],
        contains('https://carteiraeducada.web.app/mcp'),
      );
      expect(
        launcher.opened[0].queryParameters['q'],
        contains('https://claude.ai/settings/connectors'),
      );
      expect(launcher.opened[1].host, 'chatgpt.com');
      expect(
        launcher.opened[1].queryParameters['q'],
        contains('https://carteiraeducada.web.app/mcp'),
      );
      expect(
        launcher.opened[1].queryParameters['q'],
        contains('https://chatgpt.com/#settings/Connectors'),
      );

      Navigator.of(
        tester.element(find.byKey(const Key('mcp-endpoint-url'))),
      ).pop();
      await tester.pumpAndSettle();

      // 5. Histórico da IA + Undo em cascata ordenada (`mut_4` -> `mut_5` + `mut_4`).
      await tester.tap(find.byKey(const Key('home-ai-history')));
      await tester.pumpAndSettle();

      final history = getIt<AiHistoryStore>();
      final beforeCount = history.appliedMutations.value.length;

      final undoFinder = find.byKey(const Key('undo-mutation-mut_4'));
      await tester.scrollUntilVisible(
        undoFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(undoFinder);
      await tester.pumpAndSettle();

      expect(find.text('Desfazer alterações da IA?'), findsOneWidget);
      expect(find.text('Desfazer tudo (2)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-undo-mutation')));
      await tester.pumpAndSettle();

      expect(history.appliedMutations.value.length, beforeCount - 2);
      final mut4 = history.mutations.value.singleWhere((m) => m.id == 'mut_4');
      final mut5 = history.mutations.value.singleWhere((m) => m.id == 'mut_5');
      expect(mut4.isUndone, isTrue);
      expect(mut5.isUndone, isTrue);
    },
  );
}
