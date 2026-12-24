import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../about/open_privacy_policy.dart';
import '../../about/privacy_texts.dart';
import '../store/welcome_store.dart';

/// Primeira abertura: o que o app faz e como os dados são tratados.
/// É informação, não pedido de consentimento.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _pageCount = 3;

  final _controller = PageController();
  var _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    unawaited(
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pageCount - 1;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [
                      const _WelcomePage(
                        showBrand: true,
                        title: 'Sua IA organiza, o app mostra',
                        intro:
                            'Você conversa com o Claude ou o ChatGPT, e a IA '
                            'lança e atualiza suas contas. Aqui você vê tudo '
                            'organizado.',
                      ),
                      const _WelcomePage(
                        title: 'Como cuidamos dos seus dados',
                        topics: storagePrivacyTopics,
                        icons: [
                          Icons.cloud_done_outlined,
                          Icons.admin_panel_settings_outlined,
                          Icons.password_rounded,
                        ],
                      ),
                      _WelcomePage(
                        title: 'Você no controle',
                        topics: controlPrivacyTopics,
                        icons: const [
                          Icons.auto_awesome_outlined,
                          Icons.undo_rounded,
                          Icons.delete_outline_rounded,
                        ],
                        footer: TextButton(
                          key: const Key('welcome-policy'),
                          onPressed: () =>
                              unawaited(openPrivacyPolicy(context)),
                          child: const Text('Ler a política de privacidade'),
                        ),
                      ),
                    ],
                  ),
                ),
                _PageDots(page: _page, count: _pageCount),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        key: const Key('welcome-next'),
                        onPressed: isLast
                            ? () => unawaited(getIt<WelcomeStore>().finish())
                            : () => _goTo(_page + 1),
                        child: Text(isLast ? 'Começar' : 'Continuar'),
                      ),
                      Visibility(
                        visible: _page > 0,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          key: const Key('welcome-back'),
                          onPressed: () => _goTo(_page - 1),
                          child: const Text('Voltar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({
    required this.title,
    this.intro,
    this.topics = const [],
    this.icons = const [],
    this.footer,
    this.showBrand = false,
  });

  final String title;
  final String? intro;
  final List<(String, String)> topics;
  final List<IconData> icons;
  final Widget? footer;
  final bool showBrand;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showBrand) ...[
              const Center(child: AppBrandMark(size: 72)),
              const SizedBox(height: AppSpacing.xl),
            ],
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (intro case final text?) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                text,
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
            for (final (i, topic) in topics.indexed) ...[
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconBadge(icons[i]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(topic.$1, style: textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          topic.$2,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            if (footer case final child?) ...[
              const SizedBox(height: AppSpacing.lg),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.page, required this.count});

  final int page;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Página ${page + 1} de $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i == page ? scheme.primary : scheme.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }
}
