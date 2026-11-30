import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_balance.dart';
import '../../settings/store/base_store.dart';

/// Saldo único "Investimento": meses gravados, rendimentos e extrato.
class InvestmentStore {
  InvestmentStore({
    required FinanceRepository repository,
    required BaseStore base,
  }) : _repository = repository,
       _base = base;

  final FinanceRepository _repository;
  final BaseStore _base;

  final months = Signal<List<MonthRecord>>(const []);
  final moves = Signal<List<InvestmentMove>>(const []);

  final _subs = <StreamSubscription<Object?>>[];

  late final ledger = computed(
    () => InvestmentLedger(
      settings: _base.settings.value,
      months: months.value,
      moves: moves.value,
    ),
  );

  late final currentBalance = computed(() => ledger.value.currentBalanceCents);

  late final statement = computed(
    () => ledger.value.statement.reversed.toList(),
  );

  MonthRecord? recordOf(MonthKey month) =>
      months.value.where((m) => m.monthKey == month).firstOrNull;

  void startListening() {
    if (_subs.isNotEmpty) return;
    _subs
      ..add(_repository.watchMonths().listen((v) => months.value = v))
      ..add(_repository.watchMoves().listen((v) => moves.value = v));
  }

  Future<void> addYield(
    MonthKey month,
    int day,
    int amountCents, {
    String? note,
  }) async {
    final reopened = await _repository.addYield(
      month,
      day,
      amountCents,
      note: note,
    );
    if (reopened.isNotEmpty) _base.notice.value = reopenedNotice(reopened);
  }

  Future<void> deleteYield(InvestmentMove move) async {
    final reopened = await _repository.deleteYield(move);
    if (reopened.isNotEmpty) _base.notice.value = reopenedNotice(reopened);
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
