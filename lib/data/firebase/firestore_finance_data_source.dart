import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../core/month/month_key.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/models.dart';
import '../repositories/finance_data_source.dart';

/// Fonte de dados real em tempo real lendo o Cloud Firestore (`snapshots()`).
/// 100% somente leitura nos dados financeiros (enforced também em `firestore.rules`).
class FirestoreFinanceDataSource implements FinanceDataSource {
  FirestoreFinanceDataSource({
    required this.uid,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    MonthKey Function()? today,
    DateTime Function()? now,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'southamerica-east1'),
       _today = today ?? MonthKey.current,
       _now = now ?? DateTime.now {
    _startReportTracking();
  }

  final String uid;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;
  final MonthKey Function() _today;
  final DateTime Function() _now;

  final _activeRemoteIdCtrl = StreamController<String>.broadcast();
  final _reportsCtrl = StreamController<List<Report>>.broadcast();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _reportsSub;

  var _activeRemoteId = 'default';
  var _remoteReports = <({String remoteId, String name})>[];
  final _idMap = <String, int>{'default': 1};
  var _nextIntId = 2;

  @override
  MonthKey get today => _today();

  @override
  DateTime get now => _now();

  int _intIdFor(String remoteId) =>
      _idMap.putIfAbsent(remoteId, () => _nextIntId++);

  String _remoteIdFor(int intId) {
    for (final entry in _idMap.entries) {
      if (entry.value == intId) return entry.key;
    }
    return 'default';
  }

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _reportDoc([String? reportId]) =>
      _userDoc.collection('reports').doc(reportId ?? _activeRemoteId);

  void _startReportTracking() {
    _userSub = _userDoc.snapshots().listen((snap) {
      final data = snap.data();
      final nextId = data?['activeReportId'];
      if (nextId is String &&
          nextId.isNotEmpty &&
          nextId != _activeRemoteId &&
          !_activeRemoteIdCtrl.isClosed) {
        _activeRemoteId = nextId;
        _activeRemoteIdCtrl.add(_activeRemoteId);
        _emitReports();
      }
    });

    _reportsSub = _userDoc.collection('reports').snapshots().listen((snap) {
      _remoteReports = [
        for (final doc in snap.docs)
          (
            remoteId: doc.id,
            name: (doc.data()['name'] as String?) ?? doc.id,
          ),
      ];
      _emitReports();
    });
  }

  void _emitReports() {
    if (_reportsCtrl.isClosed) return;
    if (_remoteReports.isEmpty) {
      _reportsCtrl.add([
        Report(
          id: _intIdFor(_activeRemoteId),
          name: defaultReportName,
          isActive: true,
          remoteId: _activeRemoteId,
        ),
      ]);
      return;
    }
    _reportsCtrl.add([
      for (final r in _remoteReports)
        Report(
          id: _intIdFor(r.remoteId),
          name: r.name,
          isActive: r.remoteId == _activeRemoteId,
          remoteId: r.remoteId,
        ),
    ]);
  }

  Stream<T> _switchByActiveReport<T>(Stream<T> Function(String reportId) build) {
    final controller = StreamController<T>.broadcast();
    StreamSubscription<T>? innerSub;
    StreamSubscription<String>? reportSub;

    void attach(String reportId) {
      unawaited(innerSub?.cancel());
      innerSub = build(reportId).listen(
        (v) {
          if (!controller.isClosed) controller.add(v);
        },
        onError: (Object err, StackTrace st) {
          if (!controller.isClosed) controller.addError(err, st);
        },
      );
    }

    controller.onListen = () {
      attach(_activeRemoteId);
      reportSub = _activeRemoteIdCtrl.stream.listen(attach);
    };
    controller.onCancel = () {
      unawaited(innerSub?.cancel());
      unawaited(reportSub?.cancel());
      unawaited(controller.close());
    };
    return controller.stream;
  }

  @override
  Stream<List<Report>> watchReports() async* {
    if (_remoteReports.isEmpty) {
      yield [
        Report(
          id: _intIdFor(_activeRemoteId),
          name: defaultReportName,
          isActive: true,
          remoteId: _activeRemoteId,
        ),
      ];
    }
    yield* _reportsCtrl.stream;
  }

  @override
  Stream<AppSettings> watchSettings() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('settings')
        .doc('main')
        .snapshots()
        .map((snap) => _mapSettings(snap.data())),
  );

  @override
  Stream<List<CreditCard>> watchCards() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('cards')
        .orderBy('sortOrder')
        .snapshots()
        .map((s) => s.docs.map((d) => _mapCard(d.id, d.data())).toList()),
  );

  @override
  Stream<List<RecurringItem>> watchRecurring() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('recurring')
        .orderBy('sortOrder')
        .snapshots()
        .map((s) => s.docs.map((d) => _mapRecurring(d.id, d.data())).toList()),
  );

  @override
  Stream<List<AnnualItem>> watchAnnual() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('annual')
        .snapshots()
        .map((s) => s.docs.map((d) => _mapAnnual(d.id, d.data())).toList()),
  );

  @override
  Stream<List<MonthKey>> watchMonths() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId).collection('months').snapshots().map((
      snap,
    ) {
      final list = <MonthKey>[];
      for (final d in snap.docs) {
        final raw = int.tryParse(d.id);
        if (raw != null && raw >= 200001 && raw <= 210012) {
          list.add(MonthKey.fromInt(raw));
        }
      }
      list.sort();
      return list;
    }),
  );

  @override
  Stream<List<MonthEntry>> watchEntries(MonthKey month) =>
      _switchByActiveReport(
        (reportId) => _reportDoc(reportId)
            .collection('months')
            .doc('${month.value}')
            .collection('entries')
            .snapshots()
            .map((s) => s.docs.map((d) => _mapEntry(d.id, d.data())).toList()),
      );

  @override
  Stream<List<MonthEntry>> watchDoneEntries() => _switchByActiveReport((
    reportId,
  ) {
    final monthsCol = _reportDoc(reportId).collection('months');
    return monthsCol.snapshots().asyncMap((monthsSnap) async {
      final result = <MonthEntry>[];
      for (final mDoc in monthsSnap.docs) {
        final entriesSnap = await mDoc.reference
            .collection('entries')
            .where('status', isEqualTo: 'done')
            .get();
        for (final eDoc in entriesSnap.docs) {
          result.add(_mapEntry(eDoc.id, eDoc.data()));
        }
      }
      return result;
    });
  });

  @override
  Stream<List<InvestmentMove>> watchMoves() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('investmentMoves')
        .snapshots()
        .map((s) => s.docs.map((d) => _mapMove(d.id, d.data())).toList()),
  );

  @override
  Stream<List<AiInsight>> watchInsights() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('insights')
        .where('dismissed', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => _mapInsight(d.id, d.data())).toList()),
  );

  @override
  Stream<List<AiMutation>> watchMutations() => _switchByActiveReport(
    (reportId) => _reportDoc(reportId)
        .collection('mutations')
        .orderBy('seq', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => _mapMutation(d.id, d.data())).toList()),
  );

  @override
  Stream<UiPreferences> watchUiPreferences() => _userDoc
      .collection('preferences')
      .doc('ui')
      .snapshots()
      .map((s) => UiPreferences.fromMap(s.data()));

  @override
  Future<void> selectReport(int reportId) async {
    final next = _remoteIdFor(reportId);
    if (next == _activeRemoteId) return;
    _activeRemoteId = next;
    if (!_activeRemoteIdCtrl.isClosed) {
      _activeRemoteIdCtrl.add(next);
    }
    _emitReports();
  }

  @override
  Future<void> saveUiPreferences(UiPreferences prefs) => _userDoc
      .collection('preferences')
      .doc('ui')
      .set(prefs.toFirestoreMap(FieldValue.serverTimestamp()));

  @override
  Future<List<AiMutation>> undoMutation(String mutationId) async {
    final callable = _functions.httpsCallable('undoMutation');
    final resp = await callable.call<Map<String, dynamic>>({
      'reportId': _activeRemoteId,
      'mutationId': mutationId,
    });
    final rawList = resp.data['undone'];
    if (rawList is! List) return const [];
    return [
      for (final item in rawList)
        if (item is Map)
          _mapMutation(
            '${item['id'] ?? ''}',
            Map<String, dynamic>.from(item),
          ),
    ];
  }

  AppSettings _mapSettings(Map<String, dynamic>? d) {
    if (d == null) return AppSettings(firstMonth: today);
    final firstInt = (d['firstMonth'] as num?)?.toInt();
    return AppSettings(
      firstMonth: firstInt != null ? MonthKey.fromInt(firstInt) : today,
      initialInvestmentCents:
          (d['initialInvestmentCents'] as num?)?.toInt() ?? 0,
      annualRateBps:
          (d['annualRateBps'] as num?)?.toInt() ?? defaultAnnualRateBps,
      selicUpdatedAt: _parseDateTime(d['selicUpdatedAt']),
      onboardingCompleted: d['onboardingState'] == 'completed',
    );
  }

  CreditCard _mapCard(String remoteId, Map<String, dynamic> d) {
    final intId = _intIdFor('card:$remoteId');
    final rawVersions = (d['versions'] as List?) ?? const [];
    final versions = [
      for (final raw in rawVersions)
        if (raw is Map)
          CardVersion(
            cardId: intId,
            nickname: '${raw['nickname'] ?? ''}',
            lastDigits: raw['lastDigits'] as String?,
            goalCents: (raw['goalCents'] as num?)?.toInt() ?? 0,
            validFrom: _parseMonth(raw['validFrom']),
            validTo: _parseMonth(raw['validTo']),
          ),
    ];
    return CreditCard(
      id: intId,
      nickname: '${d['nickname'] ?? ''}',
      lastDigits: d['lastDigits'] as String?,
      goalCents: (d['goalCents'] as num?)?.toInt() ?? 0,
      validFrom: _parseMonth(d['validFrom']),
      validTo: _parseMonth(d['validTo']),
      sortOrder: (d['sortOrder'] as num?)?.toInt() ?? 0,
      versions: versions,
    );
  }

  RecurringItem _mapRecurring(String remoteId, Map<String, dynamic> d) {
    final intId = _intIdFor('rec:$remoteId');
    final kind = d['kind'] == 'income' ? FlowKind.income : FlowKind.expense;
    final rawVersions = (d['versions'] as List?) ?? const [];
    final versions = [
      for (final raw in rawVersions)
        if (raw is Map)
          RecurringVersion(
            itemId: intId,
            name: '${raw['name'] ?? ''}',
            amountCents: (raw['amountCents'] as num?)?.toInt() ?? 0,
            isInvestmentMove: raw['isInvestmentMove'] == true,
            category: raw['category'] as String?,
            validFrom: _parseMonth(raw['validFrom']),
            validTo: _parseMonth(raw['validTo']),
          ),
    ];
    return RecurringItem(
      id: intId,
      kind: kind,
      name: '${d['name'] ?? ''}',
      amountCents: (d['amountCents'] as num?)?.toInt() ?? 0,
      isInvestmentMove: d['isInvestmentMove'] == true,
      category: d['category'] as String?,
      validFrom: _parseMonth(d['validFrom']),
      validTo: _parseMonth(d['validTo']),
      sortOrder: (d['sortOrder'] as num?)?.toInt() ?? 0,
      versions: versions,
    );
  }

  AnnualItem _mapAnnual(String remoteId, Map<String, dynamic> d) {
    final intId = _intIdFor('ann:$remoteId');
    final kind = d['kind'] == 'income' ? FlowKind.income : FlowKind.expense;
    final rawVersions = (d['versions'] as List?) ?? const [];
    final versions = [
      for (final raw in rawVersions)
        if (raw is Map)
          AnnualVersion(
            itemId: intId,
            kind: raw['kind'] == 'income' ? FlowKind.income : FlowKind.expense,
            name: '${raw['name'] ?? ''}',
            monthOfYear: (raw['monthOfYear'] as num?)?.toInt() ?? 1,
            amountCents: (raw['amountCents'] as num?)?.toInt() ?? 0,
            isInvestmentMove: raw['isInvestmentMove'] == true,
            validFrom: _parseMonth(raw['validFrom']),
            validTo: _parseMonth(raw['validTo']),
          ),
    ];
    return AnnualItem(
      id: intId,
      kind: kind,
      name: '${d['name'] ?? ''}',
      monthOfYear: (d['monthOfYear'] as num?)?.toInt() ?? 1,
      amountCents: (d['amountCents'] as num?)?.toInt() ?? 0,
      isInvestmentMove: d['isInvestmentMove'] == true,
      validFrom: _parseMonth(d['validFrom']),
      validTo: _parseMonth(d['validTo']),
      versions: versions,
    );
  }

  MonthEntry _mapEntry(String remoteId, Map<String, dynamic> d) {
    final kind = switch (d['kind']) {
      'income' => EntryKind.income,
      'card' => EntryKind.card,
      _ => EntryKind.expense,
    };
    final source = switch (d['source']) {
      'recurring' => EntrySource.recurring,
      'annual' => EntrySource.annual,
      'card' => EntrySource.card,
      'adjustment' => EntrySource.adjustment,
      _ => EntrySource.oneOff,
    };
    final status = switch (d['status']) {
      'done' => EntryStatus.done,
      'skipped' => EntryStatus.skipped,
      _ => EntryStatus.pending,
    };
    final rawSourceId = d['sourceId'] as String?;
    final prefix = switch (source) {
      EntrySource.card => 'card:',
      EntrySource.recurring => 'rec:',
      EntrySource.annual => 'ann:',
      _ => '',
    };
    return MonthEntry(
      id: _intIdFor('entry:$remoteId'),
      monthKey: _parseMonth(d['monthKey']) ?? today,
      referenceMonthKey: _parseMonth(d['referenceMonthKey']),
      kind: kind,
      source: source,
      sourceId: rawSourceId != null ? _intIdFor('$prefix$rawSourceId') : null,
      name: '${d['name'] ?? ''}',
      baseCents: (d['baseCents'] as num?)?.toInt() ?? 0,
      plannedCents: (d['plannedCents'] as num?)?.toInt() ?? 0,
      actualCents: (d['actualCents'] as num?)?.toInt(),
      goalCents: (d['goalCents'] as num?)?.toInt(),
      isInvestmentMove: d['isInvestmentMove'] == true,
      status: status,
      note: d['note'] as String?,
      category: d['category'] as String?,
      categoryTotals: _parseCategoryTotals(d['categoryTotals']),
    );
  }

  Map<String, int> _parseCategoryTotals(Object? raw) {
    if (raw is! Map) return const {};
    final out = <String, int>{};
    for (final entry in raw.entries) {
      final key = '${entry.key}'.trim();
      final val = entry.value;
      if (key.isNotEmpty && val is num && val > 0) {
        out[key] = val.toInt();
      }
    }
    return Map.unmodifiable(out);
  }

  InvestmentMove _mapMove(String remoteId, Map<String, dynamic> d) =>
      InvestmentMove(
        id: _intIdFor('move:$remoteId'),
        monthKey: _parseMonth(d['monthKey']) ?? today,
        amountCents: (d['amountCents'] as num?)?.toInt() ?? 0,
        note: d['note'] as String?,
      );

  AiInsight _mapInsight(String id, Map<String, dynamic> d) => AiInsight(
    id: id,
    title: '${d['title'] ?? ''}',
    body: '${d['body'] ?? ''}',
    severity: switch (d['severity']) {
      'warning' => InsightSeverity.warning,
      'positive' => InsightSeverity.positive,
      _ => InsightSeverity.info,
    },
    monthKey: _parseMonth(d['monthKey']),
    createdAt: _parseDateTime(d['createdAt']) ?? now,
    dismissed: d['dismissed'] == true,
  );

  AiMutation _mapMutation(String id, Map<String, dynamic> d) => AiMutation(
    id: id,
    seq: (d['seq'] as num?)?.toInt() ?? 0,
    createdAt: _parseDateTime(d['createdAt']) ?? now,
    toolName: '${d['toolName'] ?? ''}',
    clientName: '${d['clientName'] ?? 'IA'}',
    summary: '${d['summary'] ?? ''}',
    entityKey: '${d['entityKey'] ?? ''}',
    dependsOnEntities: [
      for (final dep in (d['dependsOnEntities'] as List?) ?? const []) '$dep',
    ],
    status: d['status'] == 'undone'
        ? MutationStatus.undone
        : MutationStatus.applied,
    undoneAt: _parseDateTime(d['undoneAt']),
    undoneByRootId: d['undoneByRootId'] as String?,
  );

  MonthKey? _parseMonth(Object? raw) {
    if (raw is num) return MonthKey.fromInt(raw.toInt());
    if (raw is String) {
      final parsed = int.tryParse(raw.replaceFirst('-', ''));
      return parsed == null ? null : MonthKey.fromInt(parsed);
    }
    return null;
  }

  DateTime? _parseDateTime(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  @override
  void dispose() {
    unawaited(_userSub?.cancel());
    unawaited(_reportsSub?.cancel());
    unawaited(_activeRemoteIdCtrl.close());
    unawaited(_reportsCtrl.close());
  }
}
