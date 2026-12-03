import '../models/models.dart';

const backupAppId = 'carteira_educada';
const backupAppVersion = '0.5.0';

/// Chaves das configurações gravadas que também vão no arquivo.
const settingFirstMonth = 'firstMonth';
const settingInitialInvestment = 'initialInvestmentCents';

/// Retrato completo dos dados do app (D8).
class BackupData {
  const BackupData({
    required this.appVersion,
    this.exportedAt,
    required this.settings,
    required this.recurringItems,
    required this.annualItems,
    required this.cards,
    required this.months,
    required this.entries,
    required this.investmentMoves,
  });

  final String appVersion;
  final DateTime? exportedAt;
  final Map<String, String> settings;
  final List<RecurringItem> recurringItems;
  final List<AnnualItem> annualItems;
  final List<CreditCard> cards;
  final List<MonthRecord> months;
  final List<MonthEntry> entries;
  final List<InvestmentMove> investmentMoves;

  BackupSummary get summary => BackupSummary(
    exportedAt: exportedAt,
    appVersion: appVersion,
    recurringCount: recurringItems.length,
    annualCount: annualItems.length,
    cardsCount: cards.length,
    monthsCount: months.length,
    entriesCount: entries.length,
    movesCount: investmentMoves.length,
  );
}

/// Resumo exibido ao usuário antes de confirmar a restauração.
class BackupSummary {
  const BackupSummary({
    this.exportedAt,
    required this.appVersion,
    required this.recurringCount,
    required this.annualCount,
    required this.cardsCount,
    required this.monthsCount,
    required this.entriesCount,
    required this.movesCount,
  });

  final DateTime? exportedAt;
  final String appVersion;
  final int recurringCount;
  final int annualCount;
  final int cardsCount;
  final int monthsCount;
  final int entriesCount;
  final int movesCount;

  String get description {
    final parts = [
      '$cardsCount ${cardsCount == 1 ? 'cartão' : 'cartões'}',
      '$recurringCount ${recurringCount == 1 ? 'item fixo' : 'itens fixos'}',
      if (annualCount > 0)
        '$annualCount ${annualCount == 1 ? 'item anual' : 'itens anuais'}',
      '$monthsCount ${monthsCount == 1 ? 'mês' : 'meses'}',
      '$entriesCount ${entriesCount == 1 ? 'lançamento' : 'lançamentos'}',
      if (movesCount > 0)
        '$movesCount ${movesCount == 1 ? 'rendimento' : 'rendimentos'}',
    ];
    return parts.join(', ');
  }
}

sealed class BackupParseResult {
  const BackupParseResult();
}

class BackupParseSuccess extends BackupParseResult {
  const BackupParseSuccess(this.data, {this.warnings = const []});

  final BackupData data;

  /// O que foi ignorado ou completado na leitura (mostrado na prévia).
  final List<String> warnings;
  BackupSummary get summary => data.summary;
}

class BackupParseFailure extends BackupParseResult {
  const BackupParseFailure(this.message);

  final String message;
}

/// Nome padrão do arquivo de backup: `carteira-educada-AAAA-MM-DD.json`.
String backupFileName(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return 'carteira-educada-$y-$m-$d.json';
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
