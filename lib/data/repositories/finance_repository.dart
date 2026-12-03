import 'package:drift/drift.dart';

import '../../core/month/month_key.dart';
import '../../domain/models/models.dart';
import '../../domain/rules/backup_codec.dart';
import '../../domain/rules/base_versioning.dart';
import '../../domain/rules/entry_move.dart';
import '../../domain/rules/month_closing.dart';
import '../../domain/rules/month_generator.dart';
import '../../domain/rules/report_names.dart';
import '../db/app_database.dart';
import 'mappers.dart';

/// Converte Drift ↔ domínio e faz as operações atômicas (transações).
///
/// Todo mês pode ser editado. Mês sem registro é projeção: a primeira
/// edição grava o mês (gerado do mês base) e aplica a mudança.
///
/// Tudo aqui lê e edita só o relatório ativo. As leituras reativas consultam
/// qual é o ativo no próprio SQL, então trocar de relatório atualiza as telas.
class FinanceRepository {
  FinanceRepository(
    this._db, {
    MonthKey Function()? today,
    DateTime Function()? now,
  }) : _now =
           now ??
           (today != null
               ? () {
                   final t = today();
                   return DateTime(t.year, t.month, 15);
                 }
               : DateTime.now),
       _today =
           today ??
           (now != null ? () => MonthKey.fromDate(now()) : MonthKey.current);

  final AppDatabase _db;
  final MonthKey Function() _today;
  final DateTime Function() _now;

  static const _kFirstMonth = settingFirstMonth;
  static const _kInitialInvestment = settingInitialInvestment;
  static const _kOnboardingCompleted = 'onboardingCompleted';
  static const _kLastBackupAt = 'lastBackupAt';
  static const _kInstalledAt = 'installedAt';

  MonthKey get today => _today();
  DateTime get now => _now();

  // ------------------------------------------------------------- relatórios

  /// Filtra pelas linhas do relatório ativo.
  Expression<bool> _inActive(Expression<int> reportId) => reportId.equalsExp(
    subqueryExpression<int>(
      _db.selectOnly(_db.reports)
        ..addColumns([_db.reports.id])
        ..where(_db.reports.isActive),
    ),
  );

  Future<Report> readActiveReport() async => reportFromRow(
    await (_db.select(_db.reports)..where((t) => t.isActive)).getSingle(),
  );

  Future<Value<int>> _activeId() async => Value((await readActiveReport()).id);

  SimpleSelectStatement<$ReportsTable, ReportRow> _reportsQuery() =>
      _db.select(_db.reports)..orderBy([(t) => OrderingTerm.asc(t.id)]);

  Stream<List<Report>> watchReports() =>
      _reportsQuery().watch().map((rows) => rows.map(reportFromRow).toList());

  Future<List<Report>> readReports() async =>
      (await _reportsQuery().get()).map(reportFromRow).toList();

  /// Torna o relatório ativo e grava os meses dele até hoje.
  Future<void> selectReport(int id) => _db.transaction(() async {
    final exists = (await readReports()).any((r) => r.id == id);
    if (!exists) throw ArgumentError.value(id, 'id', 'Relatório inexistente');
    await _db
        .update(_db.reports)
        .write(ReportsCompanion.custom(isActive: _db.reports.id.equals(id)));
    await bootstrap();
  });

  Future<void> renameReport(int id, String name) => _db.transaction(() async {
    final others = (await readReports()).where((r) => r.id != id);
    final unique = uniqueReportName(name.trim(), others.map((r) => r.name));
    await (_db.update(_db.reports)..where((t) => t.id.equals(id))).write(
      ReportsCompanion(name: Value(unique)),
    );
  });

  /// Exclui o relatório com todos os dados dele. Se era o ativo, o primeiro
  /// dos outros passa a ser. Se era o único, um "Relatório padrão" novo e vazio
  /// fica no lugar, e o app volta ao começo.
  Future<void> deleteReport(int id) => _db.transaction(() async {
    final reports = await readReports();
    final report = reports.where((r) => r.id == id).firstOrNull;
    if (report == null) return;
    if (report.isActive) {
      final next = reports.where((r) => r.id != id).firstOrNull;
      await selectReport(
        next?.id ??
            await _db
                .into(_db.reports)
                .insert(ReportsCompanion.insert(name: defaultReportName)),
      );
    }
    // As outras tabelas são limpas em cascata.
    await (_db.delete(_db.reports)..where((t) => t.id.equals(id))).go();
  });

  // ---------------------------------------------------------------- leitura

  JoinedSelectStatement<HasResultSet, dynamic> _recurringQuery() =>
      _db.select(_db.recurringItems).join([
        leftOuterJoin(
          _db.recurringVersions,
          _db.recurringVersions.itemId.equalsExp(_db.recurringItems.id),
        ),
      ])
        ..where(_inActive(_db.recurringItems.reportId))
        ..orderBy([
        OrderingTerm.asc(_db.recurringItems.sortOrder),
        OrderingTerm.asc(_db.recurringItems.id),
        OrderingTerm.asc(_db.recurringVersions.id),
      ]);

  List<RecurringItem> _mapRecurringJoin(List<TypedResult> rows) {
    final items = <int, RecurringItemRow>{};
    final versions = <int, List<RecurringVersion>>{};
    for (final row in rows) {
      final item = row.readTable(_db.recurringItems);
      items.putIfAbsent(item.id, () => item);
      final ver = row.readTableOrNull(_db.recurringVersions);
      if (ver != null) {
        versions.putIfAbsent(item.id, () => []).add(recurringVersionFromRow(ver));
      }
    }
    return [
      for (final entry in items.entries)
        recurringFromRow(entry.value, versions[entry.key] ?? const []),
    ];
  }

  JoinedSelectStatement<HasResultSet, dynamic> _annualQuery() =>
      _db.select(_db.annualItems).join([
        leftOuterJoin(
          _db.annualVersions,
          _db.annualVersions.itemId.equalsExp(_db.annualItems.id),
        ),
      ])
        ..where(_inActive(_db.annualItems.reportId))
        ..orderBy([
        OrderingTerm.asc(_db.annualItems.monthOfYear),
        OrderingTerm.asc(_db.annualItems.id),
        OrderingTerm.asc(_db.annualVersions.id),
      ]);

  List<AnnualItem> _mapAnnualJoin(List<TypedResult> rows) {
    final items = <int, AnnualItemRow>{};
    final versions = <int, List<AnnualVersion>>{};
    for (final row in rows) {
      final item = row.readTable(_db.annualItems);
      items.putIfAbsent(item.id, () => item);
      final ver = row.readTableOrNull(_db.annualVersions);
      if (ver != null) {
        versions.putIfAbsent(item.id, () => []).add(annualVersionFromRow(ver));
      }
    }
    return [
      for (final entry in items.entries)
        annualFromRow(entry.value, versions[entry.key] ?? const []),
    ];
  }

  JoinedSelectStatement<HasResultSet, dynamic> _cardsQuery() =>
      _db.select(_db.cards).join([
        leftOuterJoin(
          _db.cardVersions,
          _db.cardVersions.cardId.equalsExp(_db.cards.id),
        ),
      ])
        ..where(_inActive(_db.cards.reportId))
        ..orderBy([
        OrderingTerm.asc(_db.cards.sortOrder),
        OrderingTerm.asc(_db.cards.id),
        OrderingTerm.asc(_db.cardVersions.id),
      ]);

  List<CreditCard> _mapCardsJoin(List<TypedResult> rows) {
    final items = <int, CardRow>{};
    final versions = <int, List<CardVersion>>{};
    for (final row in rows) {
      final card = row.readTable(_db.cards);
      items.putIfAbsent(card.id, () => card);
      final ver = row.readTableOrNull(_db.cardVersions);
      if (ver != null) {
        versions.putIfAbsent(card.id, () => []).add(cardVersionFromRow(ver));
      }
    }
    return [
      for (final entry in items.entries)
        cardFromRow(entry.value, versions[entry.key] ?? const []),
    ];
  }

  Stream<List<RecurringItem>> watchRecurring() =>
      _recurringQuery().watch().map(_mapRecurringJoin);

  Future<List<RecurringItem>> readRecurring() async =>
      _mapRecurringJoin(await _recurringQuery().get());

  Stream<List<AnnualItem>> watchAnnual() =>
      _annualQuery().watch().map(_mapAnnualJoin);

  Future<List<AnnualItem>> readAnnual() async =>
      _mapAnnualJoin(await _annualQuery().get());

  Stream<List<CreditCard>> watchCards() =>
      _cardsQuery().watch().map(_mapCardsJoin);

  Future<List<CreditCard>> readCards() async =>
      _mapCardsJoin(await _cardsQuery().get());

  Stream<List<MonthRecord>> watchMonths() =>
      (_db.select(_db.months)
            ..where((t) => _inActive(t.reportId))
            ..orderBy([(t) => OrderingTerm(expression: t.monthKey)]))
          .watch()
          .map((rows) => rows.map(monthFromRow).toList());

  Stream<List<MonthEntry>> watchEntries(MonthKey month) =>
      (_db.select(_db.monthEntries)
            ..where(
              (t) => _inActive(t.reportId) & t.monthKey.equals(month.value),
            )
            ..orderBy([(t) => OrderingTerm(expression: t.id)]))
          .watch()
          .map((rows) => rows.map(entryFromRow).toList());

  Stream<List<InvestmentMove>> watchMoves() =>
      (_db.select(_db.investmentMoves)
            ..where((t) => _inActive(t.reportId))
            ..orderBy([
              (t) => OrderingTerm(expression: t.monthKey),
              (t) => OrderingTerm(expression: t.day),
            ]))
          .watch()
          .map((rows) => rows.map(moveFromRow).toList());

  SimpleSelectStatement<$SettingsEntriesTable, SettingsEntryRow>
  _settingsQuery() =>
      _db.select(_db.settingsEntries)..where((t) => _inActive(t.reportId));

  Stream<AppSettings> watchSettings() =>
      _settingsQuery().watch().map(_settingsFromRows);

  Future<AppSettings> readSettings() async =>
      _settingsFromRows(await _settingsQuery().get());

  Future<List<MonthEntry>> readEntries(MonthKey month) async =>
      (await (_db.select(
            _db.monthEntries,
          )..where(
            (t) => _inActive(t.reportId) & t.monthKey.equals(month.value),
          )).get())
          .map(entryFromRow)
          .toList();

  Future<List<MonthRecord>> readMonths() async =>
      (await (_db.select(_db.months)
                ..where((t) => _inActive(t.reportId))
                ..orderBy([(t) => OrderingTerm(expression: t.monthKey)]))
              .get())
          .map(monthFromRow)
          .toList();

  AppSettings _settingsFromRows(List<SettingsEntryRow> rows) {
    final map = {for (final r in rows) r.key: r.value};
    final first = int.tryParse(map[_kFirstMonth] ?? '');
    return AppSettings(
      firstMonth: first == null ? today : MonthKey.fromInt(first),
      initialInvestmentCents: int.tryParse(map[_kInitialInvestment] ?? '') ?? 0,
      onboardingCompleted: map[_kOnboardingCompleted] == 'true',
      lastBackupAt: DateTime.tryParse(map[_kLastBackupAt] ?? ''),
      installedAt: DateTime.tryParse(map[_kInstalledAt] ?? ''),
    );
  }

  // ------------------------------------------------------------ meses

  /// Primeira abertura: grava o primeiro mês. Depois, garante gravados os
  /// meses do primeiro até o atual (os que ficaram sem uso entram previstos).
  Future<void> bootstrap() async {
    final rows = await _settingsQuery().get();
    final map = {for (final r in rows) r.key: r.value};
    if (!map.containsKey(_kFirstMonth)) {
      await _putSetting(_kFirstMonth, '${today.value}');
    }
    if (!map.containsKey(_kInstalledAt)) {
      await _putSetting(_kInstalledAt, now.toIso8601String());
    }
    if (!map.containsKey(_kOnboardingCompleted)) {
      final hasBaseData =
          (await readRecurring()).isNotEmpty ||
          (await readCards()).isNotEmpty ||
          (await readAnnual()).isNotEmpty ||
          (int.tryParse(map[_kInitialInvestment] ?? '') ?? 0) != 0;
      if (hasBaseData) {
        await _putSetting(_kOnboardingCompleted, 'true');
      }
    }
    final settings = await readSettings();
    for (final m in settings.firstMonth.rangeTo(today)) {
      await ensureMonth(m);
    }
  }

  /// Conclui o onboarding salvando investimento inicial, cartões e itens do
  /// mês base numa única transação e reconciliando os meses abertos.
  Future<void> completeOnboarding({
    int initialInvestmentCents = 0,
    List<CreditCard> cards = const [],
    List<RecurringItem> recurring = const [],
  }) => _db.transaction(() async {
    await _putSetting(_kInitialInvestment, '$initialInvestmentCents');

    final cardIdMap = <int, int>{};
    for (final c in cards) {
      final newId = await _db
          .into(_db.cards)
          .insert(
            CardsCompanion(
              reportId: await _activeId(),
              nickname: Value(c.nickname),
              lastDigits: Value(c.lastDigits),
              goalCents: Value(c.goalCents),
              paymentDay: Value(c.paymentDay),
              validFrom: const Value(null),
              validTo: const Value(null),
              sortOrder: Value(c.sortOrder),
            ),
          );
      await _db
          .into(_db.cardVersions)
          .insert(
            CardVersionsCompanion.insert(
              cardId: newId,
              nickname: c.nickname,
              lastDigits: Value(c.lastDigits),
              goalCents: c.goalCents,
              paymentDay: c.paymentDay,
              validFrom: const Value(null),
              validTo: const Value(null),
            ),
          );
      cardIdMap[c.id] = newId;
    }

    for (final item in recurring) {
      final mappedCardId = item.paidWithCardId == null
          ? null
          : cardIdMap[item.paidWithCardId!] ?? item.paidWithCardId;
      final newId = await _db
          .into(_db.recurringItems)
          .insert(
            RecurringItemsCompanion(
              reportId: await _activeId(),
              kind: Value(item.kind),
              name: Value(item.name),
              amountCents: Value(item.amountCents),
              day: Value(item.day),
              paidWithCardId: Value(item.isInvestmentMove ? null : mappedCardId),
              isInvestmentMove: Value(item.isInvestmentMove),
              validFrom: const Value(null),
              validTo: const Value(null),
              sortOrder: Value(item.sortOrder),
            ),
          );
      await _db
          .into(_db.recurringVersions)
          .insert(
            RecurringVersionsCompanion.insert(
              itemId: newId,
              name: item.name,
              amountCents: item.amountCents,
              day: Value(item.day),
              paidWithCardId: Value(item.isInvestmentMove ? null : mappedCardId),
              isInvestmentMove: Value(item.isInvestmentMove),
              validFrom: const Value(null),
              validTo: const Value(null),
            ),
          );
    }

    await _putSetting(_kOnboardingCompleted, 'true');
    final settings = await readSettings();
    await _reconcileOpenMonths(settings.firstMonth);
  });

  /// Grava o mês a partir do mês base, se ainda não estiver gravado.
  Future<void> ensureMonth(MonthKey month) => _db.transaction(() async {
    final exists = await (_db.select(
      _db.months,
    )..where(
      (t) => _inActive(t.reportId) & t.monthKey.equals(month.value),
    )).getSingleOrNull();
    if (exists != null) return;
    final stamp = now;
    await _db
        .into(_db.months)
        .insert(
          MonthsCompanion.insert(
            reportId: (await _activeId()).value,
            monthKey: month.value,
            generatedAt: stamp,
          ),
        );
    final movedOut = await _movedOutOriginKeys(month);
    for (final e in await generateProjection(month)) {
      if (e.originKey != null && movedOut.contains(e.originKey)) continue;
      await _insertEntry(e, stamp);
    }
  });

  /// Lançamentos de um mês não gravado, calculados na hora.
  Future<List<MonthEntry>> generateProjection(MonthKey month) async =>
      generateMonth(
        month: month,
        recurring: await readRecurring(),
        annual: await readAnnual(),
        cards: await readCards(),
      );

  /// Reabre o mês (se fechado) e os fechados depois dele.
  Future<List<MonthKey>> _reopenFor(MonthKey month) async {
    final toReopen = monthsToReopen(month, await readMonths());
    await _reopenList(toReopen);
    return toReopen;
  }

  Future<void> _reopenList(List<MonthKey> toReopen) async {
    for (final m in toReopen) {
      await (_db.update(
        _db.months,
      )..where(
        (t) => _inActive(t.reportId) & t.monthKey.equals(m.value),
      )).write(
        const MonthsCompanion(
          closedAt: Value(null),
          investmentDeltaCents: Value(null),
          closingBalanceCents: Value(null),
        ),
      );
    }
  }

  Future<void> closeMonth(
    MonthKey month, {
    required int deltaCents,
    required int closingBalanceCents,
  }) => _db.transaction(() async {
    await ensureMonth(month);
    await (_db.update(
      _db.months,
    )..where(
      (t) => _inActive(t.reportId) & t.monthKey.equals(month.value),
    )).write(
      MonthsCompanion(
        closedAt: Value(now),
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
          final row = await _findPersistedRow(entry);
          if (row == null) {
            await _insertEntry(entry, now);
            return _reopenFor(entry.monthKey);
          }
          id = row.id;
        }
        await (_db.update(_db.monthEntries)..where((t) => t.id.equals(id!)))
            .write(entryToCompanion(entry, now));
        return _reopenFor(entry.monthKey);
      });

  /// Move um lançamento para `targetMonth` (ex.: mês seguinte), preservando
  /// o mês de origem (`referenceMonthKey`) para não ser gerado de novo.
  /// Reabre origem e destino se estiverem fechados.
  Future<List<MonthKey>> moveEntry(
    MonthEntry entry,
    MonthKey targetMonth, {
    int? day,
  }) => _db.transaction(() async {
    if (entry.monthKey == targetMonth) return const <MonthKey>[];
    await ensureMonth(entry.monthKey);
    var id = entry.id;
    if (id == null) {
      final row = await _findPersistedRow(entry);
      if (row == null) return const <MonthKey>[];
      id = row.id;
    }
    await ensureMonth(targetMonth);
    final moved = moveEntryToMonth(
      entry.copyWith(id: id),
      targetMonth,
      day: day,
    );
    await (_db.update(
      _db.monthEntries,
    )..where((t) => t.id.equals(id!))).write(entryToCompanion(moved, now));
    final toReopen = monthsToReopenForMove(
      entry.monthKey,
      targetMonth,
      await readMonths(),
    );
    await _reopenList(toReopen);
    return toReopen;
  });

  Future<void> _insertEntry(MonthEntry entry, DateTime stamp) async => _db
      .into(_db.monthEntries)
      .insert(
        entryToCompanion(entry, stamp).copyWith(reportId: await _activeId()),
      );

  Future<MonthEntryRow?> _findPersistedRow(MonthEntry entry) =>
      (_db.select(_db.monthEntries)..where(
            (t) =>
                _inActive(t.reportId) &
                t.monthKey.equals(entry.monthKey.value) &
                t.source.equalsValue(entry.source) &
                t.sourceId.equalsNullable(entry.sourceId) &
                t.referenceMonthKey.equals(entry.effectiveReferenceMonth.value),
          ))
          .getSingleOrNull();

  /// Avulso ou ajuste: só neste mês, sem alterar o mês base.
  Future<List<MonthKey>> addEntry(MonthEntry entry) =>
      _db.transaction(() async {
        await ensureMonth(entry.monthKey);
        await _insertEntry(entry, now);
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
            reportId: (await _activeId()).value,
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

  Future<void> recordLastBackupAt(DateTime at) =>
      _putSetting(_kLastBackupAt, at.toIso8601String());

  Future<void> _putSetting(String key, String value) async => _db
      .into(_db.settingsEntries)
      .insertOnConflictUpdate(
        SettingsEntriesCompanion.insert(
          reportId: (await _activeId()).value,
          key: key,
          value: value,
        ),
      );

  // ------------------------------------------------------------ mês base (D6)

  /// `id <= 0` cria; senão cria nova versão vigente a partir de `applyFrom`
  /// (padrão: primeiro mês aberto >= hoje), sem alterar meses anteriores.
  Future<int> saveRecurring(RecurringItem item, {MonthKey? applyFrom}) =>
      _db.transaction(() async {
        if (item.id <= 0) {
          final validFrom = applyFrom ?? item.validFrom;
          final id = await _db
              .into(_db.recurringItems)
              .insert(
                RecurringItemsCompanion(
                  reportId: await _activeId(),
                  kind: Value(item.kind),
                  name: Value(item.name),
                  amountCents: Value(item.amountCents),
                  day: Value(item.day),
                  paidWithCardId: Value(item.paidWithCardId),
                  isInvestmentMove: Value(item.isInvestmentMove),
                  validFrom: Value(validFrom?.value),
                  validTo: Value(item.validTo?.value),
                  sortOrder: Value(item.sortOrder),
                ),
              );
          await _db
              .into(_db.recurringVersions)
              .insert(
                RecurringVersionsCompanion.insert(
                  itemId: id,
                  name: item.name,
                  amountCents: item.amountCents,
                  day: Value(item.day),
                  paidWithCardId: Value(item.paidWithCardId),
                  isInvestmentMove: Value(item.isInvestmentMove),
                  validFrom: Value(validFrom?.value),
                  validTo: Value(item.validTo?.value),
                ),
              );
          await _reconcileOpenMonths(applyFrom ?? today);
          return id;
        }

        final existing = (await readRecurring())
            .where((r) => r.id == item.id)
            .first;
        final from =
            applyFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final incoming = RecurringVersion(
          itemId: item.id,
          name: item.name,
          amountCents: item.amountCents,
          day: item.day,
          paidWithCardId: item.paidWithCardId,
          isInvestmentMove: item.isInvestmentMove,
        );
        final updated = applyRecurringVersion(
          existing.effectiveVersions,
          incoming,
          from,
        );
        await _writeRecurringVersions(item.id, existing.kind, item.sortOrder, updated);
        await _reconcileOpenMonths(from);
        return item.id;
      });

  Future<int> saveAnnual(AnnualItem item, {MonthKey? applyFrom}) =>
      _db.transaction(() async {
        if (item.id <= 0) {
          final validFrom = applyFrom ?? item.validFrom;
          final id = await _db
              .into(_db.annualItems)
              .insert(
                AnnualItemsCompanion(
                  reportId: await _activeId(),
                  kind: Value(item.kind),
                  name: Value(item.name),
                  monthOfYear: Value(item.monthOfYear),
                  day: Value(item.day),
                  amountCents: Value(item.amountCents),
                  paidWithCardId: Value(item.paidWithCardId),
                  isInvestmentMove: Value(item.isInvestmentMove),
                  validFrom: Value(validFrom?.value),
                  validTo: Value(item.validTo?.value),
                ),
              );
          await _db
              .into(_db.annualVersions)
              .insert(
                AnnualVersionsCompanion.insert(
                  itemId: id,
                  kind: item.kind,
                  name: item.name,
                  monthOfYear: item.monthOfYear,
                  day: Value(item.day),
                  amountCents: item.amountCents,
                  paidWithCardId: Value(item.paidWithCardId),
                  isInvestmentMove: Value(item.isInvestmentMove),
                  validFrom: Value(validFrom?.value),
                  validTo: Value(item.validTo?.value),
                ),
              );
          await _reconcileOpenMonths(applyFrom ?? today);
          return id;
        }

        final existing = (await readAnnual())
            .where((a) => a.id == item.id)
            .first;
        final from =
            applyFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final incoming = AnnualVersion(
          itemId: item.id,
          kind: item.kind,
          name: item.name,
          monthOfYear: item.monthOfYear,
          amountCents: item.amountCents,
          day: item.day,
          paidWithCardId: item.paidWithCardId,
          isInvestmentMove: item.isInvestmentMove,
        );
        final updated = applyAnnualVersion(
          existing.effectiveVersions,
          incoming,
          from,
        );
        await _writeAnnualVersions(item.id, updated);
        await _reconcileOpenMonths(from);
        return item.id;
      });

  Future<int> saveCard(CreditCard card, {MonthKey? applyFrom}) =>
      _db.transaction(() async {
        if (card.id <= 0) {
          final validFrom = applyFrom ?? card.validFrom;
          final id = await _db
              .into(_db.cards)
              .insert(
                CardsCompanion(
                  reportId: await _activeId(),
                  nickname: Value(card.nickname),
                  lastDigits: Value(card.lastDigits),
                  goalCents: Value(card.goalCents),
                  paymentDay: Value(card.paymentDay),
                  validFrom: Value(validFrom?.value),
                  validTo: Value(card.validTo?.value),
                  sortOrder: Value(card.sortOrder),
                ),
              );
          await _db
              .into(_db.cardVersions)
              .insert(
                CardVersionsCompanion.insert(
                  cardId: id,
                  nickname: card.nickname,
                  lastDigits: Value(card.lastDigits),
                  goalCents: card.goalCents,
                  paymentDay: card.paymentDay,
                  validFrom: Value(validFrom?.value),
                  validTo: Value(card.validTo?.value),
                ),
              );
          await _reconcileOpenMonths(applyFrom ?? today);
          return id;
        }

        final existing = (await readCards())
            .where((c) => c.id == card.id)
            .first;
        final from =
            applyFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final incoming = CardVersion(
          cardId: card.id,
          nickname: card.nickname,
          lastDigits: card.lastDigits,
          goalCents: card.goalCents,
          paymentDay: card.paymentDay,
        );
        final updated = applyCardVersion(
          existing.effectiveVersions,
          incoming,
          from,
        );
        await _writeCardVersions(card.id, card.sortOrder, updated);
        await _reconcileOpenMonths(from);
        return card.id;
      });

  /// Encerra a partir de `endFrom` (padrão: primeiro mês aberto >= hoje).
  Future<void> archiveRecurring(RecurringItem item, {MonthKey? endFrom}) =>
      _db.transaction(() async {
        final existing = (await readRecurring())
            .where((r) => r.id == item.id)
            .first;
        final from =
            endFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final updated = endRecurringFrom(existing.effectiveVersions, from);
        if (updated.isEmpty) {
          await (_db.delete(
            _db.recurringVersions,
          )..where((t) => t.itemId.equals(item.id))).go();
          await (_db.update(
            _db.recurringItems,
          )..where((t) => t.id.equals(item.id))).write(
            RecurringItemsCompanion(
              validFrom: Value((existing.validFrom ?? from).value),
              validTo: Value(from.previous.value),
            ),
          );
        } else {
          await _writeRecurringVersions(
            item.id,
            existing.kind,
            existing.sortOrder,
            updated,
          );
        }
        await _reconcileOpenMonths(from);
      });

  Future<void> archiveAnnual(AnnualItem item, {MonthKey? endFrom}) =>
      _db.transaction(() async {
        final existing = (await readAnnual())
            .where((a) => a.id == item.id)
            .first;
        final from =
            endFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final updated = endAnnualFrom(existing.effectiveVersions, from);
        if (updated.isEmpty) {
          await (_db.delete(
            _db.annualVersions,
          )..where((t) => t.itemId.equals(item.id))).go();
          await (_db.update(
            _db.annualItems,
          )..where((t) => t.id.equals(item.id))).write(
            AnnualItemsCompanion(
              validFrom: Value((existing.validFrom ?? from).value),
              validTo: Value(from.previous.value),
            ),
          );
        } else {
          await _writeAnnualVersions(item.id, updated);
        }
        await _reconcileOpenMonths(from);
      });

  Future<void> archiveCard(CreditCard card, {MonthKey? endFrom}) =>
      _db.transaction(() async {
        final existing = (await readCards())
            .where((c) => c.id == card.id)
            .first;
        final from =
            endFrom ??
            defaultApplyFromMonth(today: today, months: await readMonths());
        final updated = endCardFrom(existing.effectiveVersions, from);
        if (updated.isEmpty) {
          await (_db.delete(
            _db.cardVersions,
          )..where((t) => t.cardId.equals(card.id))).go();
          await (_db.update(
            _db.cards,
          )..where((t) => t.id.equals(card.id))).write(
            CardsCompanion(
              validFrom: Value((existing.validFrom ?? from).value),
              validTo: Value(from.previous.value),
            ),
          );
        } else {
          await _writeCardVersions(card.id, existing.sortOrder, updated);
        }
        await _reconcileOpenMonths(from);
      });

  Future<void> _writeRecurringVersions(
    int id,
    FlowKind kind,
    int sortOrder,
    List<RecurringVersion> versions,
  ) async {
    final last = versions.last;
    await (_db.update(
      _db.recurringItems,
    )..where((t) => t.id.equals(id))).write(
      RecurringItemsCompanion(
        kind: Value(kind),
        name: Value(last.name),
        amountCents: Value(last.amountCents),
        day: Value(last.day),
        paidWithCardId: Value(last.paidWithCardId),
        isInvestmentMove: Value(last.isInvestmentMove),
        validFrom: Value(versions.first.validFrom?.value),
        validTo: Value(last.validTo?.value),
        sortOrder: Value(sortOrder),
      ),
    );
    await (_db.delete(
      _db.recurringVersions,
    )..where((t) => t.itemId.equals(id))).go();
    for (final v in versions) {
      await _db
          .into(_db.recurringVersions)
          .insert(
            RecurringVersionsCompanion.insert(
              itemId: id,
              name: v.name,
              amountCents: v.amountCents,
              day: Value(v.day),
              paidWithCardId: Value(v.paidWithCardId),
              isInvestmentMove: Value(v.isInvestmentMove),
              validFrom: Value(v.validFrom?.value),
              validTo: Value(v.validTo?.value),
            ),
          );
    }
  }

  Future<void> _writeAnnualVersions(
    int id,
    List<AnnualVersion> versions,
  ) async {
    final last = versions.last;
    await (_db.update(
      _db.annualItems,
    )..where((t) => t.id.equals(id))).write(
      AnnualItemsCompanion(
        kind: Value(last.kind),
        name: Value(last.name),
        monthOfYear: Value(last.monthOfYear),
        day: Value(last.day),
        amountCents: Value(last.amountCents),
        paidWithCardId: Value(last.paidWithCardId),
        isInvestmentMove: Value(last.isInvestmentMove),
        validFrom: Value(versions.first.validFrom?.value),
        validTo: Value(last.validTo?.value),
      ),
    );
    await (_db.delete(
      _db.annualVersions,
    )..where((t) => t.itemId.equals(id))).go();
    for (final v in versions) {
      await _db
          .into(_db.annualVersions)
          .insert(
            AnnualVersionsCompanion.insert(
              itemId: id,
              kind: v.kind,
              name: v.name,
              monthOfYear: v.monthOfYear,
              day: Value(v.day),
              amountCents: v.amountCents,
              paidWithCardId: Value(v.paidWithCardId),
              isInvestmentMove: Value(v.isInvestmentMove),
              validFrom: Value(v.validFrom?.value),
              validTo: Value(v.validTo?.value),
            ),
          );
    }
  }

  Future<void> _writeCardVersions(
    int id,
    int sortOrder,
    List<CardVersion> versions,
  ) async {
    final last = versions.last;
    await (_db.update(
      _db.cards,
    )..where((t) => t.id.equals(id))).write(
      CardsCompanion(
        nickname: Value(last.nickname),
        lastDigits: Value(last.lastDigits),
        goalCents: Value(last.goalCents),
        paymentDay: Value(last.paymentDay),
        validFrom: Value(versions.first.validFrom?.value),
        validTo: Value(last.validTo?.value),
        sortOrder: Value(sortOrder),
      ),
    );
    await (_db.delete(
      _db.cardVersions,
    )..where((t) => t.cardId.equals(id))).go();
    for (final v in versions) {
      await _db
          .into(_db.cardVersions)
          .insert(
            CardVersionsCompanion.insert(
              cardId: id,
              nickname: v.nickname,
              lastDigits: Value(v.lastDigits),
              goalCents: v.goalCents,
              paymentDay: v.paymentDay,
              validFrom: Value(v.validFrom?.value),
              validTo: Value(v.validTo?.value),
            ),
          );
    }
  }

  Future<Set<String>> _movedOutOriginKeys(MonthKey month) async {
    final rows =
        await (_db.select(_db.monthEntries)..where(
              (t) =>
                  _inActive(t.reportId) &
                  t.referenceMonthKey.equals(month.value) &
                  t.monthKey.equals(month.value).not(),
            ))
            .get();
    return {
      for (final r in rows)
        if (entryFromRow(r).originKey != null) entryFromRow(r).originKey!,
    };
  }

  /// Mudanças no mês base valem a partir de `from`: atualizam os meses
  /// gravados e abertos (`>= from`), só nos lançamentos intocados.
  Future<void> _reconcileOpenMonths(MonthKey from) async {
    final months = await readMonths();
    for (final record in months) {
      if (record.isClosed || record.monthKey.isBefore(from)) continue;
      final plan = reconcileMonth(
        existing: await readEntries(record.monthKey),
        generated: await generateProjection(record.monthKey),
        movedOutOriginKeys: await _movedOutOriginKeys(record.monthKey),
      );
      if (plan.isEmpty) continue;
      final stamp = now;
      for (final e in plan.toInsert) {
        await _insertEntry(e, stamp);
      }
      for (final e in plan.toUpdate) {
        await (_db.update(
          _db.monthEntries,
        )..where((t) => t.id.equals(e.id!))).write(entryToCompanion(e, stamp));
      }
      for (final e in plan.toDelete) {
        await (_db.delete(
          _db.monthEntries,
        )..where((t) => t.id.equals(e.id!))).go();
      }
    }
  }

  // ------------------------------------------------------------ backup (D8)

  /// Lê o relatório ativo inteiro numa transação para gerar o arquivo.
  Future<BackupData> exportBackupData() => _db.transaction(() async {
    final settingsRows = await _settingsQuery().get();
    final entries =
        await (_db.select(_db.monthEntries)
              ..where((t) => _inActive(t.reportId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final moves =
        await (_db.select(_db.investmentMoves)
              ..where((t) => _inActive(t.reportId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return BackupData(
      reportName: (await readActiveReport()).name,
      appVersion: backupAppVersion,
      exportedAt: now,
      settings: {for (final r in settingsRows) r.key: r.value},
      recurringItems: await readRecurring(),
      annualItems: await readAnnual(),
      cards: await readCards(),
      months: await readMonths(),
      entries: entries.map(entryFromRow).toList(),
      investmentMoves: moves.map(moveFromRow).toList(),
    );
  });

  /// Cria um relatório novo com o conteúdo de `data`, sem tocar nos outros e
  /// sem torná-lo ativo. Os itens ganham ids novos. Devolve o id do relatório.
  Future<int> createReport(String name, BackupData data) =>
      _db.transaction(() async {
        final reportId = await _db
            .into(_db.reports)
            .insert(
              ReportsCompanion.insert(
                name: uniqueReportName(
                  name,
                  (await readReports()).map((r) => r.name),
                ),
              ),
            );
        final settings = {
          _kFirstMonth: '${today.value}',
          ...data.settings,
          _kInstalledAt: now.toIso8601String(),
          _kOnboardingCompleted: 'true',
        };
        for (final MapEntry(:key, :value) in settings.entries) {
          await _db
              .into(_db.settingsEntries)
              .insert(
                SettingsEntriesCompanion.insert(
                  reportId: reportId,
                  key: key,
                  value: value,
                ),
              );
        }

        final ids = await _insertBase(reportId, data);
        final stamp = now;
        for (final m in data.months) {
          await _db
              .into(_db.months)
              .insert(
                MonthsCompanion.insert(
                  reportId: reportId,
                  monthKey: m.monthKey.value,
                  generatedAt: m.generatedAt ?? stamp,
                  closedAt: Value(m.closedAt),
                  investmentDeltaCents: Value(m.investmentDeltaCents),
                  closingBalanceCents: Value(m.closingBalanceCents),
                ),
              );
        }
        for (final e in data.entries) {
          await _db
              .into(_db.monthEntries)
              .insert(
                entryToCompanion(e, stamp).copyWith(
                  reportId: Value(reportId),
                  sourceId: Value(ids[(e.source, e.sourceId)]),
                  paidWithCardId: Value(
                    ids[(EntrySource.card, e.paidWithCardId)],
                  ),
                ),
              );
        }
        for (final mv in data.investmentMoves) {
          await _db
              .into(_db.investmentMoves)
              .insert(
                InvestmentMovesCompanion.insert(
                  reportId: reportId,
                  monthKey: mv.monthKey.value,
                  day: mv.day,
                  amountCents: mv.amountCents,
                  note: Value(mv.note),
                ),
              );
        }
        return reportId;
      });

  /// Grava cartões, itens fixos e anuais. Devolve id do arquivo → id no banco.
  Future<Map<(EntrySource, int?), int>> _insertBase(
    int reportId,
    BackupData data,
  ) async {
    final ids = <(EntrySource, int?), int>{};

    for (final c in data.cards) {
      final id = await _db
          .into(_db.cards)
          .insert(
            CardsCompanion.insert(
              reportId: reportId,
              nickname: c.nickname,
              goalCents: c.goalCents,
              paymentDay: c.paymentDay,
              sortOrder: Value(c.sortOrder),
            ),
          );
      ids[(EntrySource.card, c.id)] = id;
      await _writeCardVersions(id, c.sortOrder, c.effectiveVersions);
    }
    // Fatura de um cartão que já saiu da lista: reserva um id só para ela,
    // para as despesas pagas nesse cartão continuarem ligadas à fatura.
    for (final e in data.entries) {
      final key = (EntrySource.card, e.sourceId);
      if (e.source != EntrySource.card || ids.containsKey(key)) continue;
      ids[key] = await _db
          .into(_db.cards)
          .insert(
            CardsCompanion.insert(
              reportId: reportId,
              nickname: e.name,
              goalCents: 0,
              paymentDay: 1,
            ),
          );
      await (_db.delete(_db.cards)..where((t) => t.id.equals(ids[key]!))).go();
    }

    int? card(int? id) => ids[(EntrySource.card, id)];

    for (final r in data.recurringItems) {
      final id = await _db
          .into(_db.recurringItems)
          .insert(
            RecurringItemsCompanion.insert(
              reportId: reportId,
              kind: r.kind,
              name: r.name,
              amountCents: r.amountCents,
              sortOrder: Value(r.sortOrder),
            ),
          );
      ids[(EntrySource.recurring, r.id)] = id;
      await _writeRecurringVersions(id, r.kind, r.sortOrder, [
        for (final v in r.effectiveVersions)
          v.copyWith(paidWithCardId: () => card(v.paidWithCardId)),
      ]);
    }

    for (final a in data.annualItems) {
      final id = await _db
          .into(_db.annualItems)
          .insert(
            AnnualItemsCompanion.insert(
              reportId: reportId,
              kind: a.kind,
              name: a.name,
              monthOfYear: a.monthOfYear,
              amountCents: a.amountCents,
            ),
          );
      ids[(EntrySource.annual, a.id)] = id;
      await _writeAnnualVersions(id, [
        for (final v in a.effectiveVersions)
          v.copyWith(paidWithCardId: () => card(v.paidWithCardId)),
      ]);
    }
    return ids;
  }
}
