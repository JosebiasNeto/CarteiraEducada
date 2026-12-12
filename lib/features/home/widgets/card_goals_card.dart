import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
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
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final cards = summary.cards;
    final removedList = removed.toList();
    return AppCard(
      tone: AppCardTone.hero,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: AppPalette.gold,
        collapsedIconColor: AppPalette.gold,
        tilePadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        title: _GoalBar(
          key: const Key('goals-total'),
          title: 'Metas dos cartões',
          titleStyle: textTheme.titleLarge?.copyWith(color: colors.heroOnSurface),
          progress: summary.cardsProgress,
          height: 12,
        ),
        children: [
          for (final c in cards) ...[
            Divider(height: 1, color: colors.heroBorder),
            InkWell(
              onTap: () => showCardSheet(context, store, c.entry),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xl,
                  right: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.md,
                        ),
                        child: _GoalBar(
                          title: c.entry.isDone
                              ? '${c.entry.name} · paga'
                              : c.entry.name,
                          titleStyle: textTheme.titleSmall?.copyWith(
                            color: colors.heroOnSurface,
                          ),
                          progress: c.progress,
                          height: 7,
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
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: c.entry.isDone
                            ? AppPalette.positiveDark
                            : colors.heroMuted,
                      ),
                      onPressed: () => c.entry.isDone
                          ? store.undo(c.entry)
                          : store.confirm(c.entry),
                    ),
                  ],
                ),
              ),
            ),
          ],
          for (final e in removedList) ...[
            Divider(height: 1, color: colors.heroBorder),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xxs,
              ),
              title: Text(
                e.name,
                style: textTheme.bodyLarge?.copyWith(color: colors.heroMuted),
              ),
              subtitle: Text(
                'Removida deste mês',
                style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
              ),
              trailing: Icon(
                Icons.restore_rounded,
                size: 18,
                color: colors.heroMuted,
              ),
              onTap: () => showCardSheet(context, store, e),
            ),
          ],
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
    final colors = context.appColors;
    // A cor nunca vai sozinha: ícone e texto repetem a situação.
    final (Color color, IconData? icon) = switch (progress.level) {
      GoalLevel.ok => (AppPalette.positiveDark, null),
      GoalLevel.near => (AppPalette.gold, Icons.warning_amber_rounded),
      GoalLevel.over => (AppPalette.negativeDark, Icons.error_outline),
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
              const SizedBox(width: AppSpacing.xs),
            ],
            if (percent != null)
              Text(
                '$percent%',
                style: titleStyle?.copyWith(
                  color: color,
                  fontFeatures: AppTypography.tabularFeatures,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LinearProgressIndicator(
          value: progress.fraction,
          minHeight: height,
          borderRadius: BorderRadius.circular(height / 2),
          color: color,
          backgroundColor: Colors.white.withValues(alpha: 0.14),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          children: [
            Text(
              '${formatCents(progress.spentCents)} de '
              '${formatCents(progress.goalCents)}',
              style: AppTypography.moneyRegular(colors.heroMuted).copyWith(
                fontSize: 12.5,
              ),
            ),
            Text(
              remaining < 0
                  ? 'passou ${formatCents(-remaining)}'
                  : 'restam ${formatCents(remaining)}',
              style: AppTypography.moneyRegular(
                remaining < 0 ? AppPalette.negativeDark : colors.heroMuted,
              ).copyWith(fontSize: 12.5),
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
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        children: [
          const AppIconBadge(
            Icons.credit_card_rounded,
            tone: AppBadgeTone.onHero,
            size: 48,
            iconSize: 24,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Defina a meta dos seus cartões',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: colors.heroOnSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cadastre cada cartão em Mês base e acompanhe aqui quanto já gastou.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            key: const Key('register-goals'),
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.gold,
              foregroundColor: AppPalette.ink,
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Abrir Mês base'),
            onPressed: onRegister,
          ),
        ],
      ),
    );
  }
}
