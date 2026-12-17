import 'dart:async';

import 'package:signals/signals_flutter.dart';

import '../../../data/repositories/finance_data_source.dart';
import '../../../domain/models/ai_models.dart';

/// Preferências visuais do app (`themeMode`, `colorPreset`, `layoutPreset`, `density`).
/// Único documento que o app cliente grava no Firestore (`users/{uid}/preferences/ui`).
class UiPreferencesStore {
  UiPreferencesStore({required this.dataSource});

  FinanceDataSource dataSource;

  final _preferences = signal<UiPreferences>(const UiPreferences());
  late final ReadonlySignal<UiPreferences> preferences =
      _preferences.readonly();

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

  Future<void> setLayoutPreset(AppLayoutPreset layout) =>
      _save(_preferences.value.copyWith(layoutPreset: layout));

  Future<void> setDensity(AppDensity density) =>
      _save(_preferences.value.copyWith(density: density));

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
