import 'package:flutter/services.dart';

import '../../domain/rules/ai_connect_links.dart';

/// Abre URLs externas (Claude/ChatGPT) via canal nativo sem pacotes extras.
abstract class AiLauncher {
  Future<bool> openUrl(Uri uri, {AiAppTarget? target});
}

class MethodChannelAiLauncher implements AiLauncher {
  const MethodChannelAiLauncher();

  static const _channel = MethodChannel(
    'app.web.carteiraeducada/backup_platform',
  );

  @override
  Future<bool> openUrl(Uri uri, {AiAppTarget? target}) async {
    try {
      final args = <String, Object>{
        'url': uri.toString(),
        if (target != null) 'androidPackage': target.androidPackage,
        if (target != null) 'iosAppUrls': target.iosAppUrls,
      };
      final opened = await _channel.invokeMethod<bool>('openExternalUrl', args);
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
  Future<bool> openUrl(Uri uri, {AiAppTarget? target}) async => true;
}
