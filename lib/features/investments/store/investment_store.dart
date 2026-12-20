import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../core/month/month_key.dart';
import '../../../data/repositories/finance_data_source.dart';
import '../../../data/selic/selic_client.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/base_totals.dart';
import '../../../domain/rules/investment_balance.dart';
import '../../../domain/rules/investment_projection.dart';
import '../../settings/store/base_store.dart';

/// Valor investido (calculado), rendimentos/prejuízos registrados pela IA e
/// simulação local da projeção (100% leitura nos dados persistidos).
class InvestmentStore {
  InvestmentStore({
    required this.dataSource,
    required this.base,
    required this.fetchSelic,
  });

  FinanceDataSource dataSource;
  final BaseStore base;
  final SelicFetcher fetchSelic;

  final _doneEntries = signal<List<MonthEntry>>(const []);
  final _moves = signal<List<InvestmentMove>>(const []);
  final _updatingSelic = signal<bool>(false);
  final _simulatedRateBps = signal<int?>(null);

  late final ReadonlySignal<List<MonthEntry>> doneEntries =
      _doneEntries.readonly();
  late final ReadonlySignal<List<InvestmentMove>> moves = _moves.readonly();
  late final ReadonlySignal<bool> updatingSelic = _updatingSelic.readonly();
  late final ReadonlySignal<int?> simulatedRateBps =
      _simulatedRateBps.readonly();

  final _subs = <StreamSubscription<Object?>>[];
  var _isDisposed = false;

  late final effectiveAnnualRateBps = computed(
    () => _simulatedRateBps.value ?? base.settings.value.annualRateBps,
  );

  late final ledger = computed(
    () => InvestmentLedger(
      settings: base.settings.value,
      entries: _doneEntries.value,
      moves: _moves.value,
    ),
  );

  /// Quanto se projeta investir por mês: "Sobra para investir" do Mês base.
  late final monthlyCents = computed(() {
    final left = base.totals.value.forecastBalanceCents;
    return left > 0 ? left : 0;
  });

  /// Sobra mensal positiva do Mês base em `month` (respeitando vigências).
  int monthlySurplusFor(MonthKey month) {
    final left = baseTotals(
      month: month,
      recurring: base.recurring.value,
      cards: base.cards.value,
    ).forecastBalanceCents;
    return left > 0 ? left : 0;
  }

  /// Saldo realizado (passado/atual) ou estimado (futuro com base na sobra do Mês base).
  InvestmentMonthSnapshot snapshotAt(MonthKey month) => investmentSnapshotAt(
    ledger: ledger.value,
    month: month,
    today: dataSource.today,
    monthlySurplusFor: monthlySurplusFor,
  );

  /// Projeção a partir do valor investido (real ou estimado) no mês.
  List<ProjectionPoint> projectionFrom(MonthKey month) => projectInvestment(
    balanceCents: snapshotAt(month).balanceCents,
    monthlyCents: monthlySurplusFor(month),
    annualRateBps: effectiveAnnualRateBps.value,
  );

  void startListening() {
    if (_isDisposed || _subs.isNotEmpty) return;
    _subs
      ..add(
        dataSource.watchDoneEntries().listen((v) {
          if (!_isDisposed) _doneEntries.value = v;
        }),
      )
      ..add(
        dataSource.watchMoves().listen((v) {
          if (!_isDisposed) _moves.value = v;
        }),
      );
  }

  void rebind(FinanceDataSource nextSource) {
    if (_isDisposed || identical(dataSource, nextSource)) return;
    dataSource = nextSource;
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
    _doneEntries.value = const [];
    _moves.value = const [];
    startListening();
  }

  /// Altera apenas a taxa simulada em tela (para gravação definitiva, peça à IA).
  void simulateAnnualRate(int bps) {
    if (_isDisposed) return;
    _simulatedRateBps.value = bps;
  }

  void clearSimulation() {
    if (_isDisposed) return;
    _simulatedRateBps.value = null;
  }

  /// Consulta a Selic oficial do BCB apenas para pré-visualizar a projeção.
  Future<void> updateSelicPreview() async {
    if (_isDisposed || _updatingSelic.value) return;
    _updatingSelic.value = true;
    try {
      final rate = await fetchSelic();
      if (_isDisposed) return;
      _simulatedRateBps.value = rate;
      base.showNotice(
        'Simulação atualizada com Selic de ${formatRate(rate)} ao ano. '
        'Para salvar na nuvem, peça à sua IA.',
      );
    } on Exception {
      if (_isDisposed) return;
      base.showNotice(
        'Não foi possível consultar a Selic agora. Confira a internet e tente novamente.',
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
