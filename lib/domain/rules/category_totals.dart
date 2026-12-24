import '../models/models.dart';

/// Soma consolidada de gastos em uma categoria (sem duplicar faturas vs. despesas).
class CategoryTotal {
  const CategoryTotal({required this.name, required this.cents});

  final String name;
  final int cents;
}

/// O que já foi gasto, sem metas nem previsões: agrega despesas do caixa (por `category`) + `categoryTotals` das faturas
/// de cartão de crédito em ordem decrescente de valor.
List<CategoryTotal> computeCategoryBreakdown(List<MonthEntry> entries) {
  final totals = <String, int>{};

  void add(String rawName, int cents) {
    if (cents <= 0) return;
    final name = rawName.trim().isEmpty ? 'Outros' : rawName.trim();
    totals[name] = (totals[name] ?? 0) + cents;
  }

  for (final e in entries) {
    if (e.isSkipped || e.isInvestmentMove) continue;
    if (e.kind == EntryKind.expense && !e.isCardDetail) {
      if (e.isDone) add(e.category ?? 'Caixa / Sem categoria', e.realCents);
    } else if (e.kind == EntryKind.card) {
      if (e.categoryTotals.isNotEmpty) {
        var categorizedSum = 0;
        for (final pair in e.categoryTotals.entries) {
          add(pair.key, pair.value);
          categorizedSum += pair.value;
        }
        final rest = e.realCents - categorizedSum;
        if (rest > 0) {
          add('Cartão (não categorizado)', rest);
        }
      } else {
        add('Cartão (${e.name})', e.realCents);
      }
    }
  }

  final list = [
    for (final entry in totals.entries)
      CategoryTotal(name: entry.key, cents: entry.value),
  ]..sort((a, b) => b.cents.compareTo(a.cents));
  return list;
}
