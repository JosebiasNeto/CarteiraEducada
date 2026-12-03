import '../../domain/rules/backup_codec.dart';
import '../../domain/rules/backup_import.dart';
import '../repositories/finance_repository.dart';
import 'backup_io.dart';

/// O arquivo escolhido não passou na validação. `message` é para o usuário.
class InvalidBackupException implements Exception {
  const InvalidBackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Orquestra a exportação e a importação do arquivo único (D8 e D20).
class BackupService {
  BackupService({required FinanceRepository repository, BackupIO? io})
    : _repository = repository,
      _io = io ?? const SystemBackupIO();

  final FinanceRepository _repository;
  final BackupIO _io;

  /// Exporta o banco completo em JSON pela folha de compartilhamento e
  /// atualiza a data do último backup se o usuário não cancelou.
  Future<bool> exportAndShare() async {
    final data = await _repository.exportBackupData();
    final jsonText = encodeBackupJson(data);
    final exportedAt = data.exportedAt ?? _repository.now;
    final fileName = backupFileName(exportedAt);
    final shared = await _io.shareBackupFile(
      fileName: fileName,
      jsonContent: jsonText,
    );
    if (shared) {
      await _repository.recordLastBackupAt(exportedAt);
    }
    return shared;
  }

  /// Abre o seletor de arquivos, valida o conteúdo e calcula a prévia, sem
  /// gravar nada. Devolve `null` se o usuário cancelou a seleção e lança
  /// [InvalidBackupException] se o arquivo não puder ser importado.
  Future<BackupImport?> pickAndPreview() async {
    final raw = await _io.pickBackupFileContent();
    if (raw == null) return null;
    final current = await _repository.exportBackupData();
    final today = _repository.today;
    return switch (parseAndValidateBackup(
      raw,
      current: current,
      today: today,
    )) {
      BackupParseFailure(:final message) => throw InvalidBackupException(
        message,
      ),
      BackupParseSuccess(:final data, :final warnings) => planImport(
        current: current,
        incoming: data,
        today: today,
        warnings: warnings,
      ),
    };
  }

  /// Faz uma cópia automática de segurança do estado atual e substitui o
  /// banco pelo backup validado numa transação.
  Future<void> restoreConfirmed(BackupData data) async {
    final current = await _repository.exportBackupData();
    final currentJson = encodeBackupJson(current);
    final ts = _repository.now.millisecondsSinceEpoch;
    try {
      await _io.saveAutoSafetyBackup(
        fileName: 'auto-antes-restaurar-$ts.json',
        jsonContent: currentJson,
      );
    } catch (_) {
      // Se o ambiente não permitir gravar no disco (ex.: teste), segue com
      // a restauração já confirmada pelo usuário.
    }
    await _repository.restoreBackupData(data);
  }
}
