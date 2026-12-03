import '../../domain/rules/backup_codec.dart';
import '../../domain/rules/backup_import.dart';
import '../../domain/rules/report_names.dart';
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

  /// Exporta o relatório ativo em JSON pela folha de compartilhamento e
  /// atualiza a data do último backup se o usuário não cancelou.
  Future<bool> exportAndShare() async {
    final data = await _repository.exportBackupData();
    final jsonText = encodeBackupJson(data);
    final exportedAt = data.exportedAt ?? _repository.now;
    final fileName = reportFileName(data.reportName!);
    final shared = await _io.shareBackupFile(
      fileName: fileName,
      jsonContent: jsonText,
    );
    if (shared) {
      await _repository.recordLastBackupAt(exportedAt);
    }
    return shared;
  }

  /// Abre o seletor de arquivos, valida o conteúdo e monta o relatório novo,
  /// sem gravar nada. Devolve `null` se o usuário cancelou a seleção e lança
  /// [InvalidBackupException] se o arquivo não puder ser importado.
  Future<ReportImport?> pickAndPreview() async {
    final file = await _io.pickBackupFile();
    if (file == null) return null;
    final today = _repository.today;
    switch (parseAndValidateBackup(file.content, today: today)) {
      case BackupParseFailure(:final message):
        throw InvalidBackupException(message);
      case BackupParseSuccess(:final data, :final warnings):
        final reports = await _repository.readReports();
        return planReport(
          name: uniqueReportName(
            reportNameFromFile(file.name),
            reports.map((r) => r.name),
          ),
          incoming: data,
          today: today,
          warnings: warnings,
        );
    }
  }

  /// Cria o relatório novo. Devolve o id dele.
  Future<int> createReport(ReportImport plan) =>
      _repository.createReport(plan.name, plan.data);
}
