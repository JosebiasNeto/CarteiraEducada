import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Passo = Future<void> Function(
  String titulo,
  Future<void> Function() acao,
);

const _evidenciasBase = String.fromEnvironment('EVIDENCIAS');

Future<void> _notificar(String caminho, Map<String, String> query) async {
  if (_evidenciasBase.isEmpty) return;
  final base = Uri.parse(_evidenciasBase);
  final uri = base.replace(
    path: caminho,
    queryParameters: query.isEmpty ? null : query,
  );
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final req = await client.getUrl(uri).timeout(const Duration(seconds: 25));
    final res = await req.close().timeout(const Duration(seconds: 25));
    await res.drain<void>();
  } catch (_) {
    // Falha no servidor auxiliar de evidências nunca derruba o teste.
  } finally {
    client.close(force: true);
  }
}

/// Executa um número limitado de ciclos de renderização sem travar em animações infinitas.
Future<void> assentar(WidgetTester tester, {int ciclos = 5}) async {
  for (var i = 0; i < ciclos; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Aguarda `condicao()` virar verdadeira usando `pump` em laço com prazo fixo.
Future<void> esperar(
  WidgetTester tester,
  bool Function() condicao, {
  Duration prazo = const Duration(seconds: 20),
  String? descricao,
}) async {
  final limite = DateTime.now().add(prazo);
  while (DateTime.now().isBefore(limite)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (condicao()) return;
  }
  if (condicao()) return;
  final naTela = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .nonNulls
      .take(12)
      .join(' | ');
  fail(
    'Tempo esgotado (${prazo.inSeconds}s) esperando: '
    '${descricao ?? 'condição'}. Na tela: $naTela',
  );
}

/// Rola a tela até que `alvo` fique visível, quando houver uma lista/rolagem.
Future<void> rolarAte(
  WidgetTester tester,
  Finder alvo, {
  Finder? scrollable,
}) async {
  if (alvo.evaluate().isNotEmpty) {
    try {
      await tester.ensureVisible(alvo.first);
      await assentar(tester, ciclos: 3);
      return;
    } catch (_) {
      // Se ainda não estiver acessível, tenta arrastar abaixo.
    }
  }
  final lista = scrollable ?? find.byType(Scrollable).last;
  if (lista.evaluate().isEmpty) return;
  try {
    await tester.dragUntilVisible(
      alvo,
      lista,
      const Offset(0, -240),
      maxIteration: 20,
    );
    await assentar(tester, ciclos: 3);
  } catch (_) {
    // Deixa a asserção seguinte reportar a ausência se o widget não existir.
  }
}

/// Registra um fluxo E2E com início, passos e fim enviados ao auxiliar de evidências.
void fluxo(
  int numero,
  String nome,
  Future<void> Function(WidgetTester tester, Passo passo) corpo,
) {
  testWidgets('$numero. $nome', (tester) async {
    await _notificar('/inicio', <String, String>{
      'fluxo': '$numero',
      'nome': nome,
    });
    var resultado = 'passou';
    String? erro;

    Future<void> passo(String titulo, Future<void> Function() acao) async {
      await acao();
      await assentar(tester);
      await _notificar('/passo', <String, String>{'titulo': titulo});
    }

    try {
      await corpo(tester, passo);
    } catch (e) {
      resultado = 'falhou';
      erro = e.toString().split('\n').first;
      rethrow;
    } finally {
      await _notificar('/fim', <String, String>{
        'resultado': resultado,
        'erro': ?erro,
      });
    }
  });
}
