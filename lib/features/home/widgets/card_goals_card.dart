import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/card_rules.dart';
import '../../../domain/rules/month_summary.dart';
import '../../shared/widgets/entry_sheets.dart';
import '../store/month_store.dart';

/// Metas dos cartões: a barra geral do mês e uma barra para cada cartão. Tocar
/// num cartão abre a fatura dele, e o círculo ao lado marca como paga.
class CardGoalsCard extends StatelessWidget {
  const CardGoalsCard({
    super.key,
    required this.store,
    required this.summary,
    required this.removed,
  });

  final MonthStore store;
  final MonthSummary summary;

  /// Faturas removidas deste mês, que podem voltar.
  final Iterable<MonthEntry> removed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: _GoalBar(
          key: const Key('goals-total'),
          title: 'Metas dos cartões',
          titleStyle: textTheme.titleLarge,
          progress: summary.cardsProgress,
          height: 14,
        ),
        children: [
          for (final c in summary.cards)
            InkWell(
              onTap: () => showCardSheet(context, store, c.entry),
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: _GoalBar(
                          title: c.entry.isDone
                              ? '${c.entry.name} · paga'
                              : c.entry.name,
                          titleStyle: textTheme.titleSmall,
                          progress: c.progress,
                          height: 8,
                        ),
                      ),
                    ),
                    // Marca ou desmarca a fatura como paga, sem abrir o painel.
                    IconButton(
                      key: Key('card-paid-${c.entry.sourceId}'),
                      tooltip: c.entry.isDone
                          ? 'Desfazer pagamento da fatura'
                          : 'Marcar fatura como paga',
                      icon: Icon(
                        c.entry.isDone
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: c.entry.isDone
                            ? Colors.green.shade700
                            : Theme.of(context).colorScheme.outline,
                      ),
                      onPressed: () => c.entry.isDone
                          ? store.undo(c.entry)
                          : store.confirm(c.entry),
                    ),
                  ],
                ),
              ),
            ),
          for (final e in removed)
            ListTile(
              title: Text(e.name),
              subtitle: const Text('Removida deste mês'),
              onTap: () => showCardSheet(context, store, e),
            ),
        ],
      ),
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({
    super.key,
    required this.title,
    required this.titleStyle,
    required this.progress,
    required this.height,
  });

  final String title;
  final TextStyle? titleStyle;
  final GoalProgress progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    // A cor nunca vai sozinha: ícone e texto repetem a situação.
    final (Color color, IconData? icon) = switch (progress.level) {
      GoalLevel.ok => (
        dark ? Colors.green.shade400 : Colors.green.shade700,
        null,
      ),
      GoalLevel.near => (
        dark ? Colors.amber.shade400 : Colors.amber.shade700,
        Icons.warning_amber_rounded,
      ),
      GoalLevel.over => (cs.error, Icons.error_outline),
    };
    final remaining = progress.remainingCents;
    final percent = progress.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: titleStyle)),
            if (icon != null) ...[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
            ],
            if (percent != null) Text('$percent%', style: titleStyle),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: progress.fraction,
          minHeight: height,
          borderRadius: BorderRadius.circular(height / 2),
          color: color,
          backgroundColor: color.withValues(alpha: 0.2),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              '${formatCents(progress.spentCents)} de '
              '${formatCents(progress.goalCents)}',
            ),
            Text(
              remaining < 0
                  ? 'passou ${formatCents(-remaining)}'
                  : 'restam ${formatCents(remaining)}',
            ),
          ],
        ),
      ],
    );
  }
}

/// No lugar das barras, quando ainda não há cartão no mês.
class CardGoalsEmpty extends StatelessWidget {
  const CardGoalsEmpty({super.key, required this.onRegister});

  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.credit_card, size: 40),
            const SizedBox(height: 8),
            Text(
              'Defina a meta dos seus cartões',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text(
              'Cadastre cada cartão em Mês base e acompanhe aqui quanto já gastou.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('register-goals'),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Abrir Mês base'),
              onPressed: onRegister,
            ),
          ],
        ),
      ),
    );
  }
}
