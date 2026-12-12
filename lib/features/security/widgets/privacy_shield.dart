import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';

/// Cortina opaca exibida sobre a interface quando o app vai para o seletor de tarefas.
class PrivacyShield extends StatelessWidget {
  /// Cria a cortina de privacidade com a identidade da marca.
  const PrivacyShield({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Conteúdo protegido',
      child: const ColoredBox(
        key: Key('privacy-shield-overlay'),
        color: AppPalette.ink,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppBrandMark(size: 84, onDark: true),
              SizedBox(height: AppSpacing.md),
              Text(
                'Carteira Educada',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.textPrimaryDark,
                  letterSpacing: -0.3,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
