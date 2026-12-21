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

/// Valor investido informado à IA, seu histórico e a projeção, com simulação
/// local da taxa (100% leitura nos dados persistidos).
class InvestmentStore {
  InvestmentStore({
    required this.dataSource,
    required this.base,
    required this.fetchSelic,
  });

  FinanceDataSource dataSource;
  final BaseStore base;
  final SelicFetcher fetchSelic;

  final _snapshots = signal<List<InvestmentSnapshot>>(const []);
  final _updatingSelic = signal<bool>(false);
  final _simulatedRateBps = signal<int?>(null);

  late final ReadonlySignal<bool> updatingSelic = _updatingSelic.readonly();
  late final ReadonlySignal<int?> simulatedRateBps =
      _simulatedRateBps.readonly();

  final _subs = <StreamSubscription<Object?>>[];
  var _isDisposed = false;

  late final effectiveAnnualRateBps = computed(
    () => _simulatedRateBps.value ?? base.settings.value.annualRateBps,
  );

  /// Último valor informado em cada mês, do mais antigo ao atual.
  late final history = computed(
    () => effectiveInvestmentSnapshots(base.settings.value, _snapshots.value)
        .where((s) => !s.monthKey.isAfter(dataSource.today))
        .toList(),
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

  /// O valor realmente investido em `month`: o último informado até lá. No
  /// futuro continua sendo o de hoje. `null` se nada foi informado.
  InvestmentSnapshot? investedIn(MonthKey month) =>
      investedAt(history.value, month);

  /// A projeção do valor investido num mês futuro; `null` até o mês de hoje.
  InvestedValueProjection? projectedIn(MonthKey month) =>
      month.isAfter(dataSource.today)
      ? projectInvestedValue(
          currentCents: investedIn(month)?.totalCents ?? 0,
          month: month,
          today: dataSource.today,
          monthlySurplusFor: monthlySurplusFor,
        )
      : null;

  /// De onde a projeção de anos parte: o valor investido ou, num mês futuro,
  /// o projetado para ele.
  int startingCentsFor(MonthKey month) =>
      projectedIn(month)?.projectedCents ?? investedIn(month)?.totalCents ?? 0;

  /// Projeção de patrimônio a partir de `month`.
  List<ProjectionPoint> projectionFrom(MonthKey month) => projectInvestment(
    balanceCents: startingCentsFor(month),
    monthlyCents: monthlySurplusFor(month),
    annualRateBps: effectiveAnnualRateBps.value,
  );

  void startListening() {
    if (_isDisposed || _subs.isNotEmpty) return;
    _subs.add(
      dataSource.watchInvestmentSnapshots().listen((v) {
        if (!_isDisposed) _snapshots.value = v;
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
    _snapshots.value = const [];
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
