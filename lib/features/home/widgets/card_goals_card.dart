import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/card_rules.dart';
import '../../../domain/rules/month_summary.dart';

/// Metas dos cartões (100% leitura): barra geral do mês e barra de cada cartão.
class CardGoalsCard extends StatelessWidget {
  const CardGoalsCard({
    super.key,
    required this.summary,
    this.cardColors = const {},
  });

  final MonthSummary summary;
  final Map<String, String> cardColors;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final cards = summary.cards;
    return AppCard(
      tone: AppCardTone.hero,
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: colors.brandGold,
        collapsedIconColor: colors.brandGold,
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
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _GoalBar(
                      title: c.entry.isDone
                          ? '${c.entry.name} · paga'
                          : c.entry.name,
                      titleStyle: textTheme.titleSmall?.copyWith(
                        color: colors.heroOnSurface,
                      ),
                      progress: c.progress,
                      height: 7,
                      customColor: parseHexColor(cardColors[c.entry.name]),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    c.entry.isDone
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: c.entry.isDone
                        ? AppPalette.positiveDark
                        : colors.heroMuted,
                  ),
                ],
              ),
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
    this.customColor,
  });

  final String title;
  final TextStyle? titleStyle;
  final GoalProgress progress;
  final double height;
  final Color? customColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // A cor nunca vai sozinha: ícone e texto repetem a situação.
    final (Color color, IconData? icon) = switch (progress.level) {
      GoalLevel.ok => (customColor ?? AppPalette.positiveDark, null),
      GoalLevel.near => (colors.brandGold, Icons.warning_amber_rounded),
      GoalLevel.over => (AppPalette.negativeDark, Icons.error_outline),
    };
    final remaining = progress.remainingCents;
    final percent = progress.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (customColor != null) ...[
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: customColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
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

/// Estado vazio quando ainda não há cartões cadastrados via MCP.
class CardGoalsEmpty extends StatelessWidget {
  const CardGoalsEmpty({super.key, required this.onConnectAi});

  final VoidCallback onConnectAi;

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
            'Nenhum cartão cadastrado ainda',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: colors.heroOnSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Converse com sua IA via MCP (Open Finance/Belvo ou fatura em PDF/print) para criar seus cartões e metas.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.heroMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            key: const Key('connect-ai-from-home'),
            style: FilledButton.styleFrom(
              backgroundColor: colors.brandGold,
              foregroundColor: AppPalette.ink,
            ),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Conectar minha IA'),
            onPressed: onConnectAi,
          ),
        ],
      ),
    );
  }
}
