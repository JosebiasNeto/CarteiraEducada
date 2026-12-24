import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/app_info.dart';
import 'package:carteira_educada/data/crypto/user_key_store.dart';
import 'package:carteira_educada/data/platform/ai_launcher.dart';
import 'package:carteira_educada/domain/rules/ai_connect_links.dart';
import 'package:carteira_educada/features/welcome/store/welcome_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryStorage implements SecretStorage {
  _MemoryStorage([Map<String, String>? values]) : values = values ?? {};
  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class _BrokenStorage implements SecretStorage {
  @override
  Future<String?> read(String key) async => throw StateError('cofre');
  @override
  Future<void> write(String key, String value) async =>
      throw StateError('cofre');
  @override
  Future<void> delete(String key) async => throw StateError('cofre');
}

class _FakeLauncher implements AiLauncher {
  _FakeLauncher({this.opens = true});
  final bool opens;
  final opened = <Uri>[];

  @override
  Future<bool> openUrl(Uri uri, {AiAppTarget? target}) async {
    opened.add(uri);
    return opens;
  }
}

void main() {
  group('WelcomeStore', () {
    test('aparece na primeira vez e não volta depois de concluir', () async {
      final storage = _MemoryStorage();
      final first = WelcomeStore(storage: storage);
      await first.load();
      expect(first.seen.value, isFalse);
      await first.finish();
      expect(first.seen.value, isTrue);

      final second = WelcomeStore(storage: storage);
      await second.load();
      expect(second.seen.value, isTrue);
    });

    test('cofre com falha mostra a tela e não prende a pessoa nela', () async {
      final store = WelcomeStore(storage: _BrokenStorage());
      await store.load();
      expect(store.seen.value, isFalse);
      await store.finish();
      expect(store.seen.value, isTrue);
    });
  });

  group('WelcomeScreen', () {
    tearDown(() => getIt.reset());

    Future<_MemoryStorage> pump(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      AiLauncher? launcher,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final storage = _MemoryStorage();
      await tester.runAsync(
        () => setupDependencies(
          useDemo: true,
          aiLauncher: launcher,
          welcome: WelcomeStore(storage: storage),
        ),
      );
      await tester.pumpWidget(const CarteiraEducadaApp());
      await tester.pumpAndSettle();
      return storage;
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('welcome-next')));
      await tester.pumpAndSettle();
    }

    testWidgets('percorre as páginas, volta, abre a política e entra no app', (
      tester,
    ) async {
      final launcher = _FakeLauncher();
      final storage = await pump(tester, launcher: launcher);
      expect(find.text('Sua IA organiza, o app mostra'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await next(tester);
      expect(find.text('Quem pode acessar'), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome-back')));
      await tester.pumpAndSettle();
      expect(find.text('Sua IA organiza, o app mostra'), findsOneWidget);

      await next(tester);
      await next(tester);
      await tester.tap(find.byKey(const Key('welcome-policy')));
      await tester.pumpAndSettle();
      expect(launcher.opened, [Uri.parse(privacyPolicyUrl)]);

      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(storage.values, {WelcomeStore.storageKey: 'true'});
    });

    testWidgets('sem navegador, mostra o endereço da política', (tester) async {
      await pump(tester, launcher: _FakeLauncher(opens: false));
      await next(tester);
      await next(tester);
      await tester.tap(find.byKey(const Key('welcome-policy')));
      await tester.pumpAndSettle();
      expect(find.textContaining(privacyPolicyUrl), findsOneWidget);
    });

    testWidgets('cabe em tela pequena com letra grande', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, size: const Size(320, 568));
      await next(tester);
      await next(tester);
      expect(find.text('Começar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
