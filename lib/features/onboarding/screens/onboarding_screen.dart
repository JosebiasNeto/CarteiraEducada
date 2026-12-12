import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/money_field.dart';

/// Primeiro uso: pede só o valor investido inicial e entra no app.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _initial = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _initial.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await getIt<BaseStore>().completeOnboarding(
        initialInvestmentCents: parseCents(_initial.text) ?? 0,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final month = getIt<BaseStore>().settings.value.firstMonth;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppBrandLockup(markSize: 60),
                  const SizedBox(height: AppSpacing.xxl),
                  AppCard(
                    padding: AppSpacing.heroPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Quanto você tem investido hoje?',
                          style: textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        MoneyField(
                          key: const Key('onboarding-initial'),
                          controller: _initial,
                          label: 'Valor investido inicial',
                          allowEmpty: true,
                          autofocus: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Se não tiver nada investido, deixe em branco. O app começa em '
                          '${month.label}. Você pode mudar os dois em Configurações.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        FilledButton(
                          key: const Key('onboarding-finish'),
                          onPressed: _saving ? null : _start,
                          child: const Text('Começar'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          'Seus dados ficam apenas neste aparelho.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
