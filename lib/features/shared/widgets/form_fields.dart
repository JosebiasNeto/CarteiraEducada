import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/money/money.dart';

export 'money_field.dart';

/// O dia do pagamento não entra nas contas: quem quiser, anota no nome.
const dueDateHint =
    'Se quiser, anote o dia do vencimento aqui. Ele não entra nas contas.';

/// Abre um formulário em bottom sheet que acompanha o teclado.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => Padding(
      // Acima do teclado ou, sem ele, dos botões de navegação do sistema.
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom:
            math.max(
              MediaQuery.viewInsetsOf(context).bottom,
              MediaQuery.viewPaddingOf(context).bottom,
            ) +
            20,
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

/// Cartão só com o nome e o total, sem expandir.
class TotalCard extends StatelessWidget {
  const TotalCard(this.label, this.cents, {super.key});

  final String label;
  final int cents;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: ValueRow(label, cents, bold: true),
    ),
  );
}
