// Entrada que dirige o app real (dados fictícios de seed_main.dart) para
// gerar as capturas das lojas. Cada tela fica pronta, avisa por arquivo em
// /tmp/ce_shots e espera o script externo tirar a captura (simctl).
// Uso: flutter run -t tool/screenshots/shots_main.dart -d <simulador>
// Não é usada pelo app em produção.
import 'dart:async';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'seed_main.dart' as seed;

int _pointer = 1;
const _dir = '/tmp/ce_shots/run3';

Future<void> pause(double s) =>
    Future<void>.delayed(Duration(milliseconds: (s * 1000).round()));

List<Element> _all(bool Function(Element) test) {
  final out = <Element>[];
  void visit(Element e) {
    if (test(e)) out.add(e);
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return out;
}

Future<void> _tapAt(Offset p) async {
  final b = GestureBinding.instance;
  final id = _pointer++;
  b.handlePointerEvent(PointerAddedEvent(position: p, pointer: id));
  b.handlePointerEvent(PointerDownEvent(position: p, pointer: id));
  await pause(0.09);
  b.handlePointerEvent(PointerUpEvent(position: p, pointer: id));
}

/// Toca no texto exato mais baixo da tela (rótulo da barra de abas).
Future<void> tapBottom(String label) async {
  for (var i = 0; i < 100; i++) {
    final hits = _all((e) => e.widget is Text && (e.widget as Text).data == label);
    if (hits.isNotEmpty) {
      Offset? best;
      for (final e in hits) {
        final box = e.renderObject! as RenderBox;
        final c = box.localToGlobal(box.size.center(Offset.zero));
        if (best == null || c.dy > best.dy) best = c;
      }
      await _tapAt(best!);
      return;
    }
    await pause(0.1);
  }
  throw StateError('não achei: $label');
}

bool visibleStarts(String prefix) {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final h = view.physicalSize.height / view.devicePixelRatio;
  for (final e in _all((e) =>
      e.widget is Text && ((e.widget as Text).data ?? '').startsWith(prefix))) {
    final box = e.renderObject! as RenderBox;
    final c = box.localToGlobal(box.size.center(Offset.zero));
    if (c.dy > 0 && c.dy < h - 40) return true;
  }
  return false;
}

Future<void> tapStarts(String prefix) async {
  for (var i = 0; i < 100; i++) {
    final hits = _all(
      (e) => e.widget is Text && ((e.widget as Text).data ?? '').startsWith(prefix),
    );
    if (hits.isNotEmpty) {
      final box = hits.first.renderObject! as RenderBox;
      await _tapAt(box.localToGlobal(box.size.center(Offset.zero)));
      return;
    }
    await pause(0.1);
  }
  throw StateError('não achei: $prefix');
}

Future<void> shot(String name) async {
  await pause(1.2);
  File('$_dir/ready_$name').writeAsStringSync('1');
  while (!File('$_dir/ack_$name').existsSync()) {
    await pause(0.2);
  }
}

Future<void> main() async {
  await seed.main();
  unawaited(_flow());
}

Future<void> _flow() async {
  Directory(_dir).createSync(recursive: true);
  while (!File('$_dir/go').existsSync()) {
    await pause(0.2);
  }
  await pause(1.5);
  await shot('01-inicio');
  await tapBottom('Mês atual');
  await shot('02-mes');
  await tapBottom('Mês base');
  await shot('03-mes-base');
  await tapBottom('Investimentos');
  await shot('04-investimentos');
  await tapBottom('Configurações');
  await shot('05-configuracoes');
  if (!visibleStarts('Sobre e privacidade')) await scrollDown();
  await pause(0.8);
  await tapStarts('Sobre e privacidade');
  await shot('06-meta-cartao');
  File('$_dir/done').writeAsStringSync('1');
}

Future<void> scrollDown() async {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final size = view.physicalSize / view.devicePixelRatio;
  final start = Offset(size.width / 2, size.height * 0.72);
  final b = GestureBinding.instance;
  final id = _pointer++;
  b.handlePointerEvent(PointerDownEvent(position: start, pointer: id));
  for (var i = 1; i <= 12; i++) {
    await pause(0.016);
    b.handlePointerEvent(PointerMoveEvent(
      position: start.translate(0, -size.height * 0.03 * i),
      pointer: id,
      delta: Offset(0, -size.height * 0.03),
    ));
  }
  b.handlePointerEvent(PointerUpEvent(
    position: start.translate(0, -size.height * 0.36),
    pointer: id,
  ));
}
