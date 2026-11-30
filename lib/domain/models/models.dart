/// Entidades imutáveis do domínio. Dart puro: sem Flutter e sem Drift.
library;

import '../../core/month/month_key.dart';

/// Receita ou despesa (itens do mês base e anuais).
enum FlowKind { income, expense }

/// Tipo de lançamento do mês. `card` é a fatura de um cartão.
enum EntryKind { income, expense, card }

/// De onde o lançamento veio.
enum EntrySource { recurring, annual, card, oneOff, adjustment }

/// Status gravado. "Alterado" e "Ajustado" são derivados (veja `entry_state`).
enum EntryStatus { pending, done, skipped }

/// Receita ou despesa recorrente do mês base.
class RecurringItem {
  const RecurringItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.amountCents,
    this.day,
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.validFrom,
    this.validTo,
    this.sortOrder = 0,
  });

  final int id;
  final FlowKind kind;
  final String name;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;

  /// Despesa: depósito no investimento. Receita: saque do investimento.
  final bool isInvestmentMove;

  /// `null` = desde sempre.
  final MonthKey? validFrom;

  /// `null` = sem fim. Preenchido quando o item é encerrado.
  final MonthKey? validTo;
  final int sortOrder;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);
}

/// Item que acontece uma vez por ano, num mês fixo, com o valor inteiro.
class AnnualItem {
  const AnnualItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.monthOfYear,
    required this.amountCents,
    this.day,
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.validFrom,
    this.validTo,
  });

  final int id;
  final FlowKind kind;
  final String name;
  final int monthOfYear;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool occursIn(MonthKey month) =>
      month.month == monthOfYear && _inRange(month, validFrom, validTo);
}

/// Cartão de crédito com meta mensal e dia de pagamento da fatura.
class CreditCard {
  const CreditCard({
    required this.id,
    required this.nickname,
    required this.goalCents,
    required this.paymentDay,
    this.lastDigits,
    this.validFrom,
    this.validTo,
    this.sortOrder = 0,
  });

  final int id;
  final String nickname;

  /// Só os 4 últimos dígitos, nunca o número completo.
  final String? lastDigits;
  final int goalCents;
  final int paymentDay;
  final MonthKey? validFrom;
  final MonthKey? validTo;
  final int sortOrder;

  String get label => lastDigits == null || lastDigits!.isEmpty
      ? nickname
      : '$nickname •$lastDigits';

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);
}

/// Uma linha do mês: receita, despesa ou fatura de cartão.
class MonthEntry {
  const MonthEntry({
    this.id,
    required this.monthKey,
    required this.kind,
    required this.source,
    this.sourceId,
    required this.name,
    required this.baseCents,
    required this.plannedCents,
    this.actualCents,
    this.goalCents,
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.status = EntryStatus.pending,
    this.day,
    this.note,
  });

  /// `null` enquanto o mês é só projeção (não gravado).
  final int? id;
  final MonthKey monthKey;
  final EntryKind kind;
  final EntrySource source;
  final int? sourceId;

  /// Cópia do nome: renomear no mês base não reescreve o histórico.
  final String name;

  /// Valor do mês base (ou da meta, no cartão) quando o mês foi gerado.
  final int baseCents;

  /// Valor previsto neste mês (começa igual ao base).
  final int plannedCents;

  /// Valor real. Na fatura, é o total real informado.
  final int? actualCents;

  /// Só no cartão: a meta do mês.
  final int? goalCents;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final EntryStatus status;
  final int? day;
  final String? note;

  /// O valor que conta no mês: o real, se houver; senão, o previsto.
  int get valueCents => actualCents ?? plannedCents;

  bool get isSkipped => status == EntryStatus.skipped;

  /// Despesa paga no cartão: é detalhe da fatura e não soma no caixa.
  bool get isCardDetail => kind == EntryKind.expense && paidWithCardId != null;

  bool get isFromBase =>
      source == EntrySource.recurring ||
      source == EntrySource.annual ||
      source == EntrySource.card;

  /// Ainda igual ao que foi gerado (o mês base pode atualizá-lo).
  bool get isUntouched =>
      status == EntryStatus.pending &&
      actualCents == null &&
      plannedCents == baseCents;

  MonthEntry copyWith({
    int? id,
    MonthKey? monthKey,
    String? name,
    int? baseCents,
    int? plannedCents,
    int? Function()? actualCents,
    int? Function()? goalCents,
    int? Function()? paidWithCardId,
    bool? isInvestmentMove,
    EntryStatus? status,
    int? Function()? day,
    String? Function()? note,
  }) {
    return MonthEntry(
      id: id ?? this.id,
      monthKey: monthKey ?? this.monthKey,
      kind: kind,
      source: source,
      sourceId: sourceId,
      name: name ?? this.name,
      baseCents: baseCents ?? this.baseCents,
      plannedCents: plannedCents ?? this.plannedCents,
      actualCents: actualCents != null ? actualCents() : this.actualCents,
      goalCents: goalCents != null ? goalCents() : this.goalCents,
      paidWithCardId: paidWithCardId != null
          ? paidWithCardId()
          : this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      status: status ?? this.status,
      day: day != null ? day() : this.day,
      note: note != null ? note() : this.note,
    );
  }

  /// Chave de origem, usada para não gerar o mesmo item duas vezes.
  String? get originKey => isFromBase ? '${source.name}:$sourceId' : null;
}

/// Estado de um mês gravado.
class MonthRecord {
  const MonthRecord({
    required this.monthKey,
    this.closedAt,
    this.investmentDeltaCents,
    this.closingBalanceCents,
  });

  final MonthKey monthKey;
  final DateTime? closedAt;

  /// Retrato do fechamento: quanto entrou (ou saiu) do investimento.
  final int? investmentDeltaCents;

  /// Retrato do fechamento: saldo do investimento no fim do mês.
  final int? closingBalanceCents;

  bool get isClosed => closedAt != null;
}

/// Movimento direto no investimento. No MVP, só rendimentos.
/// Perda não é movimento: entra como despesa extra no mês.
class InvestmentMove {
  const InvestmentMove({
    required this.id,
    required this.monthKey,
    required this.day,
    required this.amountCents,
    this.note,
  });

  final int id;
  final MonthKey monthKey;
  final int day;
  final int amountCents;
  final String? note;
}

/// Configurações do app.
class AppSettings {
  const AppSettings({
    required this.firstMonth,
    this.initialInvestmentCents = 0,
  });

  /// Primeiro mês do app. O valor investido inicial é o saldo no começo dele.
  final MonthKey firstMonth;
  final int initialInvestmentCents;
}

bool _inRange(MonthKey month, MonthKey? from, MonthKey? to) {
  if (from != null && month.isBefore(from)) return false;
  if (to != null && month.isAfter(to)) return false;
  return true;
}
