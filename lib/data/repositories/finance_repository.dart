import 'package:drift/drift.dart';

import '../../core/month/month_key.dart';
import '../../domain/models/models.dart';
import '../../domain/rules/month_closing.dart';
import '../../domain/rules/month_generator.dart';
import '../db/app_database.dart';
import 'mappers.dart';

/// Converte Drift ↔ domínio e faz as operações atômicas (transações).
///
/// Todo mês pode ser editado. Mês sem registro é projeção: a primeira
/// edição grava o mês (gerado do mês base) e aplica a mudança.
class FinanceRepository {
  FinanceRepository(this._db, {MonthKey Function()? today})
    : _today = today ?? MonthKey.current;

  final AppDatabase _db;
  final MonthKey Function() _today;

  static const _kFirstMonth = 'firstMonth';
  static const _kInitialInvestment = 'initialInvestmentCents';

  MonthKey get today => _today();

  // ---------------------------------------------------------------- leitura

  Stream<List<RecurringItem>> watchRecurring() =>
      (_db.select(_db.recurringItems)..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.id),
          ]))
          .watch()
          .map((rows) => rows.map(recurringFromRow).toList());

  Stream<List<AnnualItem>> watchAnnual() =>
      (_db.select(_db.annualItems)..orderBy([
            (t) => OrderingTerm(expression: t.monthOfYear),
            (t) => OrderingTerm(expression: t.id),
          ]))
          .watch()
          .map((rows) => rows.map(annualFromRow).toList());

  Stream<List<CreditCard>> watchCards() =>
      (_db.select(_db.cards)..orderBy([
            (t) => OrderingTerm(expression: t.sortOrder),
            (t) => OrderingTerm(expression: t.id),
          ]))
          .watch()
          .map((rows) => rows.map(cardFromRow).toList());

  Stream<List<MonthRecord>> watchMonths() =>
      (_db.select(_db.months)
            ..orderBy([(t) => OrderingTerm(expression: t.monthKey)]))
          .watch()
          .map((rows) => rows.map(monthFromRow).toList());

  Stream<List<MonthEntry>> watchEntries(MonthKey month) =>
      (_db.select(_db.monthEntries)
            ..where((t) => t.monthKey.equals(month.value))
            ..orderBy([(t) => OrderingTerm(expression: t.id)]))
          .watch()
          .map((rows) => rows.map(entryFromRow).toList());

  Stream<List<InvestmentMove>> watchMoves() =>
      (_db.select(_db.investmentMoves)..orderBy([
            (t) => OrderingTerm(expression: t.monthKey),
            (t) => OrderingTerm(expression: t.day),
          ]))
          .watch()
          .map((rows) => rows.map(moveFromRow).toList());

  Stream<AppSettings> watchSettings() =>
      _db.select(_db.settingsEntries).watch().map(_settingsFromRows);

  Future<AppSettings> readSettings() async =>
      _settingsFromRows(await _db.select(_db.settingsEntries).get());

  Future<List<MonthEntry>> readEntries(MonthKey month) async =>
      (await (_db.select(
            _db.monthEntries,
          )..where((t) => t.monthKey.equals(month.value))).get())
          .map(entryFromRow)
          .toList();

  Future<List<MonthRecord>> readMonths() async =>
      (await _db.select(_db.months).get()).map(monthFromRow).toList();

  AppSettings _settingsFromRows(List<SettingsEntryRow> rows) {
    final map = {for (final r in rows) r.key: r.value};
    final first = int.tryParse(map[_kFirstMonth] ?? '');
    return AppSettings(
      firstMonth: first == null ? today : MonthKey.fromInt(first),
      initialInvestmentCents: int.tryParse(map[_kInitialInvestment] ?? '') ?? 0,
    );
  }

  // ------------------------------------------------------------ meses

  /// Primeira abertura: grava o primeiro mês. Depois, garante gravados os
  /// meses do primeiro até o atual (os que ficaram sem uso entram previstos).
  Future<void> bootstrap() async {
    final rows = await _db.select(_db.settingsEntries).get();
    if (!rows.any((r) => r.key == _kFirstMonth)) {
      await _putSetting(_kFirstMonth, '${today.value}');
    }
    final settings = await readSettings();
    for (final m in settings.firstMonth.rangeTo(today)) {
      await ensureMonth(m);
    }
  }

  /// Grava o mês a partir do mês base, se ainda não estiver gravado.
  Future<void> ensureMonth(MonthKey month) => _db.transaction(() async {
    final exists = await (_db.select(
      _db.months,
    )..where((t) => t.monthKey.equals(month.value))).getSingleOrNull();
    if (exists != null) return;
    final now = DateTime.now();
    await _db
        .into(_db.months)
        .insert(
          MonthsCompanion.insert(
            monthKey: Value(month.value),
            generatedAt: now,
          ),
        );
    for (final e in await generateProjection(month)) {
      await _db.into(_db.monthEntries).insert(entryToCompanion(e, now));
    }
  });

  /// Lançamentos de um mês não gravado, calculados na hora.
  Future<List<MonthEntry>> generateProjection(MonthKey month) async =>
      generateMonth(
        month: month,
        recurring: (await _db.select(_db.recurringItems).get())
            .map(recurringFromRow)
            .toList(),
        annual: (await _db.select(_db.annualItems).get())
            .map(annualFromRow)
            .toList(),
        cards: (await _db.select(_db.cards).get()).map(cardFromRow).toList(),
      );

  /// Reabre o mês (se fechado) e os fechados depois dele.
  Future<List<MonthKey>> _reopenFor(MonthKey month) async {
    final toReopen = monthsToReopen(month, await readMonths());
    for (final m in toReopen) {
      await (_db.update(
        _db.months,
      )..where((t) => t.monthKey.equals(m.value))).write(
        const MonthsCompanion(
          closedAt: Value(null),
          investmentDeltaCents: Value(null),
          closingBalanceCents: Value(null),
        ),
      );
    }
    return toReopen;
  }

  Future<void> closeMonth(
    MonthKey month, {
    required int deltaCents,
    required int closingBalanceCents,
  }) => _db.transaction(() async {
    await ensureMonth(month);
    await (_db.update(
      _db.months,
    )..where((t) => t.monthKey.equals(month.value))).write(
      MonthsCompanion(
        closedAt: Value(DateTime.now()),
        investmentDeltaCents: Value(deltaCents),
        closingBalanceCents: Value(closingBalanceCents),
      ),
    );
  });

  /// Reabre o mês e os fechados depois dele. Devolve os meses reabertos.
  Future<List<MonthKey>> reopenMonth(MonthKey month) =>
      _db.transaction(() => _reopenFor(month));

  // ------------------------------------------------------------ lançamentos

  /// Salva um lançamento. Se o mês for projeção, grava o mês antes.
  /// Devolve os meses reabertos pela edição.
  Future<List<MonthKey>> saveEntry(MonthEntry entry) =>
      _db.transaction(() async {
        await ensureMonth(entry.monthKey);
        var id = entry.id;
        if (id == null) {
          final row =
              await (_db.select(_db.monthEntries)..where(
                    (t) =>
                        t.monthKey.equals(entry.monthKey.value) &
                        t.source.equalsValue(entry.source) &
                        t.sourceId.equalsNullable(entry.sourceId),
                  ))
                  .getSingleOrNull();
          if (row == null) {
            await _db
                .into(_db.monthEntries)
                .insert(entryToCompanion(entry, DateTime.now()));
            return _reopenFor(entry.monthKey);
          }
          id = row.id;
        }
        await (_db.update(_db.monthEntries)..where((t) => t.id.equals(id!)))
            .write(entryToCompanion(entry, DateTime.now()));
        return _reopenFor(entry.monthKey);
      });

  /// Avulso ou ajuste: só neste mês, sem alterar o mês base.
  Future<List<MonthKey>> addEntry(MonthEntry entry) =>
      _db.transaction(() async {
        await ensureMonth(entry.monthKey);
        await _db
            .into(_db.monthEntries)
            .insert(entryToCompanion(entry, DateTime.now()));
        return _reopenFor(entry.monthKey);
      });

  /// Remove um avulso ou ajuste. Itens do mês base usam "Não ocorreu".
  Future<List<MonthKey>> deleteEntry(MonthEntry entry) =>
      _db.transaction(() async {
        if (entry.id == null || entry.isFromBase) return const <MonthKey>[];
        await (_db.delete(
          _db.monthEntries,
        )..where((t) => t.id.equals(entry.id!))).go();
        return _reopenFor(entry.monthKey);
      });

  // ------------------------------------------------------------ investimento

  Future<List<MonthKey>> addYield(
    MonthKey month,
    int day,
    int amountCents, {
    String? note,
  }) => _db.transaction(() async {
    await _db
        .into(_db.investmentMoves)
        .insert(
          InvestmentMovesCompanion.insert(
            monthKey: month.value,
            day: month.clampDay(day),
            amountCents: amountCents,
            note: Value(note),
          ),
        );
    return _reopenFor(month);
  });

  Future<List<MonthKey>> deleteYield(InvestmentMove move) =>
      _db.transaction(() async {
        await (_db.delete(
          _db.investmentMoves,
        )..where((t) => t.id.equals(move.id))).go();
        return _reopenFor(move.monthKey);
      });

  /// Mudar o valor inicial muda o saldo esperado de todos os meses:
  /// os fechados são reabertos para conferir de novo.
  Future<List<MonthKey>> setInitialInvestment(int cents) =>
      _db.transaction(() async {
        await _putSetting(_kInitialInvestment, '$cents');
        final settings = await readSettings();
        return _reopenFor(settings.firstMonth);
      });

  Future<List<MonthKey>> setFirstMonth(MonthKey month) async {
    final reopened = await _db.transaction(() async {
      final old = (await readSettings()).firstMonth;
      await _putSetting(_kFirstMonth, '${month.value}');
      return _reopenFor(month.isBefore(old) ? month : old);
    });
    await bootstrap();
    return reopened;
  }

  Future<void> _putSetting(String key, String value) => _db
      .into(_db.settingsEntries)
      .insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(key: key, value: value),
      );

  // ------------------------------------------------------------ mês base

  /// `id <= 0` cria; senão atualiza.
  Future<int> saveRecurring(RecurringItem item) => _db.transaction(() async {
    final companion = RecurringItemsCompanion(
      kind: Value(item.kind),
      name: Value(item.name),
      amountCents: Value(item.amountCents),
      day: Value(item.day),
      paidWithCardId: Value(item.paidWithCardId),
      isInvestmentMove: Value(item.isInvestmentMove),
      validFrom: Value(item.validFrom?.value),
      validTo: Value(item.validTo?.value),
      sortOrder: Value(item.sortOrder),
    );
    final id = item.id > 0
        ? item.id
        : await _db.into(_db.recurringItems).insert(companion);
    if (item.id > 0) {
      await (_db.update(
        _db.recurringItems,
      )..where((t) => t.id.equals(id))).write(companion);
    }
    await _reconcileOpenMonths();
    return id;
  });

  Future<int> saveAnnual(AnnualItem item) => _db.transaction(() async {
    final companion = AnnualItemsCompanion(
      kind: Value(item.kind),
      name: Value(item.name),
      monthOfYear: Value(item.monthOfYear),
      day: Value(item.day),
      amountCents: Value(item.amountCents),
      paidWithCardId: Value(item.paidWithCardId),
      isInvestmentMove: Value(item.isInvestmentMove),
      validFrom: Value(item.validFrom?.value),
      validTo: Value(item.validTo?.value),
    );
    final id = item.id > 0
        ? item.id
        : await _db.into(_db.annualItems).insert(companion);
    if (item.id > 0) {
      await (_db.update(
        _db.annualItems,
      )..where((t) => t.id.equals(id))).write(companion);
    }
    await _reconcileOpenMonths();
    return id;
  });

  Future<int> saveCard(CreditCard card) => _db.transaction(() async {
    final companion = CardsCompanion(
      nickname: Value(card.nickname),
      lastDigits: Value(card.lastDigits),
      goalCents: Value(card.goalCents),
      paymentDay: Value(card.paymentDay),
      validFrom: Value(card.validFrom?.value),
      validTo: Value(card.validTo?.value),
      sortOrder: Value(card.sortOrder),
    );
    final id = card.id > 0
        ? card.id
        : await _db.into(_db.cards).insert(companion);
    if (card.id > 0) {
      await (_db.update(
        _db.cards,
      )..where((t) => t.id.equals(id))).write(companion);
    }
    await _reconcileOpenMonths();
    return id;
  });

  /// Encerra a partir do mês atual: meses anteriores mantêm o histórico.
  Future<void> archiveRecurring(RecurringItem item) => saveRecurring(
    RecurringItem(
      id: item.id,
      kind: item.kind,
      name: item.name,
      amountCents: item.amountCents,
      day: item.day,
      paidWithCardId: item.paidWithCardId,
      isInvestmentMove: item.isInvestmentMove,
      validFrom: item.validFrom,
      validTo: today.previous,
      sortOrder: item.sortOrder,
    ),
  );

  Future<void> archiveAnnual(AnnualItem item) => saveAnnual(
    AnnualItem(
      id: item.id,
      kind: item.kind,
      name: item.name,
      monthOfYear: item.monthOfYear,
      day: item.day,
      amountCents: item.amountCents,
      paidWithCardId: item.paidWithCardId,
      isInvestmentMove: item.isInvestmentMove,
      validFrom: item.validFrom,
      validTo: today.previous,
    ),
  );

  Future<void> archiveCard(CreditCard card) => saveCard(
    CreditCard(
      id: card.id,
      nickname: card.nickname,
      lastDigits: card.lastDigits,
      goalCents: card.goalCents,
      paymentDay: card.paymentDay,
      validFrom: card.validFrom,
      validTo: today.previous,
      sortOrder: card.sortOrder,
    ),
  );

  /// Mudanças no mês base valem a partir do mês atual: atualizam os meses
  /// gravados e abertos (atual e futuros), só nos lançamentos intocados.
  Future<void> _reconcileOpenMonths() async {
    final from = today;
    final months = await readMonths();
    for (final record in months) {
      if (record.isClosed || record.monthKey.isBefore(from)) continue;
      final plan = reconcileMonth(
        existing: await readEntries(record.monthKey),
        generated: await generateProjection(record.monthKey),
      );
      if (plan.isEmpty) continue;
      final now = DateTime.now();
      for (final e in plan.toInsert) {
        await _db.into(_db.monthEntries).insert(entryToCompanion(e, now));
      }
      for (final e in plan.toUpdate) {
        await (_db.update(
          _db.monthEntries,
        )..where((t) => t.id.equals(e.id!))).write(entryToCompanion(e, now));
      }
      for (final e in plan.toDelete) {
        await (_db.delete(
          _db.monthEntries,
        )..where((t) => t.id.equals(e.id!))).go();
      }
    }
  }
}
