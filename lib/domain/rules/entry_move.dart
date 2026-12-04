import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Move um lançamento para `targetMonth`, preservando o mês de origem
/// (`referenceMonthKey`) para não ser gerado de novo no mês original.
///
/// O lançamento conta no mês em que está, não importa o dia do pagamento.
MonthEntry moveEntryToMonth(MonthEntry entry, MonthKey targetMonth) {
  final origin = entry.effectiveReferenceMonth;
  final newRef = targetMonth == origin ? null : origin;
  return entry.copyWith(monthKey: targetMonth, referenceMonthKey: () => newRef);
}
