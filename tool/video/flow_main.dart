// Entrada que dirige o app real (com os dados fictícios de
// tool/screenshots/seed_main.dart) para gravar o vídeo "meta por cartão".
// Uso: flutter run -t tool/video/flow_main.dart -d <simulador>
// Não é usada pelo app em produção. Os toques são eventos de ponteiro reais.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:carteira_educada/features/shared/widgets/money_field.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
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

bool Function(Element) _text(String s) => (e) {
  final w = e.widget;
  return w is Text && (w.data ?? '').startsWith(s);
};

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

Future<void> typeDigits(String digits) async {
  final field = await _wait(
    (e) => e.widget is EditableText,
    'campo de valor',
  );
  final c = (field.widget as EditableText).controller;
  // O campo já traz a fatura atual: apaga antes, como a pessoa faria.
  while (c.text.isNotEmpty) {
    final old = c.value;
    c.value = const CurrencyInputFormatter().formatEditUpdate(
      old,
      old.copyWith(text: old.text.substring(0, old.text.length - 1)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 90));
  }
  for (final d in digits.split('')) {
    final old = c.value;
    c.value = const CurrencyInputFormatter().formatEditUpdate(
      old,
      old.copyWith(text: old.text + d),
    );
    await Future<void>.delayed(const Duration(milliseconds: 380));
  }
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
  // Espera o sinal do script de gravação (arquivo criado fora do app).
  while (!File('/tmp/ce_go').existsSync()) {
    await pause(0.2);
  }
  mark('inicio');
  await pause(1.5);
  // 1) Início: metas dos cartões.
  await tap(_text('Azulzinho'), 'barra Azulzinho');
  mark('abre-fatura-azul');
  await pause(1.8);
  await typeDigits('135000');
  mark('digitou-azul');
  await pause(1.4);
  await tap(_key('card-save-actual'), 'Salvar');
  mark('salvou-azul');
  await pause(2.4);
  await tap(_text('Roxinho'), 'barra Roxinho');
  mark('abre-fatura-roxo');
  await pause(1.8);
  await tap(_key('card-confirm-paid'), 'Salvar como paga');
  mark('pagou-roxo');
  await pause(3);
  mark('fim');
}
