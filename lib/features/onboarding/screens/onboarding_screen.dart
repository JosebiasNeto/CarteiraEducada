import 'package:flutter/material.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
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
    final month = getIt<BaseStore>().settings.value.firstMonth;
    return Scaffold(
      appBar: AppBar(title: const Text('Carteira Educada')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quanto você tem investido hoje?',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              MoneyField(
                key: const Key('onboarding-initial'),
                controller: _initial,
                label: 'Valor investido inicial',
                allowEmpty: true,
                autofocus: true,
              ),
              const SizedBox(height: 8),
              Text(
                'Se não tiver nada investido, deixe em branco. O app começa em '
                '${month.label}. Você pode mudar os dois em Configurações.',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('onboarding-finish'),
                onPressed: _saving ? null : _start,
                child: const Text('Começar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
