/// Contas dos analisadores do Início. Dart puro.
library;

import 'dart:math';

import '../../core/month/month_key.dart';
import '../../core/money/money.dart';
import '../models/models.dart';
import 'month_summary.dart';
import 'one_off_expenses.dart';

/// Quanto ainda dá para gastar: a soma das metas dos cartões menos o que já
/// foi gasto neles e as despesas avulsas. Dinheiro a mais não entra.
class Spendable {
  const Spendable({
    required this.goalsCents,
    required this.cardsCents,
    required this.oneOffsCents,
  });

  factory Spendable.of(List<MonthEntry> entries) {
    final cards = MonthSummary.of(entries).cardsProgress;
    return Spendable(
      goalsCents: cards.goalCents,
      cardsCents: cards.spentCents,
      oneOffsCents: totalOf(entries.where(isOneOffExpense)),
    );
  }

  final int goalsCents;
  final int cardsCents;
  final int oneOffsCents;

  int get leftCents => goalsCents - cardsCents - oneOffsCents;

  /// Por dia, contando hoje. `null` quando não sobra nada.
  int? perDayCents(DateTime now) =>
      leftCents > 0 ? leftCents ~/ daysLeftIn(now) : null;
}

/// Dias que faltam no mês, contando hoje.
int daysLeftIn(DateTime now) =>
    MonthKey.fromDate(now).daysInMonth - now.day + 1;

/// De qual cartão com folga tirar quando outro passa da meta.
class GoalCover {
  const GoalCover({
    required this.over,
    required this.from,
    required this.cents,
  });

  final CardStatus over;
  final CardStatus from;
  final int cents;
}

/// Cobre cada cartão que passou da meta com a folga dos outros, começando
/// pela maior.
List<GoalCover> goalCovers(List<CardStatus> cards) {
  int left(CardStatus c) => c.progress.remainingCents;
  final slack = [
    for (final c in cards)
      if (left(c) > 0) (card: c, cents: left(c)),
  ]..sort((a, b) => b.cents.compareTo(a.cents));
  final covers = <GoalCover>[];
  for (final over in cards.where((c) => left(c) < 0)) {
    var missing = -left(over);
    for (var i = 0; i < slack.length && missing > 0; i++) {
      final available = slack[i].cents;
      if (available == 0) continue;
      final cents = available < missing ? available : missing;
      covers.add(GoalCover(over: over, from: slack[i].card, cents: cents));
      slack[i] = (card: slack[i].card, cents: available - cents);
      missing -= cents;
    }
  }
  return covers;
}

/// Situação de uma conta do mês, na ordem em que aparecem na lista.
enum BillState { overdue, upcoming, noDueDate, paid, paidEarly }

class Bill {
  const Bill({
    required this.entry,
    required this.state,
    this.dueOn,
    this.daysToDue,
  });

  final MonthEntry entry;
  final BillState state;

  /// Só quando a pessoa informou o dia do vencimento.
  final DateTime? dueOn;

  /// Negativo quando já venceu.
  final int? daysToDue;
}

/// As contas fixas e anuais de um mês e as que foram pagas adiantado nele.
/// Sem dia de vencimento informado, nada é dado como vencido.
List<Bill> billsOf(
  List<MonthEntry> entries, {
  required List<RecurringItem> recurring,
  required DateTime now,
}) {
  final today = DateTime.utc(now.year, now.month, now.day);
  final dueDays = {for (final r in recurring) r.id: r.dueDay};
  Bill? billOf(MonthEntry e) {
    if (e.kind != EntryKind.expense || !e.isFromBase || e.isCardDetail) {
      return null;
    }
    if (e.isPaidEarly || (e.isMoved && e.isDone)) {
      return Bill(entry: e, state: BillState.paidEarly);
    }
    if (e.isSkipped) return null;
    final day = e.source == EntrySource.recurring ? dueDays[e.sourceId] : null;
    final dueOn = day == null
        ? null
        : DateTime.utc(
            e.monthKey.year,
            e.monthKey.month,
            e.monthKey.clampDay(day),
          );
    return Bill(
      entry: e,
      dueOn: dueOn,
      daysToDue: dueOn?.difference(today).inDays,
      state: e.isDone
          ? BillState.paid
          : dueOn == null
          ? BillState.noDueDate
          : dueOn.isBefore(today)
          ? BillState.overdue
          : BillState.upcoming,
    );
  }

  return [for (final e in entries) ?billOf(e)]..sort((a, b) {
    final byState = a.state.index.compareTo(b.state.index);
    if (byState != 0) return byState;
    final (dueA, dueB) = (a.dueOn, b.dueOn);
    if (dueA != null && dueB != null && dueA != dueB) {
      return dueA.compareTo(dueB);
    }
    return a.entry.name.compareTo(b.entry.name);
  });
}

/// Receitas que não estavam no Mês base, sem saque do investimento.
List<MonthEntry> extraIncomes(List<MonthEntry> entries) => [
  for (final e in entries)
    if (e.kind == EntryKind.income &&
        !e.isSkipped &&
        !e.isInvestmentMove &&
        isOutsideBase(e))
      e,
];

/// A partir de quanto uma receita não prevista merece pergunta: o mesmo limite
/// do servidor MCP (D48), o maior entre R$ 100 e 5% das receitas previstas.
int _relevantIncomeCents(List<MonthEntry> entries) =>
    max(10000, MonthSummary.of(entries).expectedIncomesCents ~/ 20);

/// A dúvida mais importante do momento.
class MomentQuestion {
  const MomentQuestion({
    required this.id,
    required this.title,
    required this.body,
    required this.request,
  });

  /// Estável entre aberturas do app e sem o nome do item: é o que fica gravado
  /// quando a pessoa dispensa a pergunta.
  final String id;
  final String title;
  final String body;

  /// O pedido para a IA, sem nomes nem valores: ela consulta os dados.
  final String request;
}

/// Uma pergunta só, por regra fixa: cartão acima da meta com folga em outro,
/// receita fora do Mês base ainda sem explicação e conta vencida sem pagar.
MomentQuestion? momentQuestion(
  List<MonthEntry> entries, {
  required List<Bill> bills,
  Iterable<String> dismissed = const [],
}) {
  String id(String kind, MonthEntry e) =>
      '$kind-${e.monthKey.value}-${_stableHash('${e.name}|${e.plannedCents}')}';
  final seen = <int>{};
  final relevant = _relevantIncomeCents(entries);
  final questions = [
    for (final c in goalCovers(MonthSummary.of(entries).cards))
      if (seen.add(identityHashCode(c.over)))
        MomentQuestion(
          id: id('card', c.over.entry),
          title: '${c.over.entry.name} passou da meta',
          body:
              'Passou ${formatCents(-c.over.progress.remainingCents)}. '
              'Quer tirar ${formatCents(c.cents)} da folga de '
              '${c.from.entry.name}?',
          request:
              'Um dos meus cartões passou da meta e outro tem folga. Me mostre '
              'os dois e me ajude a decidir se ajusto as metas.',
        ),
    for (final e in extraIncomes(entries))
      if (e.isDone &&
          !e.isMoved &&
          e.incomeReference == null &&
          e.realCents >= relevant)
        MomentQuestion(
          id: id('income', e),
          title: 'Entrou ${formatCents(e.realCents)} fora do Mês base',
          body: '${e.name}: vai para investimento ou será gasto?',
          request:
              'Entrou uma receita que não estava no meu Mês base. Me pergunte a '
              'que ela se refere e se vai para investimento ou será gasta.',
        ),
    for (final b in bills)
      if (b.state == BillState.overdue)
        MomentQuestion(
          id: id('bill', b.entry),
          title: '${b.entry.name} já foi paga?',
          body:
              '${b.daysToDue == -1 ? 'Venceu ontem' : 'Venceu há ${-b.daysToDue!} dias'} '
              'e ainda está como a pagar.',
          request:
              'Tenho uma conta vencida que ainda está como a pagar. Me pergunte '
              'se já paguei, quando e quanto, e marque o lançamento.',
        ),
  ];
  return questions.where((q) => !dismissed.contains(q.id)).firstOrNull;
}

/// FNV-1a de 32 bits: igual em toda abertura do app, ao contrário do hashCode.
String _stableHash(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16);
}

/// O que entrou e saiu de fato num mês.
class MonthTotals {
  const MonthTotals({
    required this.month,
    required this.receivedCents,
    required this.spentCents,
  });

  final MonthKey month;
  final int receivedCents;

  /// Despesas pagas e o valor real das faturas.
  final int spentCents;

  int get balanceCents => receivedCents - spentCents;
}

/// Do mês mais antigo ao mais novo.
List<MonthTotals> compareMonths(Map<MonthKey, List<MonthEntry>> byMonth) => [
  for (final month in byMonth.keys.toList()..sort())
    if (MonthSummary.of(byMonth[month]!) case final s)
      MonthTotals(
        month: month,
        receivedCents: s.receivedIncomesCents,
        spentCents: s.spentCents,
      ),
];

/// Despesa avulsa com o mesmo nome em dois meses ou mais.
class RecurringSpend {
  const RecurringSpend({required this.name, required this.byMonth});

  final String name;

  /// Total de cada mês, do mais novo ao mais antigo.
  final List<(MonthKey, int)> byMonth;

  int get totalCents => byMonth.fold(0, (sum, m) => sum + m.$2);
  int get averageCents => totalCents ~/ byMonth.length;
}

/// Da maior média para a menor.
List<RecurringSpend> recurringSpends(Map<MonthKey, List<MonthEntry>> byMonth) {
  final names = <String, String>{};
  final totals = <String, Map<MonthKey, int>>{};
  for (final month in byMonth.keys.toList()..sort((a, b) => b.compareTo(a))) {
    for (final e in byMonth[month]!.where(isOneOffExpense)) {
      final key = _normalized(e.name);
      names.putIfAbsent(key, () => e.name);
      (totals[key] ??= {}).update(
        month,
        (cents) => cents + e.realCents,
        ifAbsent: () => e.realCents,
      );
    }
  }
  return [
    for (final MapEntry(:key, :value) in totals.entries)
      if (value.length >= 2)
        RecurringSpend(
          name: names[key]!,
          byMonth: [for (final m in value.entries) (m.key, m.value)],
        ),
  ]..sort((a, b) => b.averageCents.compareTo(a.averageCents));
}

String _normalized(String name) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final buffer = StringBuffer();
  for (final char in name.toLowerCase().split('')) {
    final i = from.indexOf(char);
    buffer.write(i < 0 ? char : to[i]);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Como o mês deve fechar se cartões e avulsas mantiverem o ritmo até hoje.
class MonthPace {
  const MonthPace({
    required this.incomesCents,
    required this.fixedCents,
    required this.spentCents,
    required this.projectedCents,
  });

  /// Antes disso, um gasto só já distorce a estimativa.
  static const minDays = 5;

  /// `null` nos primeiros dias do mês ou sem gasto em cartão nem avulsa.
  static MonthPace? of(List<MonthEntry> entries, DateTime now) {
    final s = MonthSummary.of(entries);
    final spent = s.cardsSpentCents + s.unplannedExpensesCents;
    if (now.day < minDays || spent <= 0) return null;
    return MonthPace(
      incomesCents: s.forecastIncomesCents,
      fixedCents:
          s.fixedExpensesCents + s.annualExpensesCents + s.earlyExpensesCents,
      spentCents: spent,
      projectedCents: spent * MonthKey.fromDate(now).daysInMonth ~/ now.day,
    );
  }

  final int incomesCents;

  /// Contas fixas, anuais e adiantadas do mês.
  final int fixedCents;

  /// Cartões e avulsas até hoje.
  final int spentCents;

  /// Cartões e avulsas no fim do mês, no mesmo ritmo.
  final int projectedCents;

  int get closingCents => incomesCents - fixedCents - projectedCents;
}
