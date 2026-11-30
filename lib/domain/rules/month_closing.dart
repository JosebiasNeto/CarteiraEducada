import '../../core/month/month_key.dart';
import '../models/models.dart';
import 'investment_balance.dart';
import 'month_summary.dart';

/// Ajuste sugerido para o mês bater. Nunca é criado sozinho.
class SuggestedAdjustment {
  const SuggestedAdjustment({required this.kind, required this.amountCents});

  /// `income` = receita extra; `expense` = despesa extra (ex.: perda).
  final FlowKind kind;
  final int amountCents;

  String get label => kind == FlowKind.income
      ? 'Receita extra de ajuste'
      : 'Despesa extra de ajuste';
}

class ClosingCheck {
  const ClosingCheck({
    required this.blockers,
    required this.warnings,
    required this.deltaCents,
    required this.expectedBalanceCents,
    this.adjustment,
  });

  /// Travas lógicas: com qualquer uma, o mês não fecha.
  final List<String> blockers;

  /// Só avisos: não impedem o fechamento.
  final List<String> warnings;
  final int deltaCents;
  final int expectedBalanceCents;
  final SuggestedAdjustment? adjustment;

  bool get canClose => blockers.isEmpty && adjustment == null;
}

/// Confere se o mês pode fechar.
///
/// Travas lógicas (o resto é livre):
/// - o mês não é futuro e não é anterior ao primeiro mês do app;
/// - o mês anterior (a partir do primeiro mês) está fechado, porque o saldo
///   esperado depende dele;
/// - o saldo do investimento não fica negativo (sugere receita extra);
/// - o saldo real informado bate com o esperado (sugere receita extra se o
///   real for maior e despesa extra se for menor; perda entra como despesa).
ClosingCheck checkClosing({
  required MonthKey month,
  required MonthKey today,
  required List<MonthEntry> entries,
  required InvestmentLedger ledger,
  int? informedBalanceCents,
}) {
  final blockers = <String>[];
  final warnings = <String>[];
  final summary = MonthSummary.of(entries);
  final delta = summary.investmentDeltaCents;
  final expected = ledger.expectedEndOf(month, delta);
  final first = ledger.settings.firstMonth;

  if (month.isAfter(today)) {
    blockers.add('Mês futuro: feche quando ele chegar.');
  }
  if (month.isBefore(first)) {
    blockers.add(
      'Mês anterior ao primeiro mês do app (${first.label}). '
      'Mude o primeiro mês em Configurações.',
    );
  }
  final previous = month.previous;
  if (!previous.isBefore(first)) {
    final prevRecord = ledger.months
        .where((m) => m.monthKey == previous)
        .firstOrNull;
    if (prevRecord == null || !prevRecord.isClosed) {
      blockers.add('Feche ${previous.label} antes.');
    }
  }
  if (summary.pendingCount > 0) {
    warnings.add(
      '${summary.pendingCount} lançamento(s) ainda não confirmado(s).',
    );
  }
  for (final card in summary.cards) {
    if (card.actualCents == null) {
      warnings.add('${card.entry.name}: fatura sem valor real (vale a meta).');
    }
  }

  SuggestedAdjustment? adjustment;
  if (blockers.isEmpty) {
    if (informedBalanceCents != null && informedBalanceCents != expected) {
      final diff = informedBalanceCents - expected;
      adjustment = SuggestedAdjustment(
        kind: diff > 0 ? FlowKind.income : FlowKind.expense,
        amountCents: diff.abs(),
      );
    } else if (expected < 0) {
      adjustment = SuggestedAdjustment(
        kind: FlowKind.income,
        amountCents: -expected,
      );
    }
  }

  return ClosingCheck(
    blockers: blockers,
    warnings: warnings,
    deltaCents: delta,
    expectedBalanceCents: expected,
    adjustment: adjustment,
  );
}

/// Meses que precisam ser reabertos quando `edited` muda. Se ele estiver
/// fechado, reabre ele e todos os fechados depois dele (o saldo esperado
/// deles depende dele). Se estiver aberto, nada muda.
List<MonthKey> monthsToReopen(MonthKey edited, List<MonthRecord> months) {
  final editedRecord = months.where((m) => m.monthKey == edited).firstOrNull;
  if (editedRecord == null || !editedRecord.isClosed) return const [];
  return [
    for (final m in months)
      if (m.isClosed && !m.monthKey.isBefore(edited)) m.monthKey,
  ]..sort();
}
