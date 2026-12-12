import 'dart:convert';

import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/repositories/finance_repository.dart';
import 'package:carteira_educada/data/security/app_lock_storage.dart';
import 'package:carteira_educada/data/security/biometric_auth.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/app_lock_rules.dart';
import 'package:carteira_educada/domain/rules/backup_codec.dart';
import 'package:carteira_educada/features/security/store/app_lock_store.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeBiometricAuth implements BiometricAuth {
  _FakeBiometricAuth({
    this.available = true,
    this.shouldAuthenticate = true,
  });

  bool available;
  bool shouldAuthenticate;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    calls += 1;
    return shouldAuthenticate;
  }
}

Future<void> _tapPin(WidgetTester tester, String digits) async {
  for (var i = 0; i < digits.length; i++) {
    await tester.tap(find.byKey(Key('pin-key-${digits[i]}')));
    await tester.pump();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const dec = MonthKey(2026, 12);

  tearDown(() => getIt.reset());

  group('AppLockStore', () {
    test('ativa PIN, rebloqueia ao carregar e respeita pausa após 5 erros', () async {
      var now = DateTime(2026, 12, 11, 10, 0);
      final storage = MemoryLockStorage();
      final bio = _FakeBiometricAuth();
      final store = AppLockStore(
        storage: storage,
        biometricAuth: bio,
        now: () => now,
      );
      addTearDown(store.dispose);

      await store.load();
      expect(store.isPinEnabled, isFalse);
      expect(store.isLocked.value, isFalse);

      await store.enablePin('123456', enableBiometric: true);
      expect(store.isPinEnabled, isTrue);
      expect(store.isBiometricEnabled, isTrue);
      expect(store.isLocked.value, isFalse);

      final persisted = await storage.read();
      expect(persisted.pinHash, isNot('123456'));
      expect(persisted.pinSalt, isNotEmpty);

      final reloaded = AppLockStore(
        storage: storage,
        biometricAuth: bio,
        now: () => now,
      );
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.isLocked.value, isTrue);

      for (var i = 0; i < maxPinAttempts - 1; i++) {
        expect(reloaded.unlockWithPin('000000'), isFalse);
        expect(reloaded.isInCooldown(), isFalse);
      }

      expect(reloaded.unlockWithPin('000000'), isFalse);
      expect(reloaded.isInCooldown(), isTrue);
      expect(reloaded.remainingCooldownSeconds(), 30);
      expect(reloaded.unlockWithPin('123456'), isFalse);

      now = now.add(const Duration(seconds: 31));
      expect(reloaded.isInCooldown(), isFalse);
      expect(reloaded.unlockWithPin('123456'), isTrue);
      expect(reloaded.isLocked.value, isFalse);
    });

    test('cortina, rebloqueio no ciclo de vida e runWithoutRelock', () async {
      final storage = MemoryLockStorage();
      final bio = _FakeBiometricAuth(available: true, shouldAuthenticate: true);
      final store = AppLockStore(storage: storage, biometricAuth: bio);
      addTearDown(store.dispose);

      await store.load();
      await store.enablePin('654321', enableBiometric: true);

      store.onLifecycleChanged(AppLifecycleState.inactive);
      expect(store.isPrivacyShieldVisible.value, isTrue);
      expect(store.isLocked.value, isFalse);

      store.onLifecycleChanged(AppLifecycleState.paused);
      expect(store.isPrivacyShieldVisible.value, isTrue);
      expect(store.isLocked.value, isTrue);

      store.onLifecycleChanged(AppLifecycleState.resumed);
      expect(store.isPrivacyShieldVisible.value, isFalse);
      expect(store.isLocked.value, isTrue);

      expect(await store.unlockWithBiometrics(), isTrue);
      expect(store.isLocked.value, isFalse);

      await store.runWithoutRelock(() async {
        store.onLifecycleChanged(AppLifecycleState.inactive);
        store.onLifecycleChanged(AppLifecycleState.paused);
        store.onLifecycleChanged(AppLifecycleState.resumed);
      });
      expect(store.isLocked.value, isFalse);
      expect(store.isPrivacyShieldVisible.value, isFalse);
    });

    test('backup JSON nunca exporta PIN, hash, salt ou preferência biométrica', () async {
      final storage = MemoryLockStorage();
      final bio = _FakeBiometricAuth();
      await setupDependencies(
        database: AppDatabase(NativeDatabase.memory()),
        today: () => dec,
        lockStorage: storage,
        biometricAuth: bio,
      );
      await getIt<BaseStore>().completeOnboarding(
        recurring: const [
          RecurringItem(
            id: 0,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 500000,
          ),
        ],
      );
      await getIt<AppLockStore>().enablePin('135790', enableBiometric: true);

      final snapshot = await getIt<FinanceRepository>().exportBackupData();
      final jsonStr = encodeBackupJson(snapshot);
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;

      expect(jsonStr, isNot(contains('135790')));
      expect(jsonStr, isNot(contains('pinHash')));
      expect(jsonStr, isNot(contains('pinSalt')));
      expect(decoded.containsKey('lock'), isFalse);
    });
  });

  group('Fluxo completo na UI', () {
    Future<void> pumpAppWithSecurity(
      WidgetTester tester, {
      required MemoryLockStorage storage,
      required _FakeBiometricAuth bio,
    }) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await setupDependencies(
          database: AppDatabase(NativeDatabase.memory()),
          today: () => dec,
          lockStorage: storage,
          biometricAuth: bio,
        );
        await getIt<BaseStore>().completeOnboarding(
          recurring: const [
            RecurringItem(
              id: 0,
              kind: FlowKind.income,
              name: 'Salário',
              amountCents: 500000,
            ),
          ],
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpWidget(const CarteiraEducadaApp());
      await tester.pumpAndSettle();
    }

    testWidgets('ativa PIN em Configurações, rebloqueia ao pausar e desbloqueia com PIN', (
      tester,
    ) async {
      final storage = MemoryLockStorage();
      final bio = _FakeBiometricAuth(available: true, shouldAuthenticate: false);
      await pumpAppWithSecurity(tester, storage: storage, bio: bio);

      await tester.tap(find.text('Configurações'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('security-lock-toggle')),
        300,
      );
      await tester.tap(find.byKey(const Key('security-lock-toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Crie um PIN de 6 dígitos'), findsOneWidget);
      await _tapPin(tester, '258013');
      await tester.pumpAndSettle();

      expect(find.text('Confirme o PIN de 6 dígitos'), findsOneWidget);
      await _tapPin(tester, '258013');
      await tester.pumpAndSettle();

      expect(find.text('Usar digital ou Face ID?'), findsOneWidget);
      await tester.tap(find.text('Só o PIN'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('security-change-pin')), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(const Key('privacy-shield-overlay')), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(getIt<AppLockStore>().isLocked.value, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.byKey(const Key('privacy-shield-overlay')), findsNothing);
      expect(find.byKey(const Key('app-lock-screen')), findsOneWidget);

      await _tapPin(tester, '258013');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('app-lock-screen')), findsNothing);
      expect(find.byKey(const Key('security-change-pin')), findsOneWidget);
    });

    testWidgets('desbloqueia por biometria quando ativada', (tester) async {
      final storage = MemoryLockStorage();
      final bio = _FakeBiometricAuth(available: true, shouldAuthenticate: true);
      await pumpAppWithSecurity(tester, storage: storage, bio: bio);

      await getIt<AppLockStore>().enablePin('112233', enableBiometric: true);
      await tester.pumpAndSettle();

      bio.shouldAuthenticate = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app-lock-screen')), findsOneWidget);
      expect(find.byKey(const Key('lock-biometric-button')), findsOneWidget);

      bio.shouldAuthenticate = true;
      await tester.tap(find.byKey(const Key('lock-biometric-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app-lock-screen')), findsNothing);
      expect(bio.calls, greaterThanOrEqualTo(2));
    });
  });
}
