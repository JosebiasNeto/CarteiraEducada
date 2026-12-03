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

/// Versão com vigência de um item recorrente (D6).
class RecurringVersion {
  const RecurringVersion({
    this.id,
    required this.itemId,
    required this.name,
    required this.amountCents,
    this.day,
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.validFrom,
    this.validTo,
  });

  final int? id;
  final int itemId;
  final String name;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);

  RecurringVersion copyWith({
    int? id,
    int? itemId,
    String? name,
    int? amountCents,
    int? Function()? day,
    int? Function()? paidWithCardId,
    bool? isInvestmentMove,
    MonthKey? Function()? validFrom,
    MonthKey? Function()? validTo,
  }) {
    return RecurringVersion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      day: day != null ? day() : this.day,
      paidWithCardId: paidWithCardId != null
          ? paidWithCardId()
          : this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom != null ? validFrom() : this.validFrom,
      validTo: validTo != null ? validTo() : this.validTo,
    );
  }
}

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
    this.versions = const [],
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

  /// Histórico de versões por vigência (D6). Vazio usa os próprios campos.
  final List<RecurringVersion> versions;

  List<RecurringVersion> get effectiveVersions => versions.isNotEmpty
      ? versions
      : [
          RecurringVersion(
            itemId: id,
            name: name,
            amountCents: amountCents,
            day: day,
            paidWithCardId: paidWithCardId,
            isInvestmentMove: isInvestmentMove,
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  /// Resolve a versão vigente em `month`, ou `null` se não vigorar.
  RecurringItem? at(MonthKey month) {
    if (versions.isEmpty) return _inRange(month, validFrom, validTo) ? this : null;
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return RecurringItem(
          id: id,
          kind: kind,
          name: v.name,
          amountCents: v.amountCents,
          day: v.day,
          paidWithCardId: v.paidWithCardId,
          isInvestmentMove: v.isInvestmentMove,
          validFrom: v.validFrom,
          validTo: v.validTo,
          sortOrder: sortOrder,
          versions: versions,
        );
      }
    }
    return null;
  }

  bool isActiveIn(MonthKey month) => at(month) != null;

  /// Vigorando em `today` ou em algum mês futuro (para exibir em Configurações).
  bool isActiveOrFuture(MonthKey today) {
    if (versions.isEmpty) {
      return _isActiveOrFutureRange(today, validFrom, validTo);
    }
    return versions.any(
      (v) => _isActiveOrFutureRange(today, v.validFrom, v.validTo),
    );
  }

  /// Versão vigente em `today`, ou a próxima futura (se ainda vai começar).
  RecurringItem currentOrNext(MonthKey today) {
    final now = at(today);
    if (now != null) return now;
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    if (future.isEmpty) return this;
    final v = future.first;
    return RecurringItem(
      id: id,
      kind: kind,
      name: v.name,
      amountCents: v.amountCents,
      day: v.day,
      paidWithCardId: v.paidWithCardId,
      isInvestmentMove: v.isInvestmentMove,
      validFrom: v.validFrom,
      validTo: v.validTo,
      sortOrder: sortOrder,
      versions: versions,
    );
  }

  /// Próxima versão agendada depois de `today`, se houver.
  RecurringVersion? nextChangeAfter(MonthKey today) {
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    return future.firstOrNull;
  }
}

/// Versão com vigência de um item anual (D6).
class AnnualVersion {
  const AnnualVersion({
    this.id,
    required this.itemId,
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

  final int? id;
  final int itemId;
  final FlowKind kind;
  final String name;
  final int monthOfYear;
  final int amountCents;
  final int? day;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);

  AnnualVersion copyWith({
    int? id,
    int? itemId,
    FlowKind? kind,
    String? name,
    int? monthOfYear,
    int? amountCents,
    int? Function()? day,
    int? Function()? paidWithCardId,
    bool? isInvestmentMove,
    MonthKey? Function()? validFrom,
    MonthKey? Function()? validTo,
  }) {
    return AnnualVersion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      amountCents: amountCents ?? this.amountCents,
      day: day != null ? day() : this.day,
      paidWithCardId: paidWithCardId != null
          ? paidWithCardId()
          : this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      validFrom: validFrom != null ? validFrom() : this.validFrom,
      validTo: validTo != null ? validTo() : this.validTo,
    );
  }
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
    this.versions = const [],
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
  final List<AnnualVersion> versions;

  List<AnnualVersion> get effectiveVersions => versions.isNotEmpty
      ? versions
      : [
          AnnualVersion(
            itemId: id,
            kind: kind,
            name: name,
            monthOfYear: monthOfYear,
            amountCents: amountCents,
            day: day,
            paidWithCardId: paidWithCardId,
            isInvestmentMove: isInvestmentMove,
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  AnnualItem? at(MonthKey month) {
    if (versions.isEmpty) return _inRange(month, validFrom, validTo) ? this : null;
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return AnnualItem(
          id: id,
          kind: v.kind,
          name: v.name,
          monthOfYear: v.monthOfYear,
          amountCents: v.amountCents,
          day: v.day,
          paidWithCardId: v.paidWithCardId,
          isInvestmentMove: v.isInvestmentMove,
          validFrom: v.validFrom,
          validTo: v.validTo,
          versions: versions,
        );
      }
    }
    return null;
  }

  bool occursIn(MonthKey month) {
    final active = at(month);
    return active != null && month.month == active.monthOfYear;
  }

  bool isActiveOrFuture(MonthKey today) {
    if (versions.isEmpty) {
      return _isActiveOrFutureRange(today, validFrom, validTo);
    }
    return versions.any(
      (v) => _isActiveOrFutureRange(today, v.validFrom, v.validTo),
    );
  }

  AnnualItem currentOrNext(MonthKey today) {
    final now = at(today);
    if (now != null) return now;
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    if (future.isEmpty) return this;
    final v = future.first;
    return AnnualItem(
      id: id,
      kind: v.kind,
      name: v.name,
      monthOfYear: v.monthOfYear,
      amountCents: v.amountCents,
      day: v.day,
      paidWithCardId: v.paidWithCardId,
      isInvestmentMove: v.isInvestmentMove,
      validFrom: v.validFrom,
      validTo: v.validTo,
      versions: versions,
    );
  }

  AnnualVersion? nextChangeAfter(MonthKey today) {
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    return future.firstOrNull;
  }
}

/// Versão com vigência de um cartão de crédito (D6).
class CardVersion {
  const CardVersion({
    this.id,
    required this.cardId,
    required this.nickname,
    this.lastDigits,
    required this.goalCents,
    required this.paymentDay,
    this.validFrom,
    this.validTo,
  });

  final int? id;
  final int cardId;
  final String nickname;
  final String? lastDigits;
  final int goalCents;
  final int paymentDay;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);

  CardVersion copyWith({
    int? id,
    int? cardId,
    String? nickname,
    String? Function()? lastDigits,
    int? goalCents,
    int? paymentDay,
    MonthKey? Function()? validFrom,
    MonthKey? Function()? validTo,
  }) {
    return CardVersion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      nickname: nickname ?? this.nickname,
      lastDigits: lastDigits != null ? lastDigits() : this.lastDigits,
      goalCents: goalCents ?? this.goalCents,
      paymentDay: paymentDay ?? this.paymentDay,
      validFrom: validFrom != null ? validFrom() : this.validFrom,
      validTo: validTo != null ? validTo() : this.validTo,
    );
  }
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
    this.versions = const [],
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
  final List<CardVersion> versions;

  String get label => lastDigits == null || lastDigits!.isEmpty
      ? nickname
      : '$nickname •$lastDigits';

  List<CardVersion> get effectiveVersions => versions.isNotEmpty
      ? versions
      : [
          CardVersion(
            cardId: id,
            nickname: nickname,
            lastDigits: lastDigits,
            goalCents: goalCents,
            paymentDay: paymentDay,
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  CreditCard? at(MonthKey month) {
    if (versions.isEmpty) return _inRange(month, validFrom, validTo) ? this : null;
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return CreditCard(
          id: id,
          nickname: v.nickname,
          lastDigits: v.lastDigits,
          goalCents: v.goalCents,
          paymentDay: v.paymentDay,
          validFrom: v.validFrom,
          validTo: v.validTo,
          sortOrder: sortOrder,
          versions: versions,
        );
      }
    }
    return null;
  }

  bool isActiveIn(MonthKey month) => at(month) != null;

  bool isActiveOrFuture(MonthKey today) {
    if (versions.isEmpty) {
      return _isActiveOrFutureRange(today, validFrom, validTo);
    }
    return versions.any(
      (v) => _isActiveOrFutureRange(today, v.validFrom, v.validTo),
    );
  }

  CreditCard currentOrNext(MonthKey today) {
    final now = at(today);
    if (now != null) return now;
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    if (future.isEmpty) return this;
    final v = future.first;
    return CreditCard(
      id: id,
      nickname: v.nickname,
      lastDigits: v.lastDigits,
      goalCents: v.goalCents,
      paymentDay: v.paymentDay,
      validFrom: v.validFrom,
      validTo: v.validTo,
      sortOrder: sortOrder,
      versions: versions,
    );
  }

  CardVersion? nextChangeAfter(MonthKey today) {
    final future =
        versions
            .where((v) => v.validFrom != null && v.validFrom!.isAfter(today))
            .toList()
          ..sort((a, b) => a.validFrom!.compareTo(b.validFrom!));
    return future.firstOrNull;
  }
}

/// Uma linha do mês: receita, despesa ou fatura de cartão.
class MonthEntry {
  const MonthEntry({
    this.id,
    required this.monthKey,
    this.referenceMonthKey,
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

  /// Mês de origem quando o pagamento passou para outro mês.
  /// `null` (ou igual a `monthKey`) quando está no próprio mês.
  final MonthKey? referenceMonthKey;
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

  /// Mês de referência efetivo (o próprio `monthKey` se não foi movido).
  MonthKey get effectiveReferenceMonth => referenceMonthKey ?? monthKey;

  /// Verdadeiro quando o lançamento foi movido de outro mês.
  bool get isMoved =>
      referenceMonthKey != null && referenceMonthKey != monthKey;

  /// O valor do lançamento: o real, se houver; senão, o previsto.
  int get valueCents => actualCents ?? plannedCents;

  /// O valor esperado até o fim do mês. O real de uma fatura em aberto é
  /// parcial, então ela conta pelo menos o previsto (a meta) até ser paga.
  int get forecastCents =>
      kind == EntryKind.card && !isDone && valueCents < plannedCents
      ? plannedCents
      : valueCents;

  /// Recebido ou pago. Só o executado muda o valor investido.
  bool get isDone => status == EntryStatus.done;

  bool get isSkipped => status == EntryStatus.skipped;

  /// Despesa paga no cartão: é detalhe da fatura e não soma no caixa.
  bool get isCardDetail => kind == EntryKind.expense && paidWithCardId != null;

  bool get isFromBase =>
      source == EntrySource.recurring ||
      source == EntrySource.annual ||
      source == EntrySource.card;

  /// Ainda igual ao que foi gerado (o mês base pode atualizá-lo).
  bool get isUntouched =>
      !isMoved &&
      status == EntryStatus.pending &&
      actualCents == null &&
      plannedCents == baseCents;

  MonthEntry copyWith({
    int? id,
    MonthKey? monthKey,
    MonthKey? Function()? referenceMonthKey,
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
      referenceMonthKey: referenceMonthKey != null
          ? referenceMonthKey()
          : this.referenceMonthKey,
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

/// Rendimento (positivo) ou prejuízo (negativo) do investimento.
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

/// O relatório que já vem no app. Pode ser renomeado e excluído, então não
/// conte com a existência deste id.
const defaultReportId = 1;
const defaultReportName = 'Relatório padrão';

/// Uma estrutura completa e isolada do app (mês base, meses, investimento...).
class Report {
  const Report({required this.id, required this.name, this.isActive = false});

  final int id;
  final String name;

  /// O relatório que as abas mostram e editam.
  final bool isActive;
}

/// Taxa inicial da projeção: a Selic de 2026-12-03.
const defaultAnnualRateBps = 1375;

/// Configurações de um relatório.
class AppSettings {
  const AppSettings({
    required this.firstMonth,
    this.initialInvestmentCents = 0,
    this.monthlyInvestmentGoalCents = 0,
    this.annualRateBps = defaultAnnualRateBps,
    this.selicUpdatedAt,
    this.onboardingCompleted = false,
    this.lastBackupAt,
    this.installedAt,
  });

  /// Mês do valor investido inicial, que é o saldo no começo dele. Meses
  /// anteriores não contam no investimento.
  final MonthKey firstMonth;
  final int initialInvestmentCents;

  /// Quanto a pessoa quer investir por mês (usado na projeção).
  final int monthlyInvestmentGoalCents;

  /// Taxa anual da projeção, em centésimos de ponto percentual
  /// (13,75% = 1375).
  final int annualRateBps;

  /// Quando a taxa veio da Selic. `null` se for a inicial do app ou digitada.
  final DateTime? selicUpdatedAt;

  /// Indica se o assistente inicial já foi concluído (ou pulado).
  final bool onboardingCompleted;

  /// Data do último backup exportado pelo usuário.
  final DateTime? lastBackupAt;

  /// Data da primeira abertura, usada para o lembrete de backup após 30 dias.
  final DateTime? installedAt;
}

bool _inRange(MonthKey month, MonthKey? from, MonthKey? to) {
  if (from != null && month.isBefore(from)) return false;
  if (to != null && month.isAfter(to)) return false;
  return true;
}

bool _isActiveOrFutureRange(MonthKey today, MonthKey? from, MonthKey? to) {
  if (from != null && to != null && to.isBefore(from)) return false;
  return to == null || !to.isBefore(today);
}
