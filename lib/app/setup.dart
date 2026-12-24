import 'dart:async';

import 'package:get_it/get_it.dart';

import '../core/month/month_key.dart';
import '../data/auth/auth_service.dart';
import '../data/crypto/user_key_store.dart';
import '../data/firebase/firebase_bootstrap.dart';
import '../data/firebase/firestore_finance_data_source.dart';
import '../data/platform/ai_launcher.dart';
import '../data/repositories/demo_finance_data_source.dart';
import '../data/repositories/finance_data_source.dart';
import '../data/security/app_lock_storage.dart';
import '../data/security/biometric_auth.dart';
import '../data/security/local_data_wiper.dart';
import '../data/selic/selic_client.dart';
import '../features/ai/store/ai_history_store.dart';
import '../features/auth/store/auth_store.dart';
import '../features/home/store/home_store.dart';
import '../features/home/store/month_store.dart';
import '../features/investments/store/investment_store.dart';
import '../features/security/store/app_lock_store.dart';
import '../features/settings/store/base_store.dart';
import '../features/settings/store/ui_preferences_store.dart';
import '../features/welcome/store/welcome_store.dart';

final getIt = GetIt.instance;

/// Coordena o ciclo de vida da fonte de dados conforme a conta autenticada.
class _SessionCoordinator {
  _SessionCoordinator({
    required this.firebaseReady,
    required this.pinnedDataSource,
    required this.keyStore,
    required this.today,
    required this.now,
    required FinanceDataSource initialDataSource,
    required this.authService,
    required this.uiPreferences,
    required this.base,
    required this.investment,
    required this.month,
    required this.home,
    required this.aiHistory,
  }) : _currentSource = initialDataSource {
    if (!pinnedDataSource) {
      _sub = authService.watchUser().listen(_onUserChanged);
    }
  }

  final bool firebaseReady;
  final bool pinnedDataSource;
  final UserKeyStore keyStore;
  final MonthKey Function()? today;
  final DateTime Function()? now;
  final AuthService authService;
  final UiPreferencesStore uiPreferences;
  final BaseStore base;
  final InvestmentStore investment;
  final MonthStore month;
  final HomeStore home;
  final AiHistoryStore aiHistory;

  FinanceDataSource _currentSource;
  String? _boundUid;
  StreamSubscription<AuthUser?>? _sub;
  var _disposed = false;

  void _onUserChanged(AuthUser? user) {
    if (_disposed) return;
    final nextKey = user == null || user.isDemo ? 'demo' : 'uid:${user.uid}';
    if (_boundUid == nextKey) return;
    _boundUid = nextKey;

    final FinanceDataSource nextSource;
    if (firebaseReady && user != null && !user.isDemo) {
      nextSource = FirestoreFinanceDataSource(
        uid: user.uid,
        keyStore: keyStore,
        today: today,
        now: now,
      );
    } else {
      nextSource = DemoFinanceDataSource(today: today, now: now);
    }

    final previous = _currentSource;
    _currentSource = nextSource;

    uiPreferences.rebind(nextSource);
    base.rebind(nextSource);
    investment.rebind(nextSource);
    month.rebind(nextSource);
    home.rebind(nextSource);
    aiHistory.rebind(nextSource);

    previous.dispose();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unawaited(_sub?.cancel());
    _sub = null;
    _currentSource.dispose();
  }
}

/// Registra Firebase, autenticação, fonte de dados read-only e stores do app.
/// Nos testes, passe `dataSource`, `authService` ou `useDemo: true`.
Future<void> setupDependencies({
  FinanceDataSource? dataSource,
  AuthService? authService,
  bool useDemo = false,
  bool initializeFirebase = false,
  MonthKey Function()? today,
  DateTime Function()? now,
  SelicFetcher selicFetcher = fetchSelic,
  LockStorage? lockStorage,
  BiometricAuth? biometricAuth,
  AiLauncher? aiLauncher,
  WelcomeStore? welcome,
}) async {
  await getIt.reset();

  final firebaseReady = initializeFirebase
      ? await FirebaseBootstrap.tryInitialize()
      : false;

  // Limpeza que ficou pendente na última saída, antes de o Firestore abrir.
  final keyStore = UserKeyStore();
  final wiper = LocalDataWiper(keys: keyStore);
  if (firebaseReady) await wiper.wipeIfPending();

  final isTestEnv = dataSource != null || authService != null || useDemo;
  final resolvedAuth =
      authService ??
      (useDemo
          ? DemoAuthService(
              initialUser: const AuthUser(
                uid: 'demo-user',
                email: 'demo@carteiraeducada.web.app',
                displayName: 'Modo Demonstração',
                isDemo: true,
              ),
            )
          : dataSource != null
          ? DemoAuthService()
          : FirebaseAuthService(
              firebaseAvailable: firebaseReady,
              wiper: wiper,
            ));

  final initialUser = resolvedAuth.currentUser;
  final pinnedSource = dataSource != null;
  final resolvedSource =
      dataSource ??
      (firebaseReady && initialUser != null && !initialUser.isDemo
          ? FirestoreFinanceDataSource(
              uid: initialUser.uid,
              keyStore: keyStore,
              today: today,
              now: now,
            )
          : DemoFinanceDataSource(today: today, now: now));

  final resolvedLockStorage =
      lockStorage ?? (isTestEnv ? MemoryLockStorage() : SecureLockStorage());
  final resolvedBiometricAuth =
      biometricAuth ??
      (isTestEnv ? const NoOpBiometricAuth() : DeviceBiometricAuth());
  final resolvedAiLauncher =
      aiLauncher ??
      (isTestEnv ? const NoOpAiLauncher() : const MethodChannelAiLauncher());
  final appLock = AppLockStore(
    storage: resolvedLockStorage,
    biometricAuth: resolvedBiometricAuth,
    now: now,
  );
  await appLock.load();

  final resolvedWelcome = welcome ?? WelcomeStore(initiallySeen: isTestEnv);
  if (welcome == null && !isTestEnv) await resolvedWelcome.load();

  final auth = AuthStore(service: resolvedAuth)..startListening();
  final uiPreferences = UiPreferencesStore(dataSource: resolvedSource)
    ..startListening();
  final base = BaseStore(dataSource: resolvedSource)..startListening();
  final investment = InvestmentStore(
    dataSource: resolvedSource,
    base: base,
    fetchSelic: selicFetcher,
  )..startListening();
  final month = MonthStore(dataSource: resolvedSource, base: base)
    ..startListening();
  final home = HomeStore(dataSource: resolvedSource, base: base)
    ..startListening();
  final aiHistory = AiHistoryStore(dataSource: resolvedSource, base: base)
    ..startListening();

  final coordinator = _SessionCoordinator(
    firebaseReady: firebaseReady,
    pinnedDataSource: pinnedSource,
    keyStore: keyStore,
    today: today,
    now: now,
    initialDataSource: resolvedSource,
    authService: resolvedAuth,
    uiPreferences: uiPreferences,
    base: base,
    investment: investment,
    month: month,
    home: home,
    aiHistory: aiHistory,
  );

  getIt
    ..registerSingleton<bool>(firebaseReady, instanceName: 'firebaseReady')
    ..registerSingleton<AiLauncher>(resolvedAiLauncher)
    ..registerSingleton<AuthService>(resolvedAuth, dispose: (s) => s.dispose())
    ..registerSingleton<AuthStore>(auth, dispose: (s) => s.dispose())
    ..registerSingleton<UiPreferencesStore>(
      uiPreferences,
      dispose: (s) => s.dispose(),
    )
    ..registerSingleton<AppLockStore>(appLock, dispose: (s) => s.dispose())
    ..registerSingleton<WelcomeStore>(
      resolvedWelcome,
      dispose: (s) => s.dispose(),
    )
    ..registerSingleton<BaseStore>(base, dispose: (s) => s.dispose())
    ..registerSingleton<InvestmentStore>(
      investment,
      dispose: (s) => s.dispose(),
    )
    ..registerSingleton<MonthStore>(month, dispose: (s) => s.dispose())
    ..registerSingleton<HomeStore>(home, dispose: (s) => s.dispose())
    ..registerSingleton<AiHistoryStore>(aiHistory, dispose: (s) => s.dispose())
    ..registerSingleton<_SessionCoordinator>(
      coordinator,
      dispose: (c) => c.dispose(),
    );
}
