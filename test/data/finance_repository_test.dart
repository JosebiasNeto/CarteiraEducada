import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/repositories/finance_repository.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const dec = MonthKey(2026, 12);
const jan = MonthKey(2027, 1);

void main() {
  late AppDatabase db;
  late FinanceRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = FinanceRepository(db, today: () => dec);
  });

  tearDown(() => db.close());

  Future<void> seedBase() async {
    await repo.saveRecurring(
      const RecurringItem(
        id: 0,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 500000,
        day: 5,
      ),
    );
    await repo.saveCard(
      const CreditCard(
        id: 0,
        nickname: 'Azul',
        goalCents: 80000,
        paymentDay: 10,
      ),
    );
  }

  test('bootstrap grava o primeiro mês e o mês atual', () async {
    await repo.bootstrap();
    final settings = await repo.readSettings();
    expect(settings.firstMonth, dec);
    expect((await repo.readMonths()).map((m) => m.monthKey), [dec]);
  });

  test('ensureMonth é idempotente', () async {
    await seedBase();
    await repo.ensureMonth(jan);
    await repo.ensureMonth(jan);
    expect((await repo.readEntries(jan)).length, 2);
  });

  test('mês base novo entra no mês aberto gravado', () async {
    await repo.bootstrap();
    await seedBase();
    final entries = await repo.readEntries(dec);
    expect(entries.map((e) => e.name), containsAll(['Salário', 'Azul']));
  });

  test('editar mês futuro (projeção) grava o mês', () async {
    await repo.bootstrap();
    await seedBase();
    final projected = await repo.generateProjection(jan);
    final salary = projected.singleWhere((e) => e.name == 'Salário');
    await repo.saveEntry(salary.copyWith(plannedCents: 520000));
    final saved = await repo.readEntries(jan);
    expect(saved.length, 2);
    expect(saved.singleWhere((e) => e.name == 'Salário').plannedCents, 520000);
  });

  test('mudança no mês base preserva lançamento alterado', () async {
    await repo.bootstrap();
    await seedBase();
    final salary = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    await repo.saveEntry(salary.copyWith(status: EntryStatus.done));
    await repo.saveRecurring(
      RecurringItem(
        id: salary.sourceId!,
        kind: FlowKind.income,
        name: 'Salário',
        amountCents: 600000,
        day: 5,
      ),
    );
    final after = (await repo.readEntries(
      dec,
    )).singleWhere((e) => e.name == 'Salário');
    expect(after.plannedCents, 500000);
  });

  test('editar mês fechado reabre ele e os seguintes', () async {
    await repo.bootstrap();
    await seedBase();
    await repo.closeMonth(dec, deltaCents: 1, closingBalanceCents: 1);
    await repo.ensureMonth(jan);
    await repo.closeMonth(jan, deltaCents: 1, closingBalanceCents: 1);
    final entry = (await repo.readEntries(dec)).first;
    final reopened = await repo.saveEntry(
      entry.copyWith(status: EntryStatus.done),
    );
    expect(reopened, [dec, jan]);
    expect((await repo.readMonths()).any((m) => m.isClosed), isFalse);
  });

  test('avulso e rendimento', () async {
    await repo.bootstrap();
    await repo.addEntry(
      const MonthEntry(
        monthKey: jan,
        kind: EntryKind.expense,
        source: EntrySource.oneOff,
        name: 'Viagem',
        baseCents: 300000,
        plannedCents: 300000,
        day: 20,
      ),
    );
    expect((await repo.readEntries(jan)).single.name, 'Viagem');
    await repo.addYield(dec, 31, 1500);
    final moves = await repo.watchMoves().first;
    expect(moves.single.amountCents, 1500);
  });
}
