import 'dart:async';

import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/repositories/demo_finance_data_source.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/features/expenses/store/payment_history_store.dart';
import 'package:flutter_test/flutter_test.dart';

const nov = MonthKey(2026, 11);
const dec = MonthKey(2026, 12);

class _Source extends DemoFinanceDataSource {
  _Source() : super(today: () => dec);

  final months = StreamController<List<MonthKey>>();

  Future<void> close() async {
    await months.close();
    for (final c in entries.values) {
      await c.close();
    }
  }

  final entries = <MonthKey, StreamController<List<MonthEntry>>>{
    nov: StreamController(),
    dec: StreamController(),
  };

  @override
  Stream<List<MonthKey>> watchMonths() => months.stream;

  @override
  Stream<List<MonthEntry>> watchEntries(MonthKey month) =>
      entries[month]!.stream;
}

void main() {
  test('carrega todos os meses, segue mudanças e cancela ao fechar', () async {
    final source = _Source();
    addTearDown(source.dispose);
    addTearDown(source.close);
    final store = PaymentHistoryStore(dataSource: source)..startListening();
    expect(store.isLoading.value, isTrue);

    source.months.add([nov, dec]);
    source.entries[dec]!.add(const []);
    await pumpEventQueue();
    expect(store.isLoading.value, isTrue); // falta novembro

    source.entries[nov]!.add(const []);
    await pumpEventQueue();
    expect(store.isLoading.value, isFalse);
    expect(store.entriesByMonth.value.keys, containsAll([nov, dec]));

    source.months.add([dec]);
    await pumpEventQueue();
    expect(store.entriesByMonth.value.keys, [dec]);
    expect(source.entries[nov]!.hasListener, isFalse);

    source.entries[dec]!.addError(StateError('sem acesso'));
    await pumpEventQueue();
    expect(store.hasError.value, isTrue);

    store.dispose();
    expect(source.months.hasListener, isFalse);
    expect(source.entries[dec]!.hasListener, isFalse);
  });

  test('com limite, lê só os últimos meses e nunca os futuros', () async {
    final source = _Source();
    addTearDown(source.dispose);
    addTearDown(source.close);
    final store = PaymentHistoryStore(dataSource: source, lastMonths: 1)
      ..startListening();
    source.months.add([nov, dec, dec.next]);
    await pumpEventQueue();
    expect(source.entries[dec]!.hasListener, isTrue);
    expect(source.entries[nov]!.hasListener, isFalse);
    store.dispose();
    // Sem ninguém escutando, o fechamento do controller não termina.
    source.entries[nov]!.stream.listen((_) {});
  });
}
