import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Arquivo escolhido para importar.
typedef PickedBackup = ({String name, String content});

/// Abstração de E/S do backup (folha de compartilhamento e seletor de
/// arquivo), permitindo testes sem plugins nativos.
abstract class BackupIO {
  /// Abre a folha de compartilhamento do sistema com o arquivo JSON.
  /// Devolve `true` se o usuário não cancelou (ou se a plataforma não informa).
  Future<bool> shareBackupFile({
    required String fileName,
    required String jsonContent,
  });

  /// Abre o seletor de arquivos do sistema para escolher o arquivo do app.
  /// Aceita `.txt` porque algumas IAs devolvem o JSON assim.
  /// Devolve o nome e o conteúdo UTF-8, ou `null` se o usuário cancelou.
  Future<PickedBackup?> pickBackupFile();
}

/// Implementação padrão 100% offline usando `share_plus`, `file_picker` e
/// `path_provider`.
class SystemBackupIO implements BackupIO {
  const SystemBackupIO();

  @override
  Future<bool> shareBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsString(jsonContent, flush: true);
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(file.path, mimeType: 'application/json', name: fileName),
        ],
        subject: 'Backup Carteira Educada',
        title: fileName,
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  @override
  Future<PickedBackup?> pickBackupFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Importar arquivo',
      type: FileType.custom,
      allowedExtensions: const ['json', 'txt'],
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return (name: picked.name, content: utf8.decode(bytes));
  }
}
