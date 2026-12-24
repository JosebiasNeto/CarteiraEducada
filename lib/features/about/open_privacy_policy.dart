import 'package:material_ui/material_ui.dart';

import '../../app/setup.dart';
import '../../core/app_info.dart';
import '../../data/platform/ai_launcher.dart';

/// Abre a política completa no navegador; se não der, mostra o endereço.
Future<void> openPrivacyPolicy(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final opened = await getIt<AiLauncher>().openUrl(Uri.parse(privacyPolicyUrl));
  if (opened) return;
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Não foi possível abrir. Acesse $privacyPolicyUrl'),
    ),
  );
}
