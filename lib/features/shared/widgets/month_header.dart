import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../home/store/month_store.dart';

/// `‹ dezembro de 2026 ›` com atalho "Hoje" e a faixa de estado do mês.
class MonthHeader extends StatelessWidget {
  const MonthHeader({super.key, required this.store});

  final MonthStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Watch((context) {
      final month = store.selectedMonth.value;
      final (String? badge, Color? color) = store.isClosed.value
          ? ('Fechado', cs.secondaryContainer)
          : store.isProjection.value
          ? ('Projeção · editar grava o mês', cs.tertiaryContainer)
          : store.isFuture.value
          ? ('Mês futuro programado', cs.tertiaryContainer)
          : store.isCurrent.value
          ? (null, null)
          : ('Mês passado aberto', cs.surfaceContainerHighest);
      return Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mês anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed: store.goPrevious,
              ),
              Expanded(
                child: Text(
                  month.label,
                  key: const Key('month-label'),
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Próximo mês',
                icon: const Icon(Icons.chevron_right),
                onPressed: store.goNext,
              ),
              if (!store.isCurrent.value)
                TextButton(onPressed: store.goToday, child: const Text('Hoje')),
            ],
          ),
          if (badge != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
              color: color,
              child: Text(badge, textAlign: TextAlign.center),
            ),
        ],
      );
    });
  }
}
