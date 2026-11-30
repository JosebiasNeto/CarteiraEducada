/// Dinheiro é sempre inteiro em centavos. Estas funções formatam e leem
/// valores em reais (pt-BR) sem `double`.
library;

/// Formata centavos como `R$ 1.234,56` (negativos como `-R$ 1.234,56`).
String formatCents(int cents, {bool withSymbol = true}) {
  final negative = cents < 0;
  final abs = cents.abs();
  final reais = abs ~/ 100;
  final centavos = (abs % 100).toString().padLeft(2, '0');
  final digits = reais.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  final number = '$buffer,$centavos';
  final text = withSymbol ? 'R\$ $number' : number;
  return negative ? '-$text' : text;
}

/// Lê um valor digitado em reais (`1.234,56`, `1234,5`, `R$ 10`, `-5,00`)
/// e devolve centavos. Devolve `null` se o texto não for um valor válido.
int? parseCents(String input) {
  var text = input.trim().replaceAll('R\$', '').replaceAll(' ', '');
  if (text.isEmpty) return null;
  var negative = false;
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1);
  }
  String intPart;
  var fracPart = '';
  final comma = text.lastIndexOf(',');
  if (comma >= 0) {
    intPart = text.substring(0, comma).replaceAll('.', '');
    fracPart = text.substring(comma + 1);
  } else {
    intPart = text.replaceAll('.', '');
  }
  if (intPart.isEmpty) intPart = '0';
  if (!RegExp(r'^\d+$').hasMatch(intPart)) return null;
  if (fracPart.isNotEmpty && !RegExp(r'^\d{1,2}$').hasMatch(fracPart)) {
    return null;
  }
  final cents = int.parse(intPart) * 100 + int.parse(fracPart.padRight(2, '0'));
  return negative ? -cents : cents;
}

/// Texto para preencher um campo de edição (`1234,56`, sem símbolo e sem
/// separador de milhar).
String centsToInput(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final text = '${abs ~/ 100},${(abs % 100).toString().padLeft(2, '0')}';
  return negative ? '-$text' : text;
}
