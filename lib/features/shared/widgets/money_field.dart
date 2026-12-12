import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';

/// Máscara de moeda: os dígitos entram pela direita, a partir dos centavos
/// (1, 2, 3, 4 → R$ 0,01, R$ 0,12, R$ 1,23, R$ 12,34). Apagar desfaz da direita.
class CurrencyInputFormatter extends TextInputFormatter {
  const CurrencyInputFormatter();

  /// Até R$ 9.999.999.999,99.
  static const maxDigits = 12;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > maxDigits) return oldValue;

    // Apagar em "R$ 0,00" esvazia o campo.
    final isBackspace =
        newValue.text.length < oldValue.text.length &&
        oldValue.text.startsWith(newValue.text);
    if (isBackspace && parseCents(oldValue.text) == 0) {
      return TextEditingValue.empty;
    }

    final text = formatCents(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Único campo de valor em reais do app. O texto inicial do `controller` vem
/// de `formatCents` e o valor digitado é lido com `parseCents`.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    this.label = 'Valor',
    this.allowEmpty = false,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final bool allowEmpty;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      style: AppTypography.moneyMedium(context.appColors.textPrimary),
      // O cursor fica sempre no fim: a edição é só pela direita.
      enableInteractiveSelection: false,
      decoration: InputDecoration(labelText: label, hintText: 'R\$ 0,00'),
      keyboardType: TextInputType.number,
      inputFormatters: const [CurrencyInputFormatter()],
      validator: (v) {
        if ((v == null || v.isEmpty) && allowEmpty) return null;
        return parseCents(v ?? '') == null ? 'Informe um valor' : null;
      },
    );
  }
}
