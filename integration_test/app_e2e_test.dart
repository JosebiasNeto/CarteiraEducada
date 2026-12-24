import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/firebase/firebase_bootstrap.dart';
import 'package:carteira_educada/data/platform/ai_launcher.dart';
import 'package:carteira_educada/data/security/app_lock_storage.dart';
import 'package:carteira_educada/data/security/biometric_auth.dart';
import 'package:carteira_educada/domain/models/home_analyzers.dart';
import 'package:carteira_educada/features/shared/widgets/entry_tile.dart';
import 'package:carteira_educada/features/welcome/store/welcome_store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/evidencias.dart';
import 'support/ia.dart';

const _projeto = 'carteiraeducada';

String _hexAleatorio() {
  final rng = Random.secure();
  return List<int>.generate(
    6,
    (_) => rng.nextInt(256),
  ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

String _diaIso(DateTime dia) => dia.toUtc().toIso8601String().substring(0, 10);

String _mesIso(MonthKey mes) =>
    '${mes.year}-${mes.month.toString().padLeft(2, '0')}';

Future<void> _prepararApp(
  WidgetTester tester, {
  bool comBoasVindas = false,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await getIt.reset();
  if (Firebase.apps.isNotEmpty) {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await FirebaseFirestore.instance.terminate();
      await FirebaseFirestore.instance.clearPersistence();
    } catch (_) {}
  }
  await setupDependencies(
    initializeFirebase: true,
    lockStorage: MemoryLockStorage(),
    biometricAuth: const NoOpBiometricAuth(),
    aiLauncher: const NoOpAiLauncher(),
    welcome: WelcomeStore(initiallySeen: !comBoasVindas),
  );
  expect(getIt<bool>(instanceName: 'firebaseReady'), isTrue);
  // O Chaveiro do simulador guarda o login de uma rodada anterior, mesmo com o
  // app reinstalado, e o Firebase só pode ser consultado depois de iniciado.
  if (FirebaseAuth.instance.currentUser != null) {
    debugPrint('E2E: sessão de uma rodada anterior encontrada; saindo dela.');
    await FirebaseAuth.instance.signOut();
  }
  await tester.pumpWidget(const CarteiraEducadaApp());
  if (comBoasVindas) {
    for (final titulo in const <String>[
      'Sua IA organiza, o app mostra',
      'Como cuidamos dos seus dados',
      'Você no controle',
    ]) {
      await esperar(
        tester,
        () => find.text(titulo).hitTestable().evaluate().isNotEmpty,
        descricao: 'boas-vindas: $titulo',
      );
      await tester.tap(find.byKey(const Key('welcome-next')));
      await assentar(tester);
    }
  }
  await esperar(
    tester,
    () => find.byKey(const Key('auth-email')).evaluate().isNotEmpty,
    descricao: 'tela de entrada',
  );
}

Future<void> _abrirAba(WidgetTester tester, String label) async {
  final nav = find.byType(NavigationBar);
  final alvo = find.descendant(of: nav, matching: find.text(label));
  await tester.tap(alvo);
  await assentar(tester);
}

/// Abre a página de um analisador a partir do topo do Início.
Future<void> _abrirAnalisador(WidgetTester tester, HomeAnalyzer a) async {
  final card = find.byKey(Key('analyzer-card-${a.name}'));
  final lista = find.descendant(
    of: find.byKey(const Key('home-analyzers')),
    matching: find.byType(Scrollable),
  );
  await tester.drag(lista, const Offset(0, 4000));
  await assentar(tester);
  for (var i = 0; i < 25 && card.evaluate().isEmpty; i++) {
    await tester.drag(lista, const Offset(0, -200));
    await assentar(tester, ciclos: 3);
  }
  await tester.ensureVisible(card);
  await assentar(tester, ciclos: 3);
  await tester.tap(
    find.descendant(of: card, matching: find.text(a.label)).first,
  );
  await esperar(
    tester,
    () => find.byKey(Key('analyzer-page-${a.name}')).evaluate().isNotEmpty,
    descricao: 'página do analisador ${a.label}',
  );
}

Future<void> _voltar(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await assentar(tester);
}

Future<void> _criarContaPelaTela(
  WidgetTester tester, {
  required String email,
  required String senha,
}) async {
  if (find.text('Criar conta e continuar').evaluate().isEmpty) {
    final toggle = find.byKey(const Key('auth-toggle-mode'));
    await rolarAte(tester, toggle);
    await tester.tap(toggle);
    await assentar(tester);
  }
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), senha);
  final submit = find.byKey(const Key('auth-submit'));
  await rolarAte(tester, submit);
  await tester.tap(submit);
  await esperar(
    tester,
    () => find.byType(NavigationBar).evaluate().isNotEmpty,
    descricao: 'navegação principal após cadastro',
  );
}

Future<void> _entrarPelaTela(
  WidgetTester tester, {
  required String email,
  required String senha,
}) async {
  if (find.text('Criar conta e continuar').evaluate().isNotEmpty) {
    final toggle = find.byKey(const Key('auth-toggle-mode'));
    await rolarAte(tester, toggle);
    await tester.tap(toggle);
    await assentar(tester);
  }
  await tester.enterText(find.byKey(const Key('auth-email')), email);
  await tester.enterText(find.byKey(const Key('auth-password')), senha);
  final submit = find.byKey(const Key('auth-submit'));
  await rolarAte(tester, submit);
  await tester.tap(submit);
  await assentar(tester);
}

Future<({String uid, String email, String senha, String idToken})>
_criarContaLogada(WidgetTester tester) async {
  final hex = _hexAleatorio();
  final email = 'e2e+$hex@example.com';
  final senha = 'SenhaE2e!$hex';
  final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
    email: email,
    password: senha,
  );
  final user = cred.user!;
  final token = (await user.getIdToken(true))!;
  await esperar(
    tester,
    () => find.byType(NavigationBar).evaluate().isNotEmpty,
    descricao: 'app aberto após login automático',
  );
  return (uid: user.uid, email: email, senha: senha, idToken: token);
}

Future<void> _sairPelaTela(WidgetTester tester) async {
  await _abrirAba(tester, 'Configurações');
  final sair = find.byKey(const Key('settings-sign-out'));
  await rolarAte(tester, sair);
  await tester.tap(sair);
  await esperar(
    tester,
    () => find.byKey(const Key('auth-email')).evaluate().isNotEmpty,
    descricao: 'volta à tela de entrada após sair',
  );
}

Future<({int status, String body})> _getFirestoreAdmin(String caminho) async {
  final uri = Uri.parse(
    'http://${FirebaseBootstrap.emulatorHost}:8080/v1/projects/$_projeto/databases/(default)/documents/$caminho',
  );
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.getUrl(uri);
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer owner');
    final res = await req.close();
    final body = await utf8.decodeStream(res);
    return (status: res.statusCode, body: body);
  } finally {
    client.close(force: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    if (!FirebaseBootstrap.useEmulator) {
      fail('USE_FIREBASE_EMULATOR precisa ser true para rodar a suíte E2E.');
    }
  });

  fluxo(1, 'Entrar no app e ver as abas', (tester, passo) async {
    final hex = _hexAleatorio();
    final email = 'e2e+$hex@example.com';
    final senha = 'SenhaE2e!$hex';

    await passo('Ver as boas-vindas e criar conta pela tela', () async {
      await _prepararApp(tester, comBoasVindas: true);
      await _criarContaPelaTela(tester, email: email, senha: senha);
    });

    await passo('Passar pelas 5 abas', () async {
      for (final aba in const <String>[
        'Início',
        'Mês atual',
        'Mês base',
        'Investimentos',
        'Configurações',
      ]) {
        await _abrirAba(tester, aba);
        expect(find.text(aba), findsWidgets);
      }
    });

    await passo('Sair e ver erro com senha errada', () async {
      await _sairPelaTela(tester);
      await _entrarPelaTela(tester, email: email, senha: 'SenhaErrada!999');
      await esperar(
        tester,
        () => find.text('E-mail ou senha inválidos.').evaluate().isNotEmpty,
        descricao: 'mensagem de senha errada',
      );
      expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    });

    await passo('Entrar de novo com a senha certa', () async {
      await _entrarPelaTela(tester, email: email, senha: senha);
      await esperar(
        tester,
        () => find.byType(NavigationBar).evaluate().isNotEmpty,
        descricao: 'entrada com senha correta',
      );
    });
  });

  fluxo(2, 'A IA grava uma receita e ela aparece no app', (
    tester,
    passo,
  ) async {
    late ClienteIa ia;
    final hoje = MonthKey.current();

    await passo('Entrar no app e abrir Mês atual', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      ia = await ClienteIa.conectar(conta.idToken);
      await _abrirAba(tester, 'Mês atual');
    });

    await passo('Gravar receita pela IA e conferir ao vivo', () async {
      await ia.chamarTool('upsert_month_entry', <String, dynamic>{
        'month': _mesIso(hoje),
        'kind': 'income',
        'name': 'Consultoria E2E',
        'plannedCents': 250000,
        'actualCents': 250000,
        'status': 'done',
      });
      await esperar(
        tester,
        () => find.text('Consultoria E2E').evaluate().isNotEmpty,
        descricao: 'receita gravada pela IA aparecer no Mês atual',
      );
      expect(find.text('Consultoria E2E'), findsOneWidget);
      expect(find.text('R\$ 2.500,00'), findsWidgets);
    });
  });

  fluxo(3, 'Mês base: fixas entram no mês e anuais só no mês delas', (
    tester,
    passo,
  ) async {
    final hoje = MonthKey.current();
    final outroMes = hoje.next.month;

    await passo('Cadastrar fixa e dois anuais pela IA', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      final ia = await ClienteIa.conectar(conta.idToken);
      await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
        'kind': 'expense',
        'name': 'Aluguel E2E',
        'amountCents': 180000,
        'applyFrom': _mesIso(hoje),
      });
      await ia.chamarTool('upsert_annual_item', <String, dynamic>{
        'kind': 'expense',
        'name': 'IPVA E2E',
        'monthOfYear': hoje.month,
        'amountCents': 90000,
        'applyFrom': _mesIso(hoje),
      });
      await ia.chamarTool('upsert_annual_item', <String, dynamic>{
        'kind': 'expense',
        'name': 'Seguro Outro Mes E2E',
        'monthOfYear': outroMes,
        'amountCents': 70000,
        'applyFrom': _mesIso(hoje),
      });
    });

    await passo('Conferir Mês base sem itens anuais', () async {
      await _abrirAba(tester, 'Mês base');
      await esperar(
        tester,
        () => find.text('Aluguel E2E').evaluate().isNotEmpty,
        descricao: 'despesa fixa no Mês base',
      );
      expect(find.text('Aluguel E2E'), findsOneWidget);
      expect(find.text('IPVA E2E'), findsNothing);
      expect(find.text('Seguro Outro Mes E2E'), findsNothing);
    });

    await passo('Conferir Mês atual com a fixa e só o anual do mês', () async {
      await _abrirAba(tester, 'Mês atual');
      await esperar(
        tester,
        () =>
            find.text('Aluguel E2E').evaluate().isNotEmpty &&
            find.text('IPVA E2E').evaluate().isNotEmpty,
        descricao: 'fixa e anual do mês no Mês atual',
      );
      expect(find.text('Aluguel E2E'), findsOneWidget);
      expect(find.text('IPVA E2E'), findsOneWidget);
      expect(find.text('Seguro Outro Mes E2E'), findsNothing);
    });
  });

  fluxo(
    4,
    'Marcar conta como paga atualiza o Saldo atual sem somar duas vezes',
    (tester, passo) async {
      late ClienteIa ia;
      final hoje = MonthKey.current();
      late String receitaEntryId;
      late String despesaEntryId;

      await passo('Criar receita e despesa fixas pela IA', () async {
        await _prepararApp(tester);
        final conta = await _criarContaLogada(tester);
        ia = await ClienteIa.conectar(conta.idToken);
        await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
          'kind': 'income',
          'name': 'Salario E2E',
          'amountCents': 500000,
          'applyFrom': _mesIso(hoje),
        });
        await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
          'kind': 'expense',
          'name': 'Condominio E2E',
          'amountCents': 150000,
          'applyFrom': _mesIso(hoje),
        });
        final details = await ia.chamarTool(
          'get_month_details',
          <String, dynamic>{'month': _mesIso(hoje)},
        );
        final incomes = details['incomes'] as List<dynamic>;
        final expenses = details['expenses'] as List<dynamic>;
        receitaEntryId =
            (incomes.firstWhere((e) => (e as Map)['name'] == 'Salario E2E')
                    as Map)['id']
                as String;
        despesaEntryId =
            (expenses.firstWhere((e) => (e as Map)['name'] == 'Condominio E2E')
                    as Map)['id']
                as String;
      });

      await passo('Marcar como executadas e conferir Saldo atual', () async {
        await ia.chamarTool('mark_entry_status', <String, dynamic>{
          'month': _mesIso(hoje),
          'entryId': receitaEntryId,
          'status': 'done',
          'actualCents': 500000,
        });
        await ia.chamarTool('mark_entry_status', <String, dynamic>{
          'month': _mesIso(hoje),
          'entryId': despesaEntryId,
          'status': 'done',
          'actualCents': 150000,
        });
        await _abrirAba(tester, 'Mês atual');
        final saldoCard = find.byKey(const Key('month-current-balance'));
        await rolarAte(tester, saldoCard);
        await esperar(
          tester,
          () => find
              .descendant(of: saldoCard, matching: find.text('R\$ 3.500,00'))
              .evaluate()
              .isNotEmpty,
          descricao: 'Saldo atual igual a R\$ 3.500,00',
        );
      });

      await passo(
        'Marcar de novo e confirmar que não soma duas vezes',
        () async {
          await ia.chamarTool('mark_entry_status', <String, dynamic>{
            'month': _mesIso(hoje),
            'entryId': receitaEntryId,
            'status': 'done',
            'actualCents': 500000,
          });
          await ia.chamarTool('mark_entry_status', <String, dynamic>{
            'month': _mesIso(hoje),
            'entryId': despesaEntryId,
            'status': 'done',
            'actualCents': 150000,
          });
          await assentar(tester, ciclos: 10);
          final saldoCard = find.byKey(const Key('month-current-balance'));
          expect(
            find.descendant(of: saldoCard, matching: find.text('R\$ 3.500,00')),
            findsOneWidget,
          );
        },
      );
    },
  );

  fluxo(5, 'Cartão: vale o maior entre a meta e a fatura', (
    tester,
    passo,
  ) async {
    late ClienteIa ia;
    final hoje = MonthKey.current();
    late String cardId;

    await passo('Criar cartão com meta de R\$ 1.000,00', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      ia = await ClienteIa.conectar(conta.idToken);
      final res = await ia.chamarTool('upsert_card', <String, dynamic>{
        'nickname': 'Nubank E2E',
        'goalCents': 100000,
        'applyFrom': _mesIso(hoje),
      });
      cardId = (res['result'] as Map<String, dynamic>)['id'] as String;
    });

    await passo(
      'Fatura de R\$ 600,00 mantém previsão em R\$ 1.000,00',
      () async {
        await ia.chamarTool('update_card_invoice', <String, dynamic>{
          'cardId': cardId,
          'month': _mesIso(hoje),
          'actualCents': 60000,
          'status': 'pending',
        });
        await _abrirAnalisador(tester, HomeAnalyzer.cards);
        final goals = find.byKey(const Key('goals-total'));
        await esperar(
          tester,
          () => find
              .descendant(
                of: goals,
                matching: find.text('R\$ 600,00 de R\$ 1.000,00'),
              )
              .evaluate()
              .isNotEmpty,
          descricao: 'barra da meta com R\$ 600,00 de R\$ 1.000,00',
        );
        await _voltar(tester);
        await _abrirAnalisador(tester, HomeAnalyzer.toInvest);
        final resumo = find.byKey(const Key('home-month-summary'));
        expect(
          find.descendant(of: resumo, matching: find.text('-R\$ 1.000,00')),
          findsWidgets,
        );
      },
    );

    await passo(
      'Fatura de R\$ 1.300,00 eleva previsão para R\$ 1.300,00',
      () async {
        await ia.chamarTool('update_card_invoice', <String, dynamic>{
          'cardId': cardId,
          'month': _mesIso(hoje),
          'actualCents': 130000,
          'status': 'pending',
        });
        await _voltar(tester);
        await _abrirAnalisador(tester, HomeAnalyzer.cards);
        final goals = find.byKey(const Key('goals-total'));
        await esperar(
          tester,
          () => find
              .descendant(
                of: goals,
                matching: find.text('R\$ 1.300,00 de R\$ 1.000,00'),
              )
              .evaluate()
              .isNotEmpty,
          descricao: 'barra da meta com R\$ 1.300,00 de R\$ 1.000,00',
        );
        await _voltar(tester);
        await _abrirAnalisador(tester, HomeAnalyzer.toInvest);
        final resumo = find.byKey(const Key('home-month-summary'));
        await esperar(
          tester,
          () => find
              .descendant(of: resumo, matching: find.text('-R\$ 1.300,00'))
              .evaluate()
              .isNotEmpty,
          descricao: 'previsão usando R\$ 1.300,00',
        );
      },
    );
  });

  fluxo(
    6,
    'Investimentos mostram o último valor informado, separado da projeção',
    (tester, passo) async {
      final hoje = MonthKey.current();

      await passo('Informar saldo investido duas vezes pela IA', () async {
        await _prepararApp(tester);
        final conta = await _criarContaLogada(tester);
        final ia = await ClienteIa.conectar(conta.idToken);
        await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
          'kind': 'income',
          'name': 'Renda Base E2E',
          'amountCents': 200000,
          'applyFrom': _mesIso(hoje),
        });
        await ia.chamarTool('update_investment_balance', <String, dynamic>{
          'month': _mesIso(hoje),
          'banks': const <Map<String, dynamic>>[
            <String, dynamic>{'name': 'XP E2E', 'amountCents': 1000000},
          ],
        });
        await ia.chamarTool('update_investment_balance', <String, dynamic>{
          'month': _mesIso(hoje),
          'banks': const <Map<String, dynamic>>[
            <String, dynamic>{'name': 'XP E2E', 'amountCents': 1500000},
          ],
        });
      });

      await passo(
        'Conferir último valor informado na aba Investimentos',
        () async {
          await _abrirAba(tester, 'Investimentos');
          final saldo = find.byKey(const Key('investment-balance'));
          await esperar(
            tester,
            () => saldo.evaluate().isNotEmpty,
            descricao: 'valor investido carregado',
          );
          expect(tester.widget<Text>(saldo).data, 'R\$ 15.000,00');
        },
      );

      await passo(
        'Avançar mês e conferir projeção separada do investido',
        () async {
          await tester.tap(find.byTooltip('Próximo mês'));
          final projectedCard = find.byKey(
            const Key('investment-projected-card'),
          );
          await esperar(
            tester,
            () => projectedCard.evaluate().isNotEmpty,
            descricao: 'card de projeção visível no mês futuro',
          );
          expect(
            tester
                .widget<Text>(find.byKey(const Key('investment-balance')))
                .data,
            'R\$ 15.000,00',
          );
          expect(
            tester
                .widget<Text>(find.byKey(const Key('investment-projected')))
                .data,
            'R\$ 17.000,00',
          );
          expect(
            find.descendant(of: projectedCard, matching: find.text('Projeção')),
            findsOneWidget,
          );
        },
      );
    },
  );

  fluxo(7, 'Desfazer uma mudança da IA pelo histórico', (tester, passo) async {
    final hoje = MonthKey.current();
    late String uid;
    late String mutationId;
    late String entryId;

    await passo(
      'Gravar lançamento avulso pela IA e ver no Mês atual',
      () async {
        await _prepararApp(tester);
        final conta = await _criarContaLogada(tester);
        uid = conta.uid;
        final ia = await ClienteIa.conectar(conta.idToken);
        final res = await ia.chamarTool('upsert_month_entry', <String, dynamic>{
          'month': _mesIso(hoje),
          'kind': 'expense',
          'name': 'Lanche Desfazer E2E',
          'plannedCents': 4500,
          'actualCents': 4500,
          'status': 'done',
        });
        mutationId = (res['mutation'] as Map<String, dynamic>)['id'] as String;
        entryId = (res['result'] as Map<String, dynamic>)['id'] as String;

        await _abrirAba(tester, 'Mês atual');
        await esperar(
          tester,
          () => find
              .byKey(const Key('one-off-expenses-tile'))
              .evaluate()
              .isNotEmpty,
          descricao: 'despesa avulsa aparecer no Mês atual',
        );
      },
    );

    await passo('Desfazer pelo histórico da IA', () async {
      await _abrirAba(tester, 'Início');
      await tester.tap(find.byKey(const Key('home-ai-history')));
      final undoBtn = find.byKey(Key('undo-mutation-$mutationId'));
      await esperar(
        tester,
        () => undoBtn.evaluate().isNotEmpty,
        descricao: 'botão desfazer no histórico',
      );
      await rolarAte(tester, undoBtn);
      await tester.tap(undoBtn);
      final confirmBtn = find.byKey(const Key('confirm-undo-mutation'));
      await esperar(
        tester,
        () => confirmBtn.evaluate().isNotEmpty,
        descricao: 'confirmação de desfazer',
      );
      await tester.tap(confirmBtn);
      await esperar(
        tester,
        () => find.text('Desfeita').evaluate().isNotEmpty,
        descricao: 'mudança marcada como desfeita',
      );
    });

    await passo('Confirmar que sumiu da tela e do Firestore', () async {
      await tester.tap(find.byType(BackButton));
      await assentar(tester);
      await _abrirAba(tester, 'Mês atual');
      await esperar(
        tester,
        () => find.byKey(const Key('one-off-expenses-tile')).evaluate().isEmpty,
        descricao: 'despesa removida do Mês atual',
      );
      final doc = await FirebaseFirestore.instance
          .doc(
            'users/$uid/reports/default/months/${hoje.value}/entries/$entryId',
          )
          .get(const GetOptions(source: Source.server));
      expect(doc.exists, isFalse);
    });
  });

  fluxo(9, 'Um usuário não vê os dados de outro', (tester, passo) async {
    final hoje = MonthKey.current();
    late String uidA;
    late String entryIdA;
    late ClienteIa iaB;

    await passo('Conta A grava lançamento pela IA', () async {
      await _prepararApp(tester);
      final contaA = await _criarContaLogada(tester);
      uidA = contaA.uid;
      final iaA = await ClienteIa.conectar(contaA.idToken);
      final res = await iaA.chamarTool('upsert_month_entry', <String, dynamic>{
        'month': _mesIso(hoje),
        'kind': 'income',
        'name': 'Segredo Conta A E2E',
        'plannedCents': 99000,
        'actualCents': 99000,
        'status': 'done',
      });
      entryIdA = (res['result'] as Map<String, dynamic>)['id'] as String;
      await _abrirAba(tester, 'Mês atual');
      await esperar(
        tester,
        () => find.text('Segredo Conta A E2E').evaluate().isNotEmpty,
        descricao: 'lançamento da conta A visível',
      );
    });

    await passo('Sair e entrar com a conta B sem ver dados de A', () async {
      await _sairPelaTela(tester);
      final hexB = _hexAleatorio();
      await _criarContaPelaTela(
        tester,
        email: 'e2e+$hexB@example.com',
        senha: 'SenhaE2e!$hexB',
      );
      await _abrirAba(tester, 'Mês atual');
      await assentar(tester, ciclos: 8);
      expect(find.text('Segredo Conta A E2E'), findsNothing);
      final tokenB = (await FirebaseAuth.instance.currentUser!.getIdToken(
        true,
      ))!;
      iaB = await ClienteIa.conectar(tokenB);
    });

    await passo(
      'Confirmar bloqueio no Firestore e no MCP para conta B',
      () async {
        final docRef = FirebaseFirestore.instance.doc(
          'users/$uidA/reports/default/months/${hoje.value}/entries/$entryIdA',
        );
        try {
          await docRef.get(const GetOptions(source: Source.server));
          fail('Conta B não poderia ler dados da conta A.');
        } on FirebaseException catch (e) {
          expect(e.code, 'permission-denied');
        }

        try {
          await FirebaseFirestore.instance
              .doc('users/$uidA/reports/default')
              .set(<String, Object>{'name': 'Invadido'});
          fail('Conta B não poderia escrever em dados da conta A.');
        } on FirebaseException catch (e) {
          expect(e.code, 'permission-denied');
        }

        final detailsB = await iaB.chamarTool(
          'get_month_details',
          <String, dynamic>{'month': _mesIso(hoje)},
        );
        expect(jsonEncode(detailsB), isNot(contains('Segredo Conta A E2E')));
      },
    );
  });

  fluxo(11, 'Excluir a conta apaga os dados', (tester, passo) async {
    final hoje = MonthKey.current();
    final hex = _hexAleatorio();
    final email = 'e2e+$hex@example.com';
    final senha = 'SenhaE2e!$hex';
    late String uid;
    late ClienteIa ia;

    await passo('Criar conta e gravar lançamento pela IA', () async {
      await _prepararApp(tester);
      await _criarContaPelaTela(tester, email: email, senha: senha);
      final user = FirebaseAuth.instance.currentUser!;
      uid = user.uid;
      ia = await ClienteIa.conectar((await user.getIdToken(true))!);
      await ia.chamarTool('upsert_month_entry', <String, dynamic>{
        'month': _mesIso(hoje),
        'kind': 'income',
        'name': 'Dado Excluir E2E',
        'plannedCents': 12300,
        'actualCents': 12300,
        'status': 'done',
      });
    });

    await passo('Excluir conta pela tela de Configurações', () async {
      await _abrirAba(tester, 'Configurações');
      final excluir = find.byKey(const Key('settings-delete-account'));
      await rolarAte(tester, excluir);
      await tester.tap(excluir);
      final confirmar = find.byKey(const Key('confirm-delete-account'));
      await esperar(
        tester,
        () => confirmar.evaluate().isNotEmpty,
        descricao: 'diálogo de confirmação de exclusão',
      );
      await tester.tap(confirmar);
      await esperar(
        tester,
        () => find.byKey(const Key('auth-email')).evaluate().isNotEmpty,
        descricao: 'volta à tela de entrada após excluir conta',
      );
    });

    await passo(
      'Conferir login bloqueado, Firestore limpo e token MCP 401',
      () async {
        await _entrarPelaTela(tester, email: email, senha: senha);
        await esperar(
          tester,
          () => find.text('E-mail ou senha inválidos.').evaluate().isNotEmpty,
          descricao: 'erro ao entrar com conta excluída',
        );

        final userDoc = await _getFirestoreAdmin('users/$uid');
        expect(userDoc.status, 404);

        final reportsCol = await _getFirestoreAdmin('users/$uid/reports');
        if (reportsCol.status == 200) {
          final decoded = jsonDecode(reportsCol.body) as Map<String, dynamic>;
          expect(decoded['documents'], anyOf(isNull, isEmpty));
        } else {
          expect(reportsCol.status, 404);
        }

        expect(await ia.statusToolsList(), 401);
      },
    );
  });

  fluxo(12, 'Conta fixa paga de novo: a IA pergunta e registra adiantado', (
    tester,
    passo,
  ) async {
    late ClienteIa ia;
    late String entryId;
    final hoje = MonthKey.current();
    final proximo = hoje.next;

    Finder linha(String nome) =>
        find.ancestor(of: find.text(nome), matching: find.byType(FlowTile));

    await passo('Criar a conta fixa e marcar como paga', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      ia = await ClienteIa.conectar(conta.idToken);
      await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
        'kind': 'expense',
        'name': 'Internet E2E',
        'amountCents': 9900,
        'dueDay': 15,
        'applyFrom': _mesIso(hoje),
      });
      final details = await ia.chamarTool(
        'get_month_details',
        <String, dynamic>{'month': _mesIso(hoje)},
      );
      entryId =
          ((details['expenses'] as List<dynamic>).single as Map)['id']
              as String;
      await ia.chamarTool('mark_entry_status', <String, dynamic>{
        'month': _mesIso(hoje),
        'entryId': entryId,
        'status': 'done',
        'actualCents': 9900,
      });
    });

    late Map<String, dynamic> pergunta;
    await passo('Pagar de novo vira avulsa e devolve a pergunta', () async {
      final res = await ia.chamarTool('import_transactions', <String, dynamic>{
        'items': <Map<String, dynamic>>[
          {
            'date': _diaIso(DateTime.now()),
            'description': 'INTERNET E2E',
            'amountCents': 10500,
            'kind': 'expense',
          },
        ],
      });
      pergunta = (res['questions'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .singleWhere((q) => q['reason'] == 'fixed_paid_again');
      final details = await ia.chamarTool(
        'get_month_details',
        <String, dynamic>{'month': _mesIso(hoje)},
      );
      expect((details['oneOffExpenses'] as Map)['totalCents'], 10500);
      expect(
        (details['expenses'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .singleWhere((e) => e['id'] == entryId)['actualCents'],
        9900,
      );
    });

    await passo('Responder que adiantou a do mês seguinte', () async {
      await ia.chamarTool('answer_question', <String, dynamic>{
        'questionId': pergunta['id'],
        'answer': 'early',
      });
      await _abrirAba(tester, 'Mês atual');
      final saldo = find.byKey(const Key('month-current-balance'));
      await rolarAte(tester, saldo);
      await esperar(
        tester,
        () => find
            .descendant(of: saldo, matching: find.textContaining('204,00'))
            .evaluate()
            .isNotEmpty,
        descricao: 'os dois pagamentos contando no mês em que saíram',
      );
    });

    await passo('No mês seguinte a conta aparece como já paga', () async {
      await tester.tap(find.byTooltip('Próximo mês').first);
      await esperar(
        tester,
        () => find
            .descendant(
              of: linha('Internet E2E'),
              matching: find.textContaining('Já paga em ${hoje.label}'),
            )
            .evaluate()
            .isNotEmpty,
        descricao: 'conta já paga em ${hoje.label}',
      );
      expect(find.text(proximo.label), findsWidgets);
      expect(
        find.descendant(
          of: linha('Internet E2E'),
          matching: find.text('R\$ 0,00'),
        ),
        findsOneWidget,
      );
    });
  });

  fluxo(13, 'Mês atual mostra a fatura real por banco, sem a meta', (
    tester,
    passo,
  ) async {
    final hoje = MonthKey.current();

    await passo('Criar dois cartões do mesmo banco com fatura', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      final ia = await ClienteIa.conectar(conta.idToken);
      for (final (nome, meta, gasto) in [
        ('Cartao Um E2E', 100000, 12000),
        ('Cartao Dois E2E', 80000, 5000),
      ]) {
        final res = await ia.chamarTool('upsert_card', <String, dynamic>{
          'nickname': nome,
          'goalCents': meta,
          'bank': 'Banco E2E',
          'applyFrom': _mesIso(hoje),
        });
        await ia.chamarTool('update_card_invoice', <String, dynamic>{
          'cardId': (res['result'] as Map<String, dynamic>)['id'],
          'month': _mesIso(hoje),
          'actualCents': gasto,
          'status': 'pending',
        });
      }
    });

    await passo('Conferir uma linha só, com o valor real', () async {
      await _abrirAba(tester, 'Mês atual');
      final linha = find.ancestor(
        of: find.text('Banco E2E'),
        matching: find.byType(FlowTile),
      );
      await esperar(
        tester,
        () => find
            .descendant(of: linha, matching: find.text('R\$ 170,00'))
            .evaluate()
            .isNotEmpty,
        descricao: 'fatura do banco com R\$ 170,00',
      );
      expect(find.textContaining('1.800,00'), findsNothing);
      expect(find.textContaining('1.000,00'), findsNothing);
      expect(find.textContaining(RegExp('[Mm]eta')), findsNothing);
    });
  });

  fluxo(14, 'Analisadores do Início: abrir, esconder e mudar a ordem', (
    tester,
    passo,
  ) async {
    late String uid;
    final hoje = MonthKey.current();
    final spendable = find.byKey(const Key('analyzer-card-spendable'));

    Future<Map<String, dynamic>> prefsGravadas() async {
      final doc = await FirebaseFirestore.instance
          .doc('users/$uid/preferences/ui')
          .get(const GetOptions(source: Source.server));
      return (doc.data()?['homeAnalyzers'] as Map<String, dynamic>?) ??
          <String, dynamic>{};
    }

    await passo('Gravar dados e abrir um analisador', () async {
      await _prepararApp(tester);
      final conta = await _criarContaLogada(tester);
      uid = conta.uid;
      final ia = await ClienteIa.conectar(conta.idToken);
      final res = await ia.chamarTool('upsert_card', <String, dynamic>{
        'nickname': 'Cartao E2E',
        'goalCents': 100000,
        'applyFrom': _mesIso(hoje),
      });
      await ia.chamarTool('update_card_invoice', <String, dynamic>{
        'cardId': (res['result'] as Map<String, dynamic>)['id'],
        'month': _mesIso(hoje),
        'actualCents': 40000,
        'status': 'pending',
      });
      await esperar(
        tester,
        () => find
            .descendant(of: spendable, matching: find.text('R\$ 600,00'))
            .evaluate()
            .isNotEmpty,
        descricao: 'quanto ainda posso gastar com R\$ 600,00',
      );
      await _abrirAnalisador(tester, HomeAnalyzer.spendable);
      expect(find.byKey(const Key('organize-with-ai')), findsOneWidget);
      await _voltar(tester);
    });

    await passo('Esconder pelo card e conferir que ficou gravado', () async {
      await tester.tap(find.byKey(const Key('hide-spendable')));
      await esperar(
        tester,
        () => spendable.evaluate().isEmpty,
        descricao: 'card escondido',
      );
      await assentar(tester, ciclos: 10);
      expect((await prefsGravadas())['hidden'], ['spendable']);
    });

    await passo('Mudar a ordem e restaurar nas Configurações', () async {
      await _abrirAba(tester, 'Configurações');
      final abrir = find.byKey(const Key('settings-analyzers'));
      await rolarAte(tester, abrir);
      await tester.tap(abrir);
      await assentar(tester);
      final alca = find.byKey(const Key('drag-momentQuestion'));
      final gesto = await tester.startGesture(tester.getCenter(alca));
      await tester.pump(const Duration(milliseconds: 200));
      for (var i = 0; i < 10; i++) {
        await gesto.moveBy(const Offset(0, 14));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesto.up();
      await assentar(tester, ciclos: 10);
      final order = (await prefsGravadas())['order'] as List<dynamic>;
      expect(order.first, 'spendable');

      await tester.tap(find.byKey(const Key('restore-analyzers')));
      await assentar(tester, ciclos: 10);
      await _voltar(tester);
      await _abrirAba(tester, 'Início');
      await esperar(
        tester,
        () => spendable.evaluate().isNotEmpty,
        descricao: 'card de volta ao Início',
      );
    });

    await passo('Regras do banco recusam campo desconhecido', () async {
      final doc = FirebaseFirestore.instance.doc('users/$uid/preferences/ui');
      await expectLater(
        doc.update(<String, dynamic>{
          'homeAnalyzers': <String, dynamic>{'outro': 1},
        }),
        throwsA(isA<FirebaseException>()),
      );
    });
  });

  fluxo(15, 'Extrato: receita em partes soma no item fixo e Pix vira avulsa', (
    tester,
    passo,
  ) async {
    late ClienteIa ia;
    final hoje = MonthKey.current();
    final extrato = <String, dynamic>{
      'items': <Map<String, dynamic>>[
        for (final (id, nome, valor, tipo) in [
          ('e2e:1', 'SALARIO E2E', 100000, 'income'),
          ('e2e:2', 'SALARIO E2E', 50000, 'income'),
          ('e2e:3', 'Pix Feira E2E', 3000, 'expense'),
        ])
          {
            'date': _diaIso(DateTime.now()),
            'description': nome,
            'amountCents': valor,
            'kind': tipo,
            'externalId': id,
          },
      ],
    };

    await passo(
      'Criar a receita fixa e importar o extrato duas vezes',
      () async {
        await _prepararApp(tester);
        final conta = await _criarContaLogada(tester);
        ia = await ClienteIa.conectar(conta.idToken);
        await ia.chamarTool('upsert_recurring_item', <String, dynamic>{
          'kind': 'income',
          'name': 'Salário E2E',
          'amountCents': 200000,
          'applyFrom': _mesIso(hoje),
        });
        final res = await ia.chamarTool('import_transactions', extrato);
        expect((res['result'] as Map)['matchedCount'], 2);
        expect((res['result'] as Map)['importedCount'], 1);
        expect(res['questions'], isEmpty);
        final repetido = await ia.chamarTool('import_transactions', extrato);
        expect((repetido['result'] as Map)['duplicateCount'], 3);
      },
    );

    await passo('Mês atual conta só o que entrou', () async {
      await _abrirAba(tester, 'Mês atual');
      final linha = find.ancestor(
        of: find.text('Salário E2E'),
        matching: find.byType(FlowTile),
      );
      await esperar(
        tester,
        () => find
            .descendant(of: linha, matching: find.textContaining('1.500,00'))
            .evaluate()
            .isNotEmpty,
        descricao: 'as duas partes somadas na receita fixa',
      );
      final saldo = find.byKey(const Key('month-current-balance'));
      await rolarAte(tester, saldo);
      expect(
        find.descendant(of: saldo, matching: find.textContaining('1.470,00')),
        findsOneWidget,
      );
    });
  });
}
