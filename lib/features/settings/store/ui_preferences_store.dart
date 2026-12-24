import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/ai_models.dart';
import '../../../domain/models/home_analyzers.dart';

/// Preferências visuais do app: tema, cores, densidade e analisadores do Início.
/// Único documento que o app cliente grava no Firestore (`users/{uid}/preferences/ui`).
class UiPreferencesStore {
  UiPreferencesStore({required this.dataSource});

  FinanceDataSource dataSource;

  final _preferences = signal<UiPreferences>(const UiPreferences());
  late final ReadonlySignal<UiPreferences> preferences = _preferences
      .readonly();

  StreamSubscription<UiPreferences>? _sub;
  var _isDisposed = false;

  void startListening() {
    if (_isDisposed || _sub != null) return;
    _sub = dataSource.watchUiPreferences().listen((prefs) {
      if (!_isDisposed) _preferences.value = prefs;
    });
  }

  void rebind(FinanceDataSource nextSource) {
    if (_isDisposed || identical(dataSource, nextSource)) return;
    dataSource = nextSource;
    unawaited(_sub?.cancel());
    _sub = null;
    startListening();
  }

  Future<void> setThemeMode(AppThemePreference mode) =>
      _save(_preferences.value.copyWith(themeMode: mode));

  Future<void> setColorPreset(AppColorPreset preset) =>
      _save(_preferences.value.copyWith(colorPreset: preset));

  HomeAnalyzersPrefs get _home => _preferences.value.homeAnalyzers;

  Future<void> _saveHome(HomeAnalyzersPrefs next) =>
      _save(_preferences.value.copyWith(homeAnalyzers: next));

  Future<void> setAnalyzerHidden(HomeAnalyzer analyzer, {required bool hide}) =>
      _saveHome(_home.withHidden(analyzer, hide: hide));

  Future<void> moveAnalyzer(HomeAnalyzer analyzer, int to) =>
      _saveHome(_home.moved(analyzer, to));

  Future<void> restoreAnalyzers() => _saveHome(_home.restored());

  Future<void> dismissQuestion(String questionId) =>
      _saveHome(_home.withDismissed(questionId));

  Future<void> setDensity(AppDensity density) =>
      _save(_preferences.value.copyWith(density: density));

  Future<void> setVarianceColors({
    String? positiveHex,
    bool clearPositive = false,
    String? warningHex,
    bool clearWarning = false,
    String? negativeHex,
    bool clearNegative = false,
  }) => _save(
    _preferences.value.copyWith(
      variancePositiveHex: positiveHex,
      clearVariancePositive: clearPositive,
      varianceWarningHex: warningHex,
      clearVarianceWarning: clearWarning,
      varianceNegativeHex: negativeHex,
      clearVarianceNegative: clearNegative,
    ),
  );

  Future<void> resetVarianceColors() => _save(
    _preferences.value.copyWith(
      clearVariancePositive: true,
      clearVarianceWarning: true,
      clearVarianceNegative: true,
    ),
  );

  Future<void> setCardColor(String cardKey, String? hex) {
    final next = Map<String, String>.from(_preferences.value.cardColors);
    final sanitized = sanitizeHexColor(hex);
    if (sanitized == null) {
      next.remove(cardKey);
    } else {
      next[cardKey] = sanitized;
    }
    return _save(
      _preferences.value.copyWith(cardColors: Map.unmodifiable(next)),
    );
  }

  Future<void> setCategoryColor(String category, String? hex) {
    final next = Map<String, String>.from(_preferences.value.categoryColors);
    final sanitized = sanitizeHexColor(hex);
    if (sanitized == null) {
      next.remove(category);
    } else {
      next[category] = sanitized;
    }
    return _save(
      _preferences.value.copyWith(categoryColors: Map.unmodifiable(next)),
    );
  }

  Future<void> _save(UiPreferences next) async {
    if (_isDisposed) return;
    _preferences.value = next;
    await dataSource.saveUiPreferences(next);
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    unawaited(_sub?.cancel());
    _sub = null;
  }
}
