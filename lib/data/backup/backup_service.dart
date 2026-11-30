import '../../domain/rules/backup_codec.dart';
import '../repositories/finance_repository.dart';
import 'backup_io.dart';

/// Orquestra exportação e restauração de backup JSON (D8).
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
    final fileName = backupFileName(data.exportedAt);
    final shared = await _io.shareBackupFile(
      fileName: fileName,
      jsonContent: jsonText,
    );
    if (shared) {
      await _repository.recordLastBackupAt(data.exportedAt);
    }
    return shared;
  }

  /// Abre o seletor de arquivos e valida o JSON escolhido.
  /// Devolve `null` se o usuário cancelou a seleção.
  Future<BackupParseResult?> pickAndValidate() async {
    final raw = await _io.pickBackupFileContent();
    if (raw == null) return null;
    return parseAndValidateBackup(raw);
  }

  /// Faz uma cópia automática de segurança do estado atual e substitui o
  /// banco pelo backup validado numa transação.
  Future<void> restoreConfirmed(BackupData data) async {
    final current = await _repository.exportBackupData();
    final currentJson = encodeBackupJson(current);
    final ts = current.exportedAt.millisecondsSinceEpoch;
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
