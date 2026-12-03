/// Situação do gasto em relação à meta do cartão.
enum GoalLevel { ok, near, over }

/// Gasto contra meta, de um cartão ou de todos somados.
class GoalProgress {
  const GoalProgress({required this.spentCents, required this.goalCents});

  /// Soma de vários cartões (a barra geral do Início).
  factory GoalProgress.total(Iterable<GoalProgress> items) => GoalProgress(
    spentCents: items.fold(0, (sum, p) => sum + p.spentCents),
    goalCents: items.fold(0, (sum, p) => sum + p.goalCents),
  );

  /// A partir deste percentual da meta, a barra entra em alerta.
  static const nearPercent = 80;

  final int spentCents;
  final int goalCents;

  /// Quanto falta para a meta (negativo quando estoura).
  int get remainingCents => goalCents - spentCents;

  /// Percentual inteiro da meta, arredondado para baixo. `null` sem meta.
  int? get percent => goalCents <= 0 ? null : spentCents * 100 ~/ goalCents;

  /// Preenchimento da barra, de 0 a 1.
  double get fraction {
    if (goalCents <= 0) return spentCents > 0 ? 1 : 0;
    return (spentCents / goalCents).clamp(0, 1).toDouble();
  }

  GoalLevel get level {
    if (spentCents > goalCents) return GoalLevel.over;
    final p = percent;
    return p != null && p >= nearPercent ? GoalLevel.near : GoalLevel.ok;
  }
}
