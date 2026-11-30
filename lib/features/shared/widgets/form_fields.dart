import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/money/money.dart';

/// Campo de valor em reais. Lê e escreve centavos.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    this.label = 'Valor (R\$)',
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
      decoration: InputDecoration(labelText: label, prefixText: 'R\$ '),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: (v) {
        if ((v == null || v.trim().isEmpty) && allowEmpty) return null;
        return parseCents(v ?? '') == null ? 'Informe um valor' : null;
      },
    );
  }
}

/// Campo de dia do mês (1 a 31). Vazio é permitido quando `required` é falso.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.controller,
    this.label = 'Dia',
    this.required = false,
  });

  final TextEditingController controller;
  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      validator: (v) {
        if (v == null || v.isEmpty) return required ? 'Informe o dia' : null;
        final d = int.tryParse(v);
        return d == null || d < 1 || d > 31 ? 'Dia entre 1 e 31' : null;
      },
    );
  }
}

int? parseDay(String text) => int.tryParse(text.trim());

/// Abre um formulário em bottom sheet que acompanha o teclado.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            builder(context),
          ],
        ),
      ),
    ),
  );
}

/// Linha "rótulo ........ valor".
class ValueRow extends StatelessWidget {
  const ValueRow(
    this.label,
    this.cents, {
    super.key,
    this.bold = false,
    this.color,
  });

  final String label;
  final int cents;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatCents(cents), style: style),
        ],
      ),
    );
  }
}

/// Cor de saldo: verde para positivo, vermelho para negativo.
Color balanceColor(BuildContext context, int cents) {
  final cs = Theme.of(context).colorScheme;
  if (cents < 0) return cs.error;
  return Colors.green.shade700;
}
