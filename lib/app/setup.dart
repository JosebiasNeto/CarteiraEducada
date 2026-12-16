import 'package:get_it/get_it.dart';

import '../core/month/month_key.dart';
import '../data/backup/backup_io.dart';
import '../data/backup/backup_platform.dart';
import '../data/backup/backup_service.dart';
import '../data/db/app_database.dart';
import '../data/repositories/finance_repository.dart';
import '../data/security/app_lock_storage.dart';
import '../data/security/biometric_auth.dart';
import '../data/selic/selic_client.dart';
import '../features/home/store/month_store.dart';
import '../features/investments/store/investment_store.dart';
import '../features/security/store/app_lock_store.dart';
import '../features/settings/store/base_store.dart';

final getIt = GetIt.instance;

/// Registra banco, repositório, serviço de backup e stores.
/// Nos testes, passe banco em memória, data fixa, `BackupIO` e Selic falsos.
Future<void> setupDependencies({
  AppDatabase? database,
  MonthKey Function()? today,
  DateTime Function()? now,
  BackupIO? backupIO,
  BackupPlatform? backupPlatform,
  SelicFetcher selicFetcher = fetchSelic,
  LockStorage? lockStorage,
  BiometricAuth? biometricAuth,
}) async {
  await getIt.reset();
  final db = database ?? AppDatabase();
  final repository = FinanceRepository(db, today: today, now: now);
  await repository.bootstrap();
  final initialSettings = await repository.readSettings();

  final resolvedLockStorage =
      lockStorage ??
      (database != null ? MemoryLockStorage() : SecureLockStorage());
  final resolvedBiometricAuth =
      biometricAuth ??
      (database != null ? const NoOpBiometricAuth() : DeviceBiometricAuth());
  final appLock = AppLockStore(
    storage: resolvedLockStorage,
    biometricAuth: resolvedBiometricAuth,
    now: now,
  );
  await appLock.load();

  final resolvedPlatform =
      backupPlatform ??
      (database != null
          ? const NoOpBackupPlatform()
          : MethodChannelBackupPlatform());
  final backup = BackupService(
    repository: repository,
    io: backupIO,
    platform: resolvedPlatform,
  );
  final base = BaseStore(
    repository: repository,
    initialSettings: initialSettings,
  )..startListening();
  final investment = InvestmentStore(
    repository: repository,
    base: base,
    fetchSelic: selicFetcher,
  )..startListening();
  final month = MonthStore(repository: repository, base: base)
    ..startListening();

  getIt
    ..registerSingleton<AppDatabase>(db, dispose: (d) => d.close())
    ..registerSingleton<FinanceRepository>(repository)
    ..registerSingleton<BackupService>(backup, dispose: (s) => s.dispose())
    ..registerSingleton<AppLockStore>(appLock, dispose: (s) => s.dispose())
    ..registerSingleton<BaseStore>(base, dispose: (s) => s.dispose())
    ..registerSingleton<InvestmentStore>(
      investment,
      dispose: (s) => s.dispose(),
    )
    ..registerSingleton<MonthStore>(month, dispose: (s) => s.dispose());
}
