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
    required this._repository,
    required this._base,
    required this._fetchSelic,
  });

  final FinanceRepository _repository;
  final BaseStore _base;
  final SelicFetcher _fetchSelic;

  final _doneEntries = signal<List<MonthEntry>>(const []);
  final _moves = signal<List<InvestmentMove>>(const []);
  final _updatingSelic = signal<bool>(false);

  late final ReadonlySignal<List<MonthEntry>> doneEntries =
      _doneEntries.readonly();
  late final ReadonlySignal<List<InvestmentMove>> moves = _moves.readonly();
  late final ReadonlySignal<bool> updatingSelic = _updatingSelic.readonly();

  final _subs = <StreamSubscription<Object?>>[];
  var _isDisposed = false;

  late final ledger = computed(
    () => InvestmentLedger(
      settings: _base.settings.value,
      entries: _doneEntries.value,
      moves: _moves.value,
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
    if (_isDisposed || _subs.isNotEmpty) return;
    _subs
      ..add(
        _repository.watchDoneEntries().listen((v) {
          if (!_isDisposed) _doneEntries.value = v;
        }),
      )
      ..add(
        _repository.watchMoves().listen((v) {
          if (!_isDisposed) _moves.value = v;
        }),
      );
  }

  /// Rendimento (positivo) ou prejuízo (negativo).
  Future<void> addMove(
    MonthKey month,
    int amountCents, {
    String? note,
  }) => _repository.addMove(month, amountCents, note: note);

  Future<void> deleteMove(InvestmentMove move) => _repository.deleteMove(move);

  Future<void> setAnnualRate(int bps) => _repository.setAnnualRate(bps);

  /// Busca a Selic na internet. Se falhar, a última taxa continua valendo.
  Future<void> updateSelic() async {
    if (_isDisposed || _updatingSelic.value) return;
    _updatingSelic.value = true;
    try {
      final rate = await _fetchSelic();
      await _repository.setAnnualRate(rate, selicUpdatedAt: _repository.now);
      if (_isDisposed) return;
      _base.showNotice('Selic atualizada: ${formatRate(rate)} ao ano.');
    } on Exception {
      if (_isDisposed) return;
      _base.showNotice(
        'Não foi possível buscar a Selic. Confira a internet e tente de novo. '
        'A última taxa foi mantida.',
      );
    } finally {
      if (!_isDisposed) _updatingSelic.value = false;
    }
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
  }
}
