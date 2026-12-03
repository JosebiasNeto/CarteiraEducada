import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../home/store/month_store.dart';

/// `‹ dezembro de 2026 ›` com atalho "Hoje" e deslize lateral no cabeçalho.
class MonthHeader extends StatelessWidget {
  const MonthHeader({super.key, required this.store});

  final MonthStore store;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Watch((context) {
      final month = store.selectedMonth.value;
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v < -150) {
            store.goNext();
          } else if (v > 150) {
            store.goPrevious();
          }
        },
        child: Row(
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
      );
    });
  }
}
