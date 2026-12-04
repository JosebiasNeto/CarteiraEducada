import '../models/models.dart';

/// Cartão não é despesa fixa: tem meta e fatura próprias. Reconhece pelo nome
/// uma despesa fixa que, na verdade, é um cartão.
///
/// Vale "Cartão X", "Cartão de crédito X" e "Fatura do cartão X". Só "Fatura X"
/// vale se X for um cartão cadastrado, porque pode ser a conta de luz.
bool isCardExpenseName(String name, Iterable<String> cardNicknames) {
  final text = _plain(name);
  if (_cardName.hasMatch(text)) return true;
  final invoiceOf = _invoiceName.firstMatch(text)?[1];
  return invoiceOf != null && cardNicknames.map(_plain).contains(invoiceOf);
}

/// "Cartão de transporte", "Cartão refeição" e parecidos não são de crédito.
final _cardName = RegExp(
  r'^(?:(?:fatura|pagamento) )?(?:d[aeo]s? )?cart(?:ao|oes)\b'
  r'(?! (?:de (?!credito)|transporte|refeicao|alimentacao))',
);
final _invoiceName = RegExp(r'^fatura (?:d[aeo] )?(.+)$');

/// Minúsculas, sem acentos e sem pontuação.
String _plain(String text) {
  const accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', //
    'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c',
  };
  return text
      .toLowerCase()
      .split('')
      .map((c) => accents[c] ?? c)
      .join()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
}

/// Cartões, itens fixos e lançamentos de um arquivo, já separados.
typedef SeparatedCards = ({
  List<CreditCard> cards,
  List<RecurringItem> recurring,
  List<MonthEntry> entries,

  /// Nomes do que saiu das despesas fixas.
  List<String> moved,
});

/// Passa para os cartões as despesas fixas que são cartões, com o histórico e
/// os lançamentos delas. Só muda de lugar: nenhum valor se perde.
///
/// No banco, a migração v5 (`AppDatabase`) faz o mesmo.
SeparatedCards separateCards({
  required List<CreditCard> cards,
  required List<RecurringItem> recurring,
  required List<MonthEntry> entries,
}) {
  final nicknames = {for (final c in cards) c.nickname};
  // Uma despesa paga em outro cartão já é detalhe da fatura dele.
  final attached = {
    for (final e in entries)
      if (e.source == EntrySource.recurring &&
          (e.paidWithCardId != null || e.isInvestmentMove))
        e.sourceId,
  };
  final found = [
    for (final r in recurring)
      if (r.kind == FlowKind.expense &&
          !attached.contains(r.id) &&
          r.effectiveVersions.every(
            (v) => v.paidWithCardId == null && !v.isInvestmentMove,
          ) &&
          isCardExpenseName(r.name, nicknames))
        r,
  ];

  var lastId = 0;
  for (final id in [
    for (final c in cards) c.id,
    for (final r in recurring) r.paidWithCardId,
    for (final e in entries) ...[
      if (e.source == EntrySource.card) e.sourceId,
      e.paidWithCardId,
    ],
  ]) {
    if (id != null && id > lastId) lastId = id;
  }
  final cardIds = {for (final r in found) r.id: ++lastId};

  return (
    cards: [...cards, for (final r in found) _cardFrom(r, cardIds[r.id]!)],
    recurring: [
      for (final r in recurring)
        if (!cardIds.containsKey(r.id)) r,
    ],
    entries: [
      for (final e in entries)
        e.source == EntrySource.recurring && cardIds.containsKey(e.sourceId)
            ? _invoiceFrom(e, cardIds[e.sourceId]!)
            : e,
    ],
    moved: [for (final r in found) r.name],
  );
}

CreditCard _cardFrom(RecurringItem r, int id) => CreditCard(
  id: id,
  nickname: r.name,
  goalCents: r.amountCents,
  paymentDay: r.day ?? 1,
  validFrom: r.validFrom,
  validTo: r.validTo,
  sortOrder: r.sortOrder,
  versions: [
    for (final v in r.versions)
      CardVersion(
        cardId: id,
        nickname: v.name,
        goalCents: v.amountCents,
        paymentDay: v.day ?? 1,
        validFrom: v.validFrom,
        validTo: v.validTo,
      ),
  ],
);

MonthEntry _invoiceFrom(MonthEntry e, int cardId) => MonthEntry(
  id: e.id,
  monthKey: e.monthKey,
  referenceMonthKey: e.referenceMonthKey,
  kind: EntryKind.card,
  source: EntrySource.card,
  sourceId: cardId,
  name: e.name,
  baseCents: e.baseCents,
  plannedCents: e.plannedCents,
  actualCents: e.actualCents,
  goalCents: e.baseCents,
  status: e.status,
  day: e.day,
  note: e.note,
);
