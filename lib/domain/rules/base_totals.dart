import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'month_generator.dart';
import 'month_summary.dart';

/// Totais do mês base: o que ele gera em `month`, sem os itens anuais. Assim,
/// cartões, despesas fixas e receitas fixas somam aqui como somam no mês.
MonthSummary baseTotals({
  required MonthKey month,
  required List<RecurringItem> recurring,
  required List<CreditCard> cards,
}) => MonthSummary.of(
  generateMonth(
    month: month,
    recurring: recurring,
    annual: const [],
    cards: cards,
  ),
);
