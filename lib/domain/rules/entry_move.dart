import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'month_closing.dart';

/// Move um lançamento para `targetMonth`, preservando o mês de origem
/// (`referenceMonthKey`) para não ser gerado de novo no mês original.
///
/// O pagamento conta no mês em que é pago.
MonthEntry moveEntryToMonth(
  MonthEntry entry,
  MonthKey targetMonth, {
  int? day,
}) {
  final origin = entry.effectiveReferenceMonth;
  final newRef = targetMonth == origin ? null : origin;
  final targetDay = day ?? entry.day;
  return entry.copyWith(
    monthKey: targetMonth,
    referenceMonthKey: () => newRef,
    day: () => targetDay == null ? null : targetMonth.clampDay(targetDay),
  );
}

/// Meses fechados que precisam ser reabertos ao mover um item de `from`
/// para `to`.
List<MonthKey> monthsToReopenForMove(
  MonthKey from,
  MonthKey to,
  List<MonthRecord> months,
) {
  final set = <MonthKey>{
    ...monthsToReopen(from, months),
    ...monthsToReopen(to, months),
  };
  return set.toList()..sort();
}
