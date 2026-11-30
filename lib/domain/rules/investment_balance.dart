import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Linha do extrato do investimento.
enum StatementLineType { initial, monthResult, yield }

class StatementLine {
  const StatementLine({
    required this.type,
    required this.monthKey,
    required this.amountCents,
    this.day,
    this.note,
    this.move,
  });

  final StatementLineType type;
  final MonthKey monthKey;
  final int amountCents;
  final int? day;
  final String? note;

  /// Preenchido apenas para linhas de rendimento, permitindo exclusão.
  final InvestmentMove? move;
}

/// Saldo único do investimento:
/// valor inicial + resultado dos meses fechados + rendimentos.
class InvestmentLedger {
  const InvestmentLedger({
    required this.settings,
    required this.months,
    required this.moves,
  });

  final AppSettings settings;
  final List<MonthRecord> months;
  final List<InvestmentMove> moves;

  bool _counts(MonthKey m) => !m.isBefore(settings.firstMonth);

  Iterable<MonthRecord> get _closed =>
      months.where((m) => m.isClosed && _counts(m.monthKey));

  Iterable<InvestmentMove> get _yields =>
      moves.where((m) => _counts(m.monthKey));

  /// Saldo atual: rendimentos somam na hora; o resultado do mês só no fechamento.
  int get currentBalanceCents =>
      settings.initialInvestmentCents +
      _closed.fold<int>(0, (s, m) => s + (m.investmentDeltaCents ?? 0)) +
      _yields.fold<int>(0, (s, m) => s + m.amountCents);

  /// Saldo no começo de `month` (antes do resultado e dos rendimentos dele).
  int balanceAtStartOf(MonthKey month) =>
      settings.initialInvestmentCents +
      _closed
          .where((m) => m.monthKey.isBefore(month))
          .fold<int>(0, (s, m) => s + (m.investmentDeltaCents ?? 0)) +
      _yields
          .where((m) => m.monthKey.isBefore(month))
          .fold<int>(0, (s, m) => s + m.amountCents);

  int yieldsIn(MonthKey month) => moves
      .where((m) => m.monthKey == month)
      .fold<int>(0, (s, m) => s + m.amountCents);

  /// Saldo esperado no fim de `month` se ele fechar com `deltaCents`.
  int expectedEndOf(MonthKey month, int deltaCents) =>
      balanceAtStartOf(month) + deltaCents + yieldsIn(month);

  /// Extrato em ordem: valor inicial, rendimentos e resultado de cada mês.
  List<StatementLine> get statement {
    final lines = <StatementLine>[
      StatementLine(
        type: StatementLineType.initial,
        monthKey: settings.firstMonth,
        amountCents: settings.initialInvestmentCents,
      ),
    ];
    final byMonth = <MonthKey>{
      ..._closed.map((m) => m.monthKey),
      ..._yields.map((m) => m.monthKey),
    }.toList()..sort();
    for (final month in byMonth) {
      final yields = _yields.where((m) => m.monthKey == month).toList()
        ..sort((a, b) => a.day.compareTo(b.day));
      for (final y in yields) {
        lines.add(
          StatementLine(
            type: StatementLineType.yield,
            monthKey: month,
            amountCents: y.amountCents,
            day: y.day,
            note: y.note,
            move: y,
          ),
        );
      }
      for (final m in _closed.where((m) => m.monthKey == month)) {
        lines.add(
          StatementLine(
            type: StatementLineType.monthResult,
            monthKey: month,
            amountCents: m.investmentDeltaCents ?? 0,
          ),
        );
      }
    }
    return lines;
  }
}
