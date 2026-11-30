import 'package:carteira_educada/core/money/money.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatCents', () {
    test('formata em reais com milhar e centavos', () {
      expect(formatCents(0), 'R\$ 0,00');
      expect(formatCents(5), 'R\$ 0,05');
      expect(formatCents(123456), 'R\$ 1.234,56');
      expect(formatCents(100000000), 'R\$ 1.000.000,00');
      expect(formatCents(-150000), '-R\$ 1.500,00');
      expect(formatCents(1990, withSymbol: false), '19,90');
    });
  });

  group('parseCents', () {
    test('lê formatos comuns', () {
      expect(parseCents('19,90'), 1990);
      expect(parseCents('1.234,56'), 123456);
      expect(parseCents('R\$ 10'), 1000);
      expect(parseCents('10,5'), 1050);
      expect(parseCents('-5,00'), -500);
      expect(parseCents(',50'), 50);
    });

    test('rejeita texto inválido', () {
      expect(parseCents(''), isNull);
      expect(parseCents('abc'), isNull);
      expect(parseCents('1,234'), isNull);
    });

    test('ida e volta com centsToInput', () {
      for (final v in [0, 1, 99, 100, 123456, -4200]) {
        expect(parseCents(centsToInput(v)), v);
      }
    });
  });

  group('MonthKey', () {
    test('navega entre meses e anos', () {
      expect(const MonthKey(2026, 12).next, const MonthKey(2027, 1));
      expect(const MonthKey(2027, 1).previous, const MonthKey(2026, 12));
      expect(MonthKey.fromInt(202612).value, 202612);
    });

    test('dias 29 a 31 viram o último dia do mês', () {
      expect(const MonthKey(2026, 2).clampDay(31), 28);
      expect(const MonthKey(2028, 2).clampDay(30), 29);
      expect(const MonthKey(2026, 4).clampDay(31), 30);
      expect(const MonthKey(2026, 1).clampDay(31), 31);
    });

    test('rótulo em português e intervalo', () {
      expect(const MonthKey(2026, 3).label, 'março de 2026');
      expect(
        const MonthKey(2026, 11).rangeTo(const MonthKey(2027, 1)).length,
        3,
      );
      expect(
        const MonthKey(2026, 11).rangeTo(const MonthKey(2026, 10)),
        isEmpty,
      );
    });
  });
}
