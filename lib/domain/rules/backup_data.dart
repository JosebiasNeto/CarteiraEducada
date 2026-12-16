import '../../core/app_info.dart';
import '../../core/month/month_key.dart';
import '../models/models.dart';

const backupAppId = 'carteira_educada';
const backupAppVersion = appVersion;

/// Chaves das configurações gravadas que também vão no arquivo.
const settingFirstMonth = 'firstMonth';
const settingInitialInvestment = 'initialInvestmentCents';
const settingMonthlyGoal = 'monthlyInvestmentGoalCents';
const settingAnnualRate = 'annualRateBps';
const settingSelicUpdatedAt = 'selicUpdatedAt';

/// Retrato completo de um relatório (D8).
class BackupData {
  const BackupData({
    this.reportName,
    required this.appVersion,
    this.exportedAt,
    required this.settings,
    required this.recurringItems,
    required this.annualItems,
    required this.cards,
    required this.months,
    required this.entries,
    required this.investmentMoves,
    this.entriesFollowBase = false,
  });

  final String? reportName;
  final String appVersion;
  final DateTime? exportedAt;
  final Map<String, String> settings;
  final List<RecurringItem> recurringItems;
  final List<AnnualItem> annualItems;
  final List<CreditCard> cards;
  final List<MonthKey> months;
  final List<MonthEntry> entries;
  final List<InvestmentMove> investmentMoves;

  /// Formato v3: do mês atual em diante, o que está previsto e sem alteração
  /// segue o mês base do arquivo.
  final bool entriesFollowBase;
}

sealed class BackupParseResult {
  const BackupParseResult();
}

class BackupParseSuccess extends BackupParseResult {
  const BackupParseSuccess(this.data, {this.warnings = const []});

  final BackupData data;

  /// O que foi ignorado ou completado na leitura (mostrado no resumo).
  final List<String> warnings;
}

class BackupParseFailure extends BackupParseResult {
  const BackupParseFailure(this.message);

  final String message;
}

/// Lembrete discreto de backup após `days` dias sem exportar.
bool isBackupReminderDue({
  required DateTime? lastBackupAt,
  required DateTime? installedAt,
  required DateTime now,
  int days = 30,
}) {
  final reference = lastBackupAt ?? installedAt;
  if (reference == null) return false;
  return now.difference(reference).inDays >= days;
}
