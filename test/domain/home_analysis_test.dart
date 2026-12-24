import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/domain/models/ai_models.dart';
import 'package:carteira_educada/domain/models/home_analyzers.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/analyzer_prompts.dart';
import 'package:carteira_educada/domain/rules/card_banks.dart';
import 'package:carteira_educada/domain/rules/home_analysis.dart';
import 'package:carteira_educada/domain/rules/month_summary.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);
const nov = MonthKey(2026, 11);

MonthEntry card(int id, int goal, int? spent, {bool done = false}) =>
    MonthEntry(
      monthKey: dec,
      kind: EntryKind.card,
      source: EntrySource.card,
      sourceId: id,
      name: 'Cartão $id',
      baseCents: goal,
      plannedCents: goal,
      goalCents: goal,
      actualCents: spent,
      status: done ? EntryStatus.done : EntryStatus.pending,
    );

MonthEntry cash(
  String name,
  int cents, {
  MonthKey month = dec,
  MonthKey? reference,
  EntryKind kind = EntryKind.expense,
  EntrySource source = EntrySource.oneOff,
  int? sourceId,
  EntryStatus status = EntryStatus.done,
  MonthKey? paidIn,
  IncomeReference? incomeReference,
}) => MonthEntry(
  monthKey: month,
  referenceMonthKey: reference,
  kind: kind,
  source: source,
  sourceId: sourceId,
  name: name,
  baseCents: cents,
  plannedCents: cents,
  actualCents: status == EntryStatus.done ? cents : null,
  status: status,
  paidInMonthKey: paidIn,
  incomeReference: incomeReference,
);

RecurringItem fixed(int id, {int? dueDay}) => RecurringItem(
  id: id,
  kind: FlowKind.expense,
  name: 'Conta $id',
  amountCents: 100,
  dueDay: dueDay,
);

void main() {
  group('quanto ainda posso gastar', () {
    test('metas menos cartões e avulsas; receita a mais não entra', () {
      final s = Spendable.of([
        card(1, 1000, 300),
        card(2, 500, null),
        cash('Feira', 200),
        cash('Venda', 9000, kind: EntryKind.income),
        cash('Aluguel', 5000, source: EntrySource.recurring, sourceId: 1),
      ]);
      expect(s.leftCents, 1000);
      expect(s.perDayCents(DateTime(2026, 12, 22)), 100);
      expect(s.perDayCents(DateTime(2026, 12, 31)), 1000);
    });

    test('negativo não tem valor por dia', () {
      final s = Spendable.of([card(1, 1000, 1200)]);
      expect(s.leftCents, -200);
      expect(s.perDayCents(DateTime(2026, 12, 10)), isNull);
    });
  });

  test('cartão que passou é coberto pela maior folga primeiro', () {
    final covers = goalCovers(
      MonthSummary.of([card(1, 100, 400), card(2, 100, 0), card(3, 500, 250)])
          .cards,
    );
    expect(
      [for (final c in covers) (c.from.entry.sourceId, c.cents)],
      [(3, 250), (2, 50)],
    );
  });

  test('cartões do mesmo banco são uma fatura; sem banco ficam no fim', () {
    final cards = MonthSummary.of([
      card(1, 1000, 100),
      card(2, 1000, 200),
      card(3, 1000, null, done: true),
    ]).cards;
    final banks = {2: 'Azul', 3: ' azul '};
    final grouped = groupByBank(cards, (id) => banks[id]);
    expect([for (final b in grouped) b.label], ['Azul', 'Outros cartões']);
    // Paga sem valor informado vale zero, nunca a meta.
    expect(grouped.first.spentCents, 200);
    expect(groupByBank(cards, (_) => null).single.label, 'Cartões');
  });

  test('esperado do Mês atual não inclui meta de cartão', () {
    final s = MonthSummary.of([
      card(1, 100000, 2500),
      cash('Luz', 900, source: EntrySource.recurring, sourceId: 1),
    ]);
    expect(s.monthExpectedExpensesCents, 3400);
  });

  test('conta adiantada pesa no mês em que foi paga e some do esperado', () {
    final s = MonthSummary.of([
      cash(
        'Aluguel',
        700,
        source: EntrySource.recurring,
        sourceId: 1,
        reference: const MonthKey(2027, 1),
      ),
    ]);
    expect(s.paidExpensesCents, 700);
    expect(s.expectedCashExpensesCents, 0);
    expect(s.fixedExpensesCents, 0);
    expect(s.earlyExpensesCents, 700);
    expect(s.investmentForecastCents, -700);

    // Anual adiantada também só é descontada uma vez.
    final annual = MonthSummary.of([
      cash(
        'IPTU',
        700,
        source: EntrySource.annual,
        sourceId: 1,
        reference: const MonthKey(2027, 1),
      ),
    ]);
    expect(annual.investmentForecastCents, -700);
  });

  group('contas', () {
    final now = DateTime(2026, 12, 10, 18);
    List<Bill> bills(List<MonthEntry> entries, List<RecurringItem> items) =>
        billsOf(entries, recurring: items, now: now);
    MonthEntry pending(int id) => cash(
      'Conta $id',
      100,
      source: EntrySource.recurring,
      sourceId: id,
      status: EntryStatus.pending,
    );

    test('vencida, a vencer, sem vencimento e paga adiantado', () {
      final list = bills(
        [
          pending(1),
          pending(2),
          pending(3),
          pending(4),
          cash(
            'Conta 5',
            100,
            source: EntrySource.recurring,
            sourceId: 5,
            status: EntryStatus.skipped,
            paidIn: nov,
          ),
        ],
        [
          fixed(1),
          fixed(2, dueDay: 31),
          fixed(3, dueDay: 9),
          fixed(4, dueDay: 10),
        ],
      );
      expect(
        [for (final b in list) (b.entry.sourceId, b.state, b.daysToDue)],
        [
          (3, BillState.overdue, -1),
          (4, BillState.upcoming, 0),
          (2, BillState.upcoming, 21),
          (1, BillState.noDueDate, null),
          (5, BillState.paidEarly, null),
        ],
      );
    });

    test('dia 31 vale o último dia em mês curto', () {
      const feb = MonthKey(2027, 2);
      final list = billsOf(
        [
          cash(
            'Conta 1',
            100,
            month: feb,
            source: EntrySource.recurring,
            sourceId: 1,
            status: EntryStatus.pending,
          ),
        ],
        recurring: [fixed(1, dueDay: 31)],
        now: now,
      );
      expect(list.single.dueOn!.day, 28);
    });

    test(
      'pergunta: cartão, depois receita, depois conta; dispensar avança',
      () {
        final entries = [
          card(1, 100, 150),
          card(2, 100, 0),
          cash('Venda', 50000, kind: EntryKind.income),
          cash('Troco', 9999, kind: EntryKind.income),
          cash(
            'Freela',
            50000,
            kind: EntryKind.income,
            incomeReference: const IncomeReference(month: nov),
          ),
          pending(3),
        ];
        final list = bills(entries, [fixed(3, dueDay: 1)]);
        final dismissed = <String>[];
        final titles = <String>[];
        while (true) {
          final q = momentQuestion(entries, bills: list, dismissed: dismissed);
          if (q == null) break;
          titles.add(q.title);
          dismissed.add(q.id);
          expect(q.id, isNot(contains('Venda')));
          expect(q.request, isNot(contains(r'R$')));
        }
        expect(titles, [
          'Cartão 1 passou da meta',
          r'Entrou R$ 500,00 fora do Mês base',
          'Conta 3 já foi paga?',
        ]);
      },
    );
  });

  test(
    'receita em partes: só o que entrou é realizado, o resto é esperado',
    () {
      MonthEntry salary(List<int> parts) => MonthEntry(
        monthKey: dec,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        sourceId: 1,
        name: 'Salário',
        baseCents: 1000,
        plannedCents: 1000,
        parts: [for (final cents in parts) EntryPart(cents: cents)],
      );
      final partial = salary([300, 200]);
      final s = MonthSummary.of([partial]);
      expect(s.receivedIncomesCents, 500);
      expect(s.expectedIncomesCents, 1000);
      expect(s.forecastIncomesCents, 1000);
      expect(s.unplannedIncomesCents, 0);
      expect((partial.isDone, partial.isPartial), (false, true));
      expect(partial.isUntouched, isFalse);
      expect(salary([]).realizedCents, 0);
      expect(salary([900, 300]).forecastCents, 1200);
      final done = partial.copyWith(
        status: EntryStatus.done,
        actualCents: () => 1000,
      );
      expect(MonthSummary.of([done]).receivedIncomesCents, 1000);
    },
  );

  test('avulsas com o mesmo nome em dois meses se repetem', () {
    final list = recurringSpends({
      nov: [cash('Farmácia', 100, month: nov), cash('Uma vez', 5, month: nov)],
      dec: [cash('farmacia ', 200), cash('Farmácia', 100)],
    });
    expect(list.single.averageCents, 200);
    expect(list.single.byMonth.first, (dec, 300));
  });

  test('ritmo do mês projeta cartões e avulsas, não as contas fixas', () {
    final entries = [
      cash(
        'Salário',
        10000,
        kind: EntryKind.income,
        source: EntrySource.recurring,
        sourceId: 9,
      ),
      cash('Aluguel', 3000, source: EntrySource.recurring, sourceId: 1),
      card(1, 9000, 1000),
    ];
    expect(MonthPace.of(entries, DateTime(2026, 12, 4)), isNull);
    final pace = MonthPace.of(entries, DateTime(2026, 12, 10))!;
    expect(pace.projectedCents, 3100);
    expect(pace.closingCents, 3900);
  });

  group('preferências do Início', () {
    test('analisador novo entra ligado, perto do vizinho padrão', () {
      final prefs = HomeAnalyzersPrefs.fromMap(const {
        'order': ['bills', 'cards', 'inventado'],
        'hidden': ['cards'],
      });
      expect(prefs.order, hasLength(HomeAnalyzer.values.length));
      expect(prefs.order.toSet(), HomeAnalyzer.values.toSet());
      expect(
        prefs.order.indexOf(HomeAnalyzer.oneOffs),
        prefs.order.indexOf(HomeAnalyzer.bills) + 1,
      );
      expect(prefs.visible, isNot(contains(HomeAnalyzer.cards)));
    });

    test('vai e volta do Firestore sem perder o layout antigo', () {
      final prefs = const UiPreferences(layoutPreset: AppLayoutPreset.visual)
          .copyWith(
            homeAnalyzers: const HomeAnalyzersPrefs()
                .moved(HomeAnalyzer.aiInsights, 0)
                .withHidden(HomeAnalyzer.bills, hide: true)
                .withDismissed('card-1'),
          );
      final back = UiPreferences.fromMap(prefs.toFirestoreMap(0));
      expect(back.layoutPreset, AppLayoutPreset.visual);
      expect(back.homeAnalyzers.order.first, HomeAnalyzer.aiInsights);
      expect(back.homeAnalyzers.hidden, {HomeAnalyzer.bills});
      expect(back.homeAnalyzers.dismissed, ['card-1']);
      expect(back.homeAnalyzers.restored().visible, HomeAnalyzer.values);
    });

    test('perguntas dispensadas têm limite', () {
      var prefs = const HomeAnalyzersPrefs();
      for (var i = 0; i < 30; i++) {
        prefs = prefs.withDismissed('$i');
      }
      expect(prefs.dismissed, hasLength(HomeAnalyzersPrefs.maxDismissed));
      expect(prefs.dismissed.last, '29');
    });
  });

  test('o pedido para a IA leva o mês e nenhum valor', () {
    for (final a in HomeAnalyzer.values) {
      final prompt = buildAnalyzerPrompt(a, dec);
      expect(prompt, contains('2026-12'));
      expect(prompt, isNot(contains(r'R$')));
    }
  });
}
