// Entrada que dirige o app real (com o Modo Demonstração de seed_main.dart)
// para gravar fluxos de demonstração do Carteira Educada v2.
// Uso: flutter run -t tool/video/flow_main.dart -d <simulador>
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../screenshots/seed_main.dart' as seed;

int _pointer = 1;

Element? _find(bool Function(Element) test) {
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    if (test(e)) {
      found = e;
      return;
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return found;
}

Future<Element> _wait(bool Function(Element) test, String what) async {
  for (var i = 0; i < 100; i++) {
    final e = _find(test);
    if (e != null) return e;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  throw StateError('não achei: $what');
}

bool Function(Element) _key(String k) => (e) => e.widget.key == Key(k);

Future<void> _tapAt(Offset p) async {
  final b = GestureBinding.instance;
  final id = _pointer++;
  b.handlePointerEvent(PointerAddedEvent(position: p, pointer: id));
  b.handlePointerEvent(PointerDownEvent(position: p, pointer: id));
  await Future<void>.delayed(const Duration(milliseconds: 90));
  b.handlePointerEvent(PointerUpEvent(position: p, pointer: id));
}

Future<void> tap(bool Function(Element) test, String what) async {
  final e = await _wait(test, what);
  final box = e.renderObject! as RenderBox;
  await _tapAt(box.localToGlobal(box.size.center(Offset.zero)));
}

Future<void> pause(double s) =>
    Future<void>.delayed(Duration(milliseconds: (s * 1000).round()));

void mark(String m) =>
    debugPrint('FLOWMARK $m ${DateTime.now().millisecondsSinceEpoch}');

Future<void> main() async {
  await seed.main();
  unawaited(_flow());
}

Future<void> _flow() async {
  final views = ui.PlatformDispatcher.instance.views;
  debugPrint('views=${views.length}');
  while (!File('/tmp/ce_go').existsSync()) {
    await pause(0.2);
  }
  mark('inicio');
  await pause(1.5);
  await tap(_key('home-connect-ai'), 'Conectar IA');
  mark('conectar-ia');
  await pause(2.0);
  await tap(_key('copy-mcp-url'), 'Copiar URL MCP');
  mark('copiou-url');
  await pause(2.0);
  mark('fim');
}
