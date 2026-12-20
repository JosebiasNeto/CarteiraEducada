import 'package:flutter/services.dart';

/// Abre URLs externas (Claude/ChatGPT) via canal nativo sem pacotes extras.
abstract class AiLauncher {
  Future<bool> openUrl(Uri uri);
}

class MethodChannelAiLauncher implements AiLauncher {
  const MethodChannelAiLauncher();

  static const _channel = MethodChannel(
    'app.web.carteiraeducada/backup_platform',
  );

  @override
  Future<bool> openUrl(Uri uri) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        <String, String>{'url': uri.toString()},
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

/// Implementação inerte usada em testes automatizados.
class NoOpAiLauncher implements AiLauncher {
  const NoOpAiLauncher();

  @override
  Future<bool> openUrl(Uri uri) async => true;
}
