import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Os pagamentos feitos num mês, do mais recente para o mais antigo.
class MonthPayments {
  const MonthPayments({required this.month, required this.payments});

  final MonthKey month;
  final List<MonthEntry> payments;

  int get totalCents => payments.fold(0, (sum, e) => sum + e.valueCents);
}

/// O que já foi pago de uma despesa (ou de um grupo delas), por mês, do mais
/// recente para o mais antigo. O dia só ordena a lista: não entra em cálculo.
class PaymentHistory {
  const PaymentHistory(this.months);

  factory PaymentHistory.of(
    Map<MonthKey, List<MonthEntry>> entriesByMonth,
    bool Function(MonthEntry) test,
  ) {
    final keys = entriesByMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    final months = [
      for (final month in keys)
        MonthPayments(
          month: month,
          payments:
              entriesByMonth[month]!.where((e) => e.isDone && test(e)).toList()
                ..sort(_newestFirst),
        ),
    ];
    return PaymentHistory([
      for (final m in months)
        if (m.payments.isNotEmpty) m,
    ]);
  }

  final List<MonthPayments> months;

  int get count => months.fold(0, (sum, m) => sum + m.payments.length);
  int get totalCents => months.fold(0, (sum, m) => sum + m.totalCents);
}

/// Sem dia informado vai para o fim.
int _newestFirst(MonthEntry a, MonthEntry b) {
  final (dayA, dayB) = (a.paidOn, b.paidOn);
  if (dayA == null || dayB == null) {
    if (dayA == dayB) return a.name.compareTo(b.name);
    return dayA == null ? 1 : -1;
  }
  final byDay = dayB.compareTo(dayA);
  return byDay != 0 ? byDay : a.name.compareTo(b.name);
}
