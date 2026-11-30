import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Lançamento pendente de confirmação no mês.
class PendingItem {
  const PendingItem({required this.entry, required this.isOverdue});

  final MonthEntry entry;

  /// Verdadeiro quando a data prevista já passou (ou o mês já passou).
  final bool isOverdue;
}

/// Pendências de um mês: separadas em com data passada e próximas.
class MonthPendencies {
  const MonthPendencies({required this.overdue, required this.upcoming});

  final List<PendingItem> overdue;
  final List<PendingItem> upcoming;

  List<PendingItem> get all => [...overdue, ...upcoming];
  int get totalCount => overdue.length + upcoming.length;
  int get overdueCount => overdue.length;
  bool get isEmpty => overdue.isEmpty && upcoming.isEmpty;
}

/// Lista os lançamentos ainda não confirmados do mês (exceto detalhes no
/// cartão e itens "não ocorreu"), separando os com data já passada.
MonthPendencies pendingItemsOf({
  required MonthKey month,
  required List<MonthEntry> entries,
  required MonthKey today,
  required int todayDay,
}) {
  final overdue = <PendingItem>[];
  final upcoming = <PendingItem>[];

  for (final e in entries) {
    if (e.status != EntryStatus.pending || e.isCardDetail) continue;
    final isOverdue = switch (month.compareTo(today)) {
      < 0 => true,
      > 0 => false,
      _ => e.day != null && e.day! < todayDay,
    };
    final item = PendingItem(entry: e, isOverdue: isOverdue);
    if (isOverdue) {
      overdue.add(item);
    } else {
      upcoming.add(item);
    }
  }

  int byDayThenName(PendingItem a, PendingItem b) {
    final dayCmp = (a.entry.day ?? 99).compareTo(b.entry.day ?? 99);
    if (dayCmp != 0) return dayCmp;
    return a.entry.name.compareTo(b.entry.name);
  }

  overdue.sort(byDayThenName);
  upcoming.sort(byDayThenName);
  return MonthPendencies(overdue: overdue, upcoming: upcoming);
}

/// Meses anteriores a `currentMonth` (a partir de `firstMonth`) que ainda
/// não foram fechados (D5 — virada de mês).
List<MonthKey> unclosedPreviousMonths({
  required MonthKey currentMonth,
  required MonthKey firstMonth,
  required List<MonthRecord> months,
}) {
  if (!currentMonth.isAfter(firstMonth)) return const [];
  final closed = {
    for (final m in months)
      if (m.isClosed) m.monthKey,
  };
  return [
    for (final m in firstMonth.rangeTo(currentMonth.previous))
      if (!closed.contains(m)) m,
  ];
}
