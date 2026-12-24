import 'card_rules.dart';
import 'month_summary.dart';

/// Os cartões de um banco no mês: uma fatura só.
class BankInvoice {
  const BankInvoice({required this.label, required this.cards});

  final String label;
  final List<CardStatus> cards;

  /// Valor real da fatura, nunca a meta.
  int get spentCents => cards.fold(0, (sum, c) => sum + c.spentCents);

  bool get isPaid => cards.every((c) => c.entry.isDone);

  GoalProgress get progress => GoalProgress.total(cards.map((c) => c.progress));

  /// Os cartões desta fatura.
  bool contains(int? cardId) => cards.any((c) => c.entry.sourceId == cardId);
}

/// Junta os cartões por banco, na ordem em que aparecem. Os que não têm banco
/// ficam juntos no fim.
List<BankInvoice> groupByBank(
  List<CardStatus> cards,
  String? Function(int? cardId) bankOf,
) {
  final banks = <String, (String, List<CardStatus>)>{};
  final others = <CardStatus>[];
  for (final c in cards) {
    final name = bankOf(c.entry.sourceId)?.trim() ?? '';
    if (name.isEmpty) {
      others.add(c);
    } else {
      banks.putIfAbsent(name.toLowerCase(), () => (name, [])).$2.add(c);
    }
  }
  return [
    for (final (label, cards) in banks.values)
      BankInvoice(label: label, cards: cards),
    if (others.isNotEmpty)
      BankInvoice(
        label: banks.isEmpty ? 'Cartões' : 'Outros cartões',
        cards: others,
      ),
  ];
}
