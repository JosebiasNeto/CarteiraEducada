import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/home_analyzers.dart';
import '../../../domain/rules/analyzer_prompts.dart';
import '../../../domain/rules/home_analysis.dart';
import '../../ai/screens/ai_history_screen.dart';
import '../../ai/screens/connect_ai_screen.dart';
import '../../ai/widgets/ai_prompt_launcher.dart';
import '../../auth/store/auth_store.dart';
import '../../settings/screens/analyzers_screen.dart';
import '../../settings/store/ui_preferences_store.dart';
import '../store/home_store.dart';
import '../widgets/analyzer_card.dart';
import '../widgets/analyzer_readings.dart';
import '../widgets/card_goals_card.dart';
import 'analyzer_screen.dart';

/// Início (100% leitura): fala sempre de agora, sem mês nem data. É uma lista
/// de analisadores, na ordem que a pessoa escolheu; cada um abre a sua página.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  final _home = getIt<HomeStore>();
  final _prefs = getIt<UiPreferencesStore>();
  late final EffectCleanup _historyCleanup;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Os meses anteriores só são lidos se um analisador visível precisa deles.
    _historyCleanup = effect(() {
      final visible = _prefs.preferences.value.homeAnalyzers.visible;
      if (visible.contains(HomeAnalyzer.monthComparison) ||
          visible.contains(HomeAnalyzer.recurringSpends)) {
        untracked(_home.loadHistory);
      }
    });
  }

  @override
  void dispose() {
    _historyCleanup();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _home.refreshToday();
  }

  void _push(Widget screen) => unawaited(
    Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => screen)),
  );

  void _hide(HomeAnalyzer analyzer) {
    unawaited(_prefs.setAnalyzerHidden(analyzer, hide: true));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${analyzer.label}" escondido.'),
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () =>
                unawaited(_prefs.setAnalyzerHidden(analyzer, hide: false)),
          ),
        ),
      );
  }

  Widget _card(HomeAnalyzer analyzer, AnalyzerReading reading) {
    final card = AnalyzerCard(
      key: Key('analyzer-card-${analyzer.name}'),
      analyzer: analyzer,
      reading: reading,
      onOpen: () => _push(AnalyzerScreen(analyzer: analyzer)),
      onHide: () => _hide(analyzer),
    );
    if (analyzer != HomeAnalyzer.momentQuestion) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        _QuestionActions(question: currentQuestion()!),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            AppBrandMark(size: 28),
            SizedBox(width: AppSpacing.sm + 2),
            Text('Início'),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('home-ai-history'),
            tooltip: 'Histórico da IA',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const AiHistoryScreen(),
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('home-connect-ai'),
            tooltip: 'Conectar IA (MCP)',
            icon: const Icon(Icons.auto_awesome_outlined),
            onPressed: () => unawaited(
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const ConnectAiScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (context) {
          final analyzers = _prefs.preferences.value.homeAnalyzers;
          final cards = [
            for (final a in analyzers.visible)
              if (readingOf(context, a) case final reading?) _card(a, reading),
          ];
          final hasData =
              cards.isNotEmpty ||
              analyzers.hidden.any((a) => readingOf(context, a) != null);
          return ListView(
            key: const Key('home-analyzers'),
            padding: AppSpacing.screenPadding,
            children: [
              if (getIt<AuthStore>().isDemo.value) ...[
                const _DemoBanner(),
                const SizedBox(height: AppSpacing.md),
              ],
              if (!hasData)
                HomeEmptyCard(
                  onConnectAi: () => _push(const ConnectAiScreen()),
                ),
              for (final card in cards) ...[
                card,
                const SizedBox(height: AppSpacing.sm),
              ],
              if (hasData)
                TextButton.icon(
                  key: const Key('home-edit-analyzers'),
                  onPressed: () => _push(const AnalyzersScreen()),
                  icon: const Icon(Icons.space_dashboard_outlined, size: 18),
                  label: const Text('Escolher o que aparece aqui'),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Resolver a pergunta do momento com a IA ou dispensá-la.
class _QuestionActions extends StatelessWidget {
  const _QuestionActions({required this.question});

  final MomentQuestion question;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    spacing: AppSpacing.xs,
    children: [
      TextButton(
        key: const Key('dismiss-question'),
        onPressed: () =>
            unawaited(getIt<UiPreferencesStore>().dismissQuestion(question.id)),
        child: const Text('Agora não'),
      ),
      TextButton.icon(
        key: const Key('answer-question'),
        onPressed: () => unawaited(
          organizeWithAi(
            context,
            buildAnalyzerPrompt(
              HomeAnalyzer.momentQuestion,
              getIt<HomeStore>().month.today,
              request: question.request,
            ),
          ),
        ),
        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
        label: const Text('Resolver com a IA'),
      ),
    ],
  );
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      tone: AppCardTone.subtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.visibility_outlined,
            size: 18,
            color: colors.brandGoldText,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Modo Demonstração (100% leitura · alimentado por IA)',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
