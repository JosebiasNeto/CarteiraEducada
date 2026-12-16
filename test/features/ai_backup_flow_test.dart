import 'dart:async';
import 'dart:convert';

import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/backup/backup_io.dart';
import 'package:carteira_educada/data/backup/backup_platform.dart';
import 'package:carteira_educada/data/backup/backup_service.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/security/app_lock_storage.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/app_lock_rules.dart';
import 'package:carteira_educada/features/settings/store/base_store.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const dec = MonthKey(2026, 12);

class _FakeBackupIO implements BackupIO {
  String? lastSharedFileName;
  String? lastSharedJson;
  String? lastTempFilePath;
  bool shareReturnsTrue = true;

  @override
  Future<String> writeTempBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    lastTempFilePath = '/tmp/$fileName';
    return lastTempFilePath!;
  }

  @override
  Future<bool> shareBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    lastSharedFileName = fileName;
    lastSharedJson = jsonContent;
    return shareReturnsTrue;
  }

  @override
  Future<PickedBackup?> pickBackupFile() async => null;
}

class _FakeBackupPlatform implements BackupPlatform {
  _FakeBackupPlatform({this.apps = const []});

  final List<InstalledAiApp> apps;
  final controller = StreamController<PickedBackup>.broadcast();
  String? lastSharedPackage;
  String? lastSharedText;
  PickedBackup? initialFile;

  @override
  Future<List<InstalledAiApp>> getInstalledAiApps() async => apps;

  @override
  Future<bool> shareFileToApp({
    required String filePath,
    required String mimeType,
    required String packageName,
    String? text,
  }) async {
    lastSharedPackage = packageName;
    lastSharedText = text;
    return true;
  }

  @override
  Future<PickedBackup?> getInitialIncomingFile() async {
    final file = initialFile;
    initialFile = null;
    return file;
  }

  @override
  Stream<PickedBackup> get incomingFiles => controller.stream;

  @override
  void dispose() {
    unawaited(controller.close());
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  String? clipboardText;

  setUp(() {
    clipboardText = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<Object?, Object?>;
        clipboardText = args['text'] as String?;
        return null;
      }
      if (call.method == 'Clipboard.getData') {
        return clipboardText == null ? null : {'text': clipboardText};
      }
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    await getIt.reset();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required _FakeBackupIO io,
    required _FakeBackupPlatform platform,
    LockStorage? lockStorage,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      await setupDependencies(
        database: AppDatabase(NativeDatabase.memory()),
        today: () => dec,
        now: () => DateTime(2026, 12, 15),
        backupIO: io,
        backupPlatform: platform,
        lockStorage: lockStorage,
        selicFetcher: () async => 1450,
      );
      await getIt<BaseStore>().completeOnboarding(
        initialInvestmentCents: 1000000,
        cards: const [
          CreditCard(
            id: -1,
            nickname: 'Roxinho',
            lastDigits: '1234',
            goalCents: 100000,
          ),
        ],
        recurring: const [
          RecurringItem(
            id: 0,
            kind: FlowKind.income,
            name: 'Salário',
            amountCents: 500000,
          ),
          RecurringItem(
            id: 0,
            kind: FlowKind.expense,
            name: 'Aluguel',
            amountCents: 200000,
          ),
        ],
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pumpWidget(const CarteiraEducadaApp());
    await tester.pumpAndSettle();
  }

  Future<void> tapAndWait(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() async {
      await tester.tap(finder);
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pumpAndSettle();
  }

  Future<String> editedJsonFromCurrent({
    String newReportName = 'Plano IA Dezembro',
    bool addSecondCard = true,
  }) async {
    final payload = await getIt<BackupService>().prepareAiExport();
    final map = jsonDecode(payload.jsonContent) as Map<String, dynamic>;
    map['nomeRelatorio'] = newReportName;
    if (addSecondCard) {
      final cards = map['cartoes']['itens'] as List<dynamic>;
      cards.add({
        'id': 2,
        'apelido': 'Black',
        'ultimosDigitos': '9999',
        'metaCentavos': 200000,
        'validoDesde': '2026-12',
      });
      final invoices = map['faturasDosMeses']['itens'] as List<dynamic>;
      invoices.add({
        'mes': '2026-12',
        'cartaoId': 2,
        'nome': 'Black •9999',
        'metaCentavos': 200000,
        'valorAtualCentavos': 150000,
        'situacao': 'previsto',
      });
    }
    return jsonEncode(map);
  }

  testWidgets('Conversar com minha IA: seleciona modo, copia tudo e envia para app Android', (
    tester,
  ) async {
    final io = _FakeBackupIO();
    final platform = _FakeBackupPlatform(
      apps: const [
        InstalledAiApp(
          id: 'chatgpt',
          name: 'ChatGPT',
          packageName: 'com.openai.chatgpt',
        ),
        InstalledAiApp(
          id: 'gemini',
          name: 'Gemini',
          packageName: 'com.google.android.apps.bard',
        ),
      ],
    );
    await pumpApp(tester, io: io, platform: platform);

    await tapAndWait(tester, find.text('Configurações').last);
    await tester.scrollUntilVisible(find.byKey(const Key('ai-chat-open')), 200);
    await tapAndWait(tester, find.byKey(const Key('ai-chat-open')));

    expect(find.text('Escolha sua IA'), findsOneWidget);
    expect(find.byKey(const Key('ai-app-chatgpt')), findsOneWidget);
    expect(find.byKey(const Key('ai-app-gemini')), findsOneWidget);

    await tapAndWait(tester, find.byKey(const Key('ai-mode-creditCardBill')));
    await tapAndWait(tester, find.byKey(const Key('ai-copy-all')));

    expect(clipboardText, isNotNull);
    expect(clipboardText, contains('faturas de cartão de crédito'));
    expect(clipboardText, contains('"carteira_educada"'));

    await tapAndWait(tester, find.byKey(const Key('ai-chat-open')));
    await tapAndWait(tester, find.byKey(const Key('ai-app-gemini')));
    expect(platform.lastSharedPackage, 'com.google.android.apps.bard');
    expect(io.lastTempFilePath, '/tmp/Relatório padrão.json');
  });

  testWidgets('Colar JSON da IA: lê clipboard, mostra diff, permite renomear e importa', (
    tester,
  ) async {
    final io = _FakeBackupIO();
    final platform = _FakeBackupPlatform();
    await pumpApp(tester, io: io, platform: platform);

    final jsonEdited = await tester.runAsync(editedJsonFromCurrent);
    clipboardText = 'Aqui está seu relatório:\n```json\n$jsonEdited\n```';

    await tapAndWait(tester, find.text('Configurações').last);
    await tester.scrollUntilVisible(find.byKey(const Key('backup-paste')), 200);
    await tapAndWait(tester, find.byKey(const Key('backup-paste')));

    expect(find.text('Conferir importação'), findsOneWidget);
    expect(find.byKey(const Key('import-diff-card')), findsOneWidget);
    expect(find.textContaining('Black •9999'), findsWidgets);
    expect(find.text('Plano IA Dezembro'), findsOneWidget);

    // Renomeia o relatório antes de confirmar.
    await tapAndWait(tester, find.byKey(const Key('import-rename-button')));
    await tester.enterText(
      find.byKey(const Key('import-name-field')),
      'Fatura Black Dezembro',
    );
    await tapAndWait(tester, find.byKey(const Key('import-rename-button')));
    expect(find.text('Fatura Black Dezembro'), findsOneWidget);

    await tapAndWait(tester, find.byKey(const Key('confirm-import')));
    await tapAndWait(tester, find.byKey(const Key('activate-report')));

    final active = getIt<BaseStore>().activeReport.value!;
    expect(active.name, 'Fatura Black Dezembro');
    expect(getIt<BaseStore>().cards.value.map((c) => c.nickname), [
      'Roxinho',
      'Black',
    ]);
  });

  testWidgets('Colar JSON da IA com clipboard vazio abre o editor manual', (
    tester,
  ) async {
    final io = _FakeBackupIO();
    final platform = _FakeBackupPlatform();
    await pumpApp(tester, io: io, platform: platform);

    final jsonEdited = await tester.runAsync(
      () => editedJsonFromCurrent(newReportName: 'Via Editor Manual'),
    );

    await tapAndWait(tester, find.text('Configurações').last);
    await tester.scrollUntilVisible(find.byKey(const Key('backup-paste')), 200);
    await tapAndWait(tester, find.byKey(const Key('backup-paste')));

    expect(find.byKey(const Key('paste-json-field')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('paste-json-field')),
      jsonEdited!,
    );
    await tapAndWait(tester, find.byKey(const Key('paste-import-submit')));

    expect(find.text('Conferir importação'), findsOneWidget);
    expect(find.text('Via Editor Manual'), findsOneWidget);
  });

  testWidgets('Arquivo .json aberto pelo OS aguarda desbloqueio do PIN e abre conferência', (
    tester,
  ) async {
    final io = _FakeBackupIO();
    final platform = _FakeBackupPlatform();
    final storage = MemoryLockStorage();
    await storage.save(
      AppLockConfig(
        pinEnabled: true,
        pinHash: hashPin('123456', 'testsalt'),
        pinSalt: 'testsalt',
      ),
    );

    await pumpApp(
      tester,
      io: io,
      platform: platform,
      lockStorage: storage,
    );

    expect(find.byKey(const Key('app-lock-screen')), findsOneWidget);

    final jsonEdited = await tester.runAsync(
      () => editedJsonFromCurrent(newReportName: 'Aberto pelo OS'),
    );
    platform.controller.add((name: 'Externo.json', content: jsonEdited!));
    await tester.pumpAndSettle();

    // Ainda bloqueado: não abre por cima da tela de PIN.
    expect(find.text('Conferir importação'), findsNothing);

    // Digita o PIN 123456.
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(Key('pin-key-$digit')));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Conferir importação'), findsOneWidget);
    expect(find.text('Externo'), findsOneWidget);
  });
}
