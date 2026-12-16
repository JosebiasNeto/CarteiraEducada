import 'dart:async';

import 'package:flutter/services.dart';

import 'backup_io.dart';

/// App de IA instalado no aparelho (Android) para envio direto do `.json`.
class InstalledAiApp {
  const InstalledAiApp({
    required this.id,
    required this.name,
    required this.packageName,
  });

  final String id;
  final String name;
  final String packageName;
}

/// Ponte com recursos nativos de compartilhamento direcionado e abertura de `.json`.
abstract class BackupPlatform {
  Future<List<InstalledAiApp>> getInstalledAiApps();

  Future<bool> shareFileToApp({
    required String filePath,
    required String mimeType,
    required String packageName,
    String? text,
  });

  Future<PickedBackup?> getInitialIncomingFile();

  Stream<PickedBackup> get incomingFiles;

  void dispose();
}

/// Implementação via `MethodChannel` para Android e iOS.
class MethodChannelBackupPlatform implements BackupPlatform {
  MethodChannelBackupPlatform({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const _channelName = 'app.web.carteiraeducada/backup_platform';

  final MethodChannel _channel;
  final _incomingController = StreamController<PickedBackup>.broadcast();
  var _disposed = false;

  Future<Object?> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onIncomingFile') {
      final parsed = _parseIncoming(call.arguments);
      if (parsed != null && !_disposed) {
        _incomingController.add(parsed);
      }
    }
    return null;
  }

  @override
  Future<List<InstalledAiApp>> getInstalledAiApps() async {
    try {
      final raw = await _channel.invokeListMethod<Object?>(
        'getInstalledAiApps',
      );
      if (raw == null) return const [];
      final apps = <InstalledAiApp>[];
      for (final item in raw) {
        if (item is! Map<Object?, Object?>) continue;
        final id = item['id'];
        final name = item['name'];
        final packageName = item['packageName'];
        if (id is String && name is String && packageName is String) {
          apps.add(InstalledAiApp(id: id, name: name, packageName: packageName));
        }
      }
      return apps;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<bool> shareFileToApp({
    required String filePath,
    required String mimeType,
    required String packageName,
    String? text,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareFileToApp', {
        'filePath': filePath,
        'mimeType': mimeType,
        'packageName': packageName,
        'text': text,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<PickedBackup?> getInitialIncomingFile() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('getInitialIncomingFile');
      return _parseIncoming(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<PickedBackup> get incomingFiles => _incomingController.stream;

  PickedBackup? _parseIncoming(Object? raw) {
    if (raw is! Map<Object?, Object?>) return null;
    final name = raw['name'];
    final content = raw['content'];
    if (name is String && content is String) {
      return (name: name, content: content);
    }
    return null;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    unawaited(_incomingController.close());
  }
}

/// Implementação sem efeito usada em testes quando nenhuma plataforma foi injetada.
class NoOpBackupPlatform implements BackupPlatform {
  const NoOpBackupPlatform();

  @override
  Future<List<InstalledAiApp>> getInstalledAiApps() async => const [];

  @override
  Future<bool> shareFileToApp({
    required String filePath,
    required String mimeType,
    required String packageName,
    String? text,
  }) async => false;

  @override
  Future<PickedBackup?> getInitialIncomingFile() async => null;

  @override
  Stream<PickedBackup> get incomingFiles => const Stream.empty();

  @override
  void dispose() {}
}
