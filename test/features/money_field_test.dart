import 'package:carteira_educada/core/money/money.dart';
import 'package:carteira_educada/features/shared/widgets/money_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _formatter = CurrencyInputFormatter();

TextEditingValue _value(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

String _type(String current, String key) =>
    _formatter.formatEditUpdate(_value(current), _value('$current$key')).text;

String _backspace(String current) => _formatter
    .formatEditUpdate(
      _value(current),
      _value(current.substring(0, current.length - 1)),
    )
    .text;

void main() {
  group('CurrencyInputFormatter', () {
    test('digitar preenche a partir dos centavos', () {
      final seen = <String>[];
      var text = '';
      for (final key in ['1', '2', '3', '4', '5', '6']) {
        seen.add(text = _type(text, key));
      }
      expect(seen, [
        'R\$ 0,01',
        'R\$ 0,12',
        'R\$ 1,23',
        'R\$ 12,34',
        'R\$ 123,45',
        'R\$ 1.234,56',
      ]);
    });

    test('apagar desfaz da direita até esvaziar', () {
      final seen = <String>[];
      var text = 'R\$ 12,34';
      while (text.isNotEmpty) {
        seen.add(text = _backspace(text));
      }
      expect(seen, ['R\$ 1,23', 'R\$ 0,12', 'R\$ 0,01', 'R\$ 0,00', '']);
    });

    test('zero é um valor e não acumula zeros à esquerda', () {
      expect(_type('', '0'), 'R\$ 0,00');
      expect(_type('R\$ 0,00', '0'), 'R\$ 0,00');
      expect(_type('R\$ 0,00', '5'), 'R\$ 0,05');
    });

    test('ignora o que não é dígito e o que passa do tamanho máximo', () {
      expect(_type('R\$ 0,12', ','), 'R\$ 0,12');
      expect(_type('', 'a'), '');
      expect(_type('R\$ 9.999.999.999,99', '9'), 'R\$ 9.999.999.999,99');
    });

    test('o cursor fica no fim', () {
      final v = _formatter.formatEditUpdate(_value(''), _value('123456'));
      expect(v.selection, TextSelection.collapsed(offset: v.text.length));
    });
  });

  testWidgets('MoneyField: teclado numérico, edição pela direita e leitura', (
    tester,
  ) async {
    final controller = TextEditingController(text: formatCents(123456));
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MoneyField(controller: controller)),
      ),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).keyboardType,
      TextInputType.number,
    );

    // Tocar no começo do texto não tira o cursor do fim.
    await tester.tapAt(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(2, 8),
    );
    await tester.pump();
    expect(controller.selection.baseOffset, controller.text.length);

    tester.testTextInput.updateEditingValue(_value('R\$ 1.234,567'));
    await tester.pump();
    expect(controller.text, 'R\$ 12.345,67');
    expect(parseCents(controller.text), 1234567);
  });
}
