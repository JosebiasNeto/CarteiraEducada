import '../../domain/models/models.dart';
import '../../domain/rules/ai_prompt.dart';
import '../../domain/rules/backup_codec.dart';
import '../../domain/rules/backup_diff.dart';
import '../../domain/rules/backup_import.dart';
import '../../domain/rules/report_names.dart';
import '../repositories/finance_repository.dart';
import 'backup_io.dart';
import 'backup_platform.dart';

/// O arquivo escolhido não passou na validação. `message` é para o usuário.
class InvalidBackupException implements Exception {
  const InvalidBackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Dados prontos para envio à IA externa (arquivo `.json` e prompts).
class AiExportPayload {
  const AiExportPayload({
    required this.fileName,
    required this.reportName,
    required this.jsonContent,
    required this.exportedAt,
    required this.isEmptyReport,
    required this.mode,
    required this.prompt,
    required this.promptWithJson,
  });

  final String fileName;
  final String reportName;
  final String jsonContent;
  final DateTime exportedAt;
  final bool isEmptyReport;
  final AiPromptMode mode;
  final String prompt;
  final String promptWithJson;
}

/// Orquestra a exportação, conversa com IA e importação do arquivo único (D8, D20 e D32).
class BackupService {
  BackupService({
    required this._repository,
    BackupIO? io,
    BackupPlatform? platform,
  }) : _io = io ?? const SystemBackupIO(),
       _platform = platform ?? MethodChannelBackupPlatform();

  final FinanceRepository _repository;
  final BackupIO _io;
  final BackupPlatform _platform;

  /// Exporta o relatório ativo em JSON pela folha de compartilhamento e
  /// atualiza a data do último backup se o usuário não cancelou.
  Future<bool> exportAndShare() async {
    final data = await _repository.exportBackupData();
    final jsonText = encodeBackupJson(data);
    final exportedAt = data.exportedAt ?? _repository.now;
    final fileName = reportFileName(data.reportName ?? defaultReportName);
    final shared = await _io.shareBackupFile(
      fileName: fileName,
      jsonContent: jsonText,
    );
    if (shared) {
      await _repository.recordLastBackupAt(exportedAt);
    }
    return shared;
  }

  /// Prepara o JSON do relatório ativo e o prompt correspondente ao [mode].
  Future<AiExportPayload> prepareAiExport({AiPromptMode? mode}) async {
    final data = await _repository.exportBackupData();
    final jsonText = encodeBackupJson(data);
    final exportedAt = data.exportedAt ?? _repository.now;
    final reportName = data.reportName ?? defaultReportName;
    final fileName = reportFileName(reportName);
    final isEmpty =
        data.cards.isEmpty &&
        data.recurringItems.isEmpty &&
        data.annualItems.isEmpty;
    final chosenMode = mode ?? defaultAiPromptMode(isEmptyReport: isEmpty);
    final today = _repository.today;
    final prompt = buildAiPrompt(
      chosenMode,
      reportName: reportName,
      today: today,
      isEmptyReport: isEmpty,
      inlineJson: false,
    );
    final promptWithJson = buildPromptWithJson(
      chosenMode,
      reportName: reportName,
      today: today,
      isEmptyReport: isEmpty,
      jsonContent: jsonText,
    );
    return AiExportPayload(
      fileName: fileName,
      reportName: reportName,
      jsonContent: jsonText,
      exportedAt: exportedAt,
      isEmptyReport: isEmpty,
      mode: chosenMode,
      prompt: prompt,
      promptWithJson: promptWithJson,
    );
  }

  /// Recalcula os prompts mantendo o JSON já exportado no sheet.
  AiExportPayload withPromptMode(AiExportPayload current, AiPromptMode mode) {
    final today = _repository.today;
    final prompt = buildAiPrompt(
      mode,
      reportName: current.reportName,
      today: today,
      isEmptyReport: current.isEmptyReport,
      inlineJson: false,
    );
    final promptWithJson = buildPromptWithJson(
      mode,
      reportName: current.reportName,
      today: today,
      isEmptyReport: current.isEmptyReport,
      jsonContent: current.jsonContent,
    );
    return AiExportPayload(
      fileName: current.fileName,
      reportName: current.reportName,
      jsonContent: current.jsonContent,
      exportedAt: current.exportedAt,
      isEmptyReport: current.isEmptyReport,
      mode: mode,
      prompt: prompt,
      promptWithJson: promptWithJson,
    );
  }

  Future<List<InstalledAiApp>> getInstalledAiApps() =>
      _platform.getInstalledAiApps();

  /// Compartilha o arquivo `.json` diretamente para um app de IA no Android.
  Future<bool> shareToAiApp({
    required AiExportPayload payload,
    required InstalledAiApp app,
  }) async {
    final path = await _io.writeTempBackupFile(
      fileName: payload.fileName,
      jsonContent: payload.jsonContent,
    );
    final shared = await _platform.shareFileToApp(
      filePath: path,
      mimeType: 'application/json',
      packageName: app.packageName,
      text: payload.prompt,
    );
    if (shared) {
      await _repository.recordLastBackupAt(payload.exportedAt);
    }
    return shared;
  }

  /// Compartilha o arquivo `.json` pela folha padrão do sistema.
  Future<bool> shareExportPayload(AiExportPayload payload) async {
    final shared = await _io.shareBackupFile(
      fileName: payload.fileName,
      jsonContent: payload.jsonContent,
    );
    if (shared) {
      await _repository.recordLastBackupAt(payload.exportedAt);
    }
    return shared;
  }

  /// Abre o seletor de arquivos, valida o conteúdo e monta o relatório novo,
  /// sem gravar nada. Devolve `null` se o usuário cancelou a seleção e lança
  /// [InvalidBackupException] se o arquivo não puder ser importado.
  Future<ReportImport?> pickAndPreview() async {
    final file = await _io.pickBackupFile();
    if (file == null) return null;
    return previewFromFile(file);
  }

  /// Valida um arquivo recebido (do seletor ou "Abrir com") e calcula o diff.
  Future<ReportImport> previewFromFile(PickedBackup file) async {
    return _buildPreview(
      rawJson: file.content,
      proposedName: reportNameFromFile(file.name),
    );
  }

  /// Valida texto colado da IA (com ou sem bloco ```json) e calcula o diff.
  Future<ReportImport> previewFromText(
    String rawText, {
    String? fallbackName,
  }) async {
    return _buildPreview(
      rawJson: rawText,
      proposedName: null,
      fallbackName: fallbackName ?? 'Relatório da IA',
    );
  }

  Future<ReportImport> _buildPreview({
    required String rawJson,
    required String? proposedName,
    String fallbackName = 'Relatório importado',
  }) async {
    final today = _repository.today;
    switch (parseAndValidateBackup(rawJson, today: today)) {
      case BackupParseFailure(:final message):
        throw InvalidBackupException(message);
      case BackupParseSuccess(:final data, :final warnings):
        final reports = await _repository.readReports();
        final current = await _repository.exportBackupData();
        final baseName = (proposedName ?? data.reportName ?? fallbackName).trim();
        final plan = planReport(
          name: uniqueReportName(
            baseName.isEmpty ? fallbackName : baseName,
            reports.map((r) => r.name),
          ),
          incoming: data,
          today: today,
          warnings: warnings,
        );
        final diff = computeBackupDiff(
          current: current,
          incoming: plan.data,
          today: today,
        );
        return plan.copyWith(diff: diff);
    }
  }

  /// Cria o relatório novo (aceitando renomeação da conferência). Devolve o id.
  Future<int> createReport(ReportImport plan, {String? customName}) {
    final trimmed = customName?.trim();
    final finalName =
        trimmed != null && trimmed.isNotEmpty ? trimmed : plan.name;
    return _repository.createReport(finalName, plan.data);
  }

  Stream<PickedBackup> get incomingFiles => _platform.incomingFiles;

  Future<PickedBackup?> takeInitialIncomingFile() =>
      _platform.getInitialIncomingFile();

  void dispose() => _platform.dispose();
}
