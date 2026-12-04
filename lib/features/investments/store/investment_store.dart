import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_repository.dart';
import '../../../data/selic/selic_client.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/investment_balance.dart';
import '../../../domain/rules/investment_projection.dart';
import '../../settings/store/base_store.dart';

/// O valor investido (sempre calculado), rendimentos, prejuízos e a taxa da
/// projeção.
class InvestmentStore {
  InvestmentStore({
    required FinanceRepository repository,
    required BaseStore base,
    required SelicFetcher fetchSelic,
  }) : _repository = repository,
       _base = base,
       _fetchSelic = fetchSelic;

  final FinanceRepository _repository;
  final BaseStore _base;
  final SelicFetcher _fetchSelic;

  final doneEntries = Signal<List<MonthEntry>>(const []);
  final moves = Signal<List<InvestmentMove>>(const []);
  final updatingSelic = Signal<bool>(false);

  final _subs = <StreamSubscription<Object?>>[];

  late final ledger = computed(
    () => InvestmentLedger(
      settings: _base.settings.value,
      entries: doneEntries.value,
      moves: moves.value,
    ),
  );

  /// Quanto se investe por mês: a "Sobra para investir" do Mês base, calculada.
  /// Sem sobra, a projeção só aplica a taxa.
  late final monthlyCents = computed(() {
    final left = _base.totals.value.forecastBalanceCents;
    return left > 0 ? left : 0;
  });

  /// Projeção a partir do valor investido no mês.
  List<ProjectionPoint> projectionFrom(MonthKey month) => projectInvestment(
    balanceCents: ledger.value.balanceAtEndOf(month),
    monthlyCents: monthlyCents.value,
    annualRateBps: _base.settings.value.annualRateBps,
  );

  void startListening() {
    if (_subs.isNotEmpty) return;
    _subs
      ..add(_repository.watchDoneEntries().listen((v) => doneEntries.value = v))
      ..add(_repository.watchMoves().listen((v) => moves.value = v));
  }

  /// Rendimento (positivo) ou prejuízo (negativo).
  Future<void> addMove(
    MonthKey month,
    int day,
    int amountCents, {
    String? note,
  }) => _repository.addMove(month, day, amountCents, note: note);

  Future<void> deleteMove(InvestmentMove move) => _repository.deleteMove(move);

  Future<void> setAnnualRate(int bps) => _repository.setAnnualRate(bps);

  /// Busca a Selic na internet. Se falhar, a última taxa continua valendo.
  Future<void> updateSelic() async {
    if (updatingSelic.value) return;
    updatingSelic.value = true;
    try {
      final rate = await _fetchSelic();
      await _repository.setAnnualRate(rate, selicUpdatedAt: _repository.now);
      _base.notice.value = 'Selic atualizada: ${formatRate(rate)} ao ano.';
    } on Exception {
      _base.notice.value =
          'Não foi possível buscar a Selic. Confira a internet e tente de novo. '
          'A última taxa foi mantida.';
    } finally {
      updatingSelic.value = false;
    }
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
