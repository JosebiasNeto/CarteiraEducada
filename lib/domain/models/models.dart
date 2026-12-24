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
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.category,
    this.validFrom,
    this.validTo,
  });

  final int? id;
  final int itemId;
  final String name;
  final int amountCents;
  final int? paidWithCardId;
  final bool isInvestmentMove;
  final String? category;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);

  RecurringVersion copyWith({
    int? id,
    int? itemId,
    String? name,
    int? amountCents,
    int? Function()? paidWithCardId,
    bool? isInvestmentMove,
    String? Function()? category,
    MonthKey? Function()? validFrom,
    MonthKey? Function()? validTo,
  }) {
    return RecurringVersion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      amountCents: amountCents ?? this.amountCents,
      paidWithCardId: paidWithCardId != null
          ? paidWithCardId()
          : this.paidWithCardId,
      isInvestmentMove: isInvestmentMove ?? this.isInvestmentMove,
      category: category != null ? category() : this.category,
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
    this.paidWithCardId,
    this.isInvestmentMove = false,
    this.category,
    this.validFrom,
    this.validTo,
    this.sortOrder = 0,
    this.versions = const [],
    this.dueDay,
  });

  final int id;
  final FlowKind kind;
  final String name;
  final int amountCents;
  final int? paidWithCardId;

  /// Despesa: depósito no investimento. Receita: saque do investimento.
  final bool isInvestmentMove;

  /// Categoria opcional informada pela IA (ex.: "Moradia", "Alimentação").
  final String? category;

  /// `null` = desde sempre.
  final MonthKey? validFrom;

  /// `null` = sem fim. Preenchido quando o item é encerrado.
  final MonthKey? validTo;
  final int sortOrder;

  /// Histórico de versões por vigência (D6). Vazio usa os próprios campos.
  final List<RecurringVersion> versions;

  /// Dia do vencimento (1 a 31), se a pessoa informou.
  final int? dueDay;

  List<RecurringVersion> get effectiveVersions => versions.isNotEmpty
      ? versions
      : [
          RecurringVersion(
            itemId: id,
            name: name,
            amountCents: amountCents,
            paidWithCardId: paidWithCardId,
            isInvestmentMove: isInvestmentMove,
            category: category,
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  /// Resolve a versão vigente em `month`, ou `null` se não vigorar.
  RecurringItem? at(MonthKey month) {
    if (versions.isEmpty) {
      return _inRange(month, validFrom, validTo) ? this : null;
    }
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return RecurringItem(
          id: id,
          kind: kind,
          name: v.name,
          amountCents: v.amountCents,
          paidWithCardId: v.paidWithCardId,
          isInvestmentMove: v.isInvestmentMove,
          category: v.category ?? category,
          validFrom: v.validFrom,
          validTo: v.validTo,
          sortOrder: sortOrder,
          versions: versions,
          dueDay: dueDay,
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
      paidWithCardId: v.paidWithCardId,
      isInvestmentMove: v.isInvestmentMove,
      category: v.category ?? category,
      validFrom: v.validFrom,
      validTo: v.validTo,
      sortOrder: sortOrder,
      versions: versions,
      dueDay: dueDay,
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
            paidWithCardId: paidWithCardId,
            isInvestmentMove: isInvestmentMove,
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  AnnualItem? at(MonthKey month) {
    if (versions.isEmpty) {
      return _inRange(month, validFrom, validTo) ? this : null;
    }
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return AnnualItem(
          id: id,
          kind: v.kind,
          name: v.name,
          monthOfYear: v.monthOfYear,
          amountCents: v.amountCents,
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
    this.validFrom,
    this.validTo,
  });

  final int? id;
  final int cardId;
  final String nickname;
  final String? lastDigits;
  final int goalCents;
  final MonthKey? validFrom;
  final MonthKey? validTo;

  bool isActiveIn(MonthKey month) => _inRange(month, validFrom, validTo);

  CardVersion copyWith({
    int? id,
    int? cardId,
    String? nickname,
    String? Function()? lastDigits,
    int? goalCents,
    MonthKey? Function()? validFrom,
    MonthKey? Function()? validTo,
  }) {
    return CardVersion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      nickname: nickname ?? this.nickname,
      lastDigits: lastDigits != null ? lastDigits() : this.lastDigits,
      goalCents: goalCents ?? this.goalCents,
      validFrom: validFrom != null ? validFrom() : this.validFrom,
      validTo: validTo != null ? validTo() : this.validTo,
    );
  }
}

/// Cartão de crédito com meta mensal.
class CreditCard {
  const CreditCard({
    required this.id,
    required this.nickname,
    required this.goalCents,
    this.lastDigits,
    this.validFrom,
    this.validTo,
    this.sortOrder = 0,
    this.versions = const [],
    this.bank,
  });

  final int id;
  final String nickname;

  /// Só os 4 últimos dígitos, nunca o número completo.
  final String? lastDigits;
  final int goalCents;
  final MonthKey? validFrom;
  final MonthKey? validTo;
  final int sortOrder;
  final List<CardVersion> versions;

  /// Banco emissor. Cartões do mesmo banco são uma fatura só.
  final String? bank;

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
            validFrom: validFrom,
            validTo: validTo,
          ),
        ];

  CreditCard? at(MonthKey month) {
    if (versions.isEmpty) {
      return _inRange(month, validFrom, validTo) ? this : null;
    }
    for (final v in versions) {
      if (v.isActiveIn(month)) {
        return CreditCard(
          id: id,
          nickname: v.nickname,
          lastDigits: v.lastDigits,
          goalCents: v.goalCents,
          validFrom: v.validFrom,
          validTo: v.validTo,
          sortOrder: sortOrder,
          versions: versions,
          bank: bank,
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
      validFrom: v.validFrom,
      validTo: v.validTo,
      sortOrder: sortOrder,
      versions: versions,
      bank: bank,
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

/// A que uma receita se refere: o mês, a origem ou os dois.
class IncomeReference {
  const IncomeReference({this.month, this.description});

  final MonthKey? month;
  final String? description;

  /// `novembro de 2026 · Adiantamento`
  String get label => [
    ?month?.label,
    if (description?.trim().isNotEmpty ?? false) description!.trim(),
  ].join(' · ');
}

/// Um depósito (ou pagamento) já feito de um item fixo.
class EntryPart {
  const EntryPart({required this.cents, this.paidOn});

  final int cents;
  final DateTime? paidOn;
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
    this.note,
    this.category,
    this.categoryTotals = const {},
    this.paidOn,
    this.paidInMonthKey,
    this.incomeReference,
    this.parts = const [],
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
  final String? note;

  /// Categoria opcional para despesas/receitas do caixa.
  final String? category;

  /// Totais por categoria (centavos) dentro de uma fatura consolidada de cartão.
  final Map<String, int> categoryTotals;

  /// Dia do pagamento, se a IA informou. Só aparece no detalhamento: não entra
  /// em cálculo nem em alerta.
  final DateTime? paidOn;

  /// Conta deste mês que foi paga antes, em outro. Aqui ela vale zero.
  final MonthKey? paidInMonthKey;

  /// Só em receita: a que o dinheiro se refere. Não entra em cálculo.
  final IncomeReference? incomeReference;

  /// Depósitos de um item fixo recebido em partes. Enquanto não completam o
  /// previsto, o lançamento segue pendente e sem valor real.
  final List<EntryPart> parts;

  int get partsCents => parts.fold(0, (sum, p) => sum + p.cents);

  /// Já entrou uma parte, e o resto continua esperado.
  bool get isPartial =>
      status == EntryStatus.pending &&
      kind != EntryKind.card &&
      parts.isNotEmpty;

  /// O que de fato entrou (ou saiu) até agora.
  int get realizedCents => isDone
      ? realCents
      : isPartial
      ? partsCents
      : 0;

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
      : isPartial && partsCents > plannedCents
      ? partsCents
      : valueCents;

  /// O que de fato aconteceu. Na fatura, só o valor informado: a meta nunca
  /// vira gasto.
  int get realCents => kind == EntryKind.card ? actualCents ?? 0 : valueCents;

  /// Já paga (ou recebida) adiantada, em outro mês.
  bool get isPaidEarly => isSkipped && paidInMonthKey != null;

  /// Recebido ou pago.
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
      parts.isEmpty &&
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
    String? Function()? note,
    String? Function()? category,
    Map<String, int>? categoryTotals,
    DateTime? Function()? paidOn,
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
      note: note != null ? note() : this.note,
      category: category != null ? category() : this.category,
      categoryTotals: categoryTotals ?? this.categoryTotals,
      paidOn: paidOn != null ? paidOn() : this.paidOn,
      paidInMonthKey: paidInMonthKey,
      incomeReference: incomeReference,
      parts: parts,
    );
  }

  /// Chave de origem, usada para não gerar o mesmo item duas vezes.
  String? get originKey => isFromBase ? '${source.name}:$sourceId' : null;
}

/// Quanto há investido num banco.
class BankBalance {
  const BankBalance({required this.name, required this.amountCents});

  final String name;
  final int amountCents;
}

/// O último valor investido que a pessoa informou num mês, total e por banco.
class InvestmentSnapshot {
  const InvestmentSnapshot({
    required this.monthKey,
    required this.totalCents,
    this.banks = const [],
  });

  final MonthKey monthKey;
  final int totalCents;
  final List<BankBalance> banks;

  /// Parte do total que ainda não tem banco informado.
  int get unallocatedCents {
    final rest = banks.fold(totalCents, (left, b) => left - b.amountCents);
    return rest > 0 ? rest : 0;
  }
}

/// O relatório que já vem no app. Pode ser renomeado e excluído, então não
/// conte com a existência deste id.
const defaultReportId = 1;
const defaultReportName = 'Relatório padrão';

/// Uma estrutura completa e isolada do app (mês base, meses, investimento...).
class Report {
  const Report({
    required this.id,
    required this.name,
    this.isActive = false,
    this.remoteId,
  });

  final int id;
  final String name;

  /// O relatório que as abas mostram e editam.
  final bool isActive;

  /// ID do documento no Cloud Firestore (ex.: `"default"`).
  final String? remoteId;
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

  /// Primeiro mês da conta.
  final MonthKey firstMonth;

  /// Só em contas antigas: vale como o valor investido informado em
  /// [firstMonth] (veja `effectiveInvestmentSnapshots`).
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
