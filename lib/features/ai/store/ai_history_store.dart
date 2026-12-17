import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/ai_models.dart';
import '../../../domain/rules/undo_cascade.dart';
import '../../settings/store/base_store.dart';

/// Histórico de mutações da IA, insights publicados no Firestore e Undo em cascata.
class AiHistoryStore {
  AiHistoryStore({
    required this.dataSource,
    required this.base,
  });

  FinanceDataSource dataSource;
  final BaseStore base;

  final _mutations = signal<List<AiMutation>>(const []);
  final _insights = signal<List<AiInsight>>(const []);
  final _undoingId = signal<String?>(null);

  late final ReadonlySignal<List<AiMutation>> mutations = _mutations.readonly();
  late final ReadonlySignal<List<AiInsight>> insights = _insights.readonly();
  late final ReadonlySignal<String?> undoingId = _undoingId.readonly();

  late final appliedMutations = computed(
    () => _mutations.value.where((m) => m.isApplied).toList(),
  );

  late final visibleInsights = computed(
    () => _insights.value.where((i) => !i.dismissed).toList(),
  );

  final _subs = <StreamSubscription<Object?>>[];
  var _isDisposed = false;

  void startListening() {
    if (_isDisposed || _subs.isNotEmpty) return;
    _subs
      ..add(
        dataSource.watchMutations().listen((list) {
          if (!_isDisposed) _mutations.value = list;
        }),
      )
      ..add(
        dataSource.watchInsights().listen((list) {
          if (!_isDisposed) _insights.value = list;
        }),
      );
  }

  void rebind(FinanceDataSource nextSource) {
    if (_isDisposed || identical(dataSource, nextSource)) return;
    dataSource = nextSource;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
    _mutations.value = const [];
    _insights.value = const [];
    startListening();
  }

  /// Calcula a lista exata (em ordem reversa de `seq`) que será desfeita ao
  /// reverter `mutationId`.
  List<AiMutation> previewUndoCascade(String mutationId) =>
      computeUndoCascade(_mutations.value, mutationId);

  Future<bool> undoMutation(String mutationId) async {
    if (_isDisposed || _undoingId.value != null) return false;
    _undoingId.value = mutationId;
    try {
      final undone = await dataSource.undoMutation(mutationId);
      if (_isDisposed) return true;
      final count = undone.length;
      base.showNotice(
        count <= 1
            ? 'Alteração da IA desfeita.'
            : '$count alterações da IA desfeitas em ordem reversa.',
      );
      return true;
    } catch (_) {
      if (!_isDisposed) {
        base.showNotice(
          'Não foi possível desfazer agora. Confira a conexão e tente novamente.',
        );
      }
      return false;
    } finally {
      if (!_isDisposed) _undoingId.value = null;
    }
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
  }
}
