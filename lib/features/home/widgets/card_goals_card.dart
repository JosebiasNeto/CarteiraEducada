import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/card_banks.dart';
import '../../../domain/rules/card_rules.dart';
import '../../../domain/rules/month_summary.dart';

/// Metas dos cartões (100% leitura): barra geral do mês e barra de cada cartão.
class CardGoalsCard extends StatelessWidget {
  const CardGoalsCard({
    super.key,
    required this.summary,
    required this.invoices,
    this.cardColors = const {},
  });

  final MonthSummary summary;

  /// Os mesmos cartões, juntos por banco.
  final List<BankInvoice> invoices;
  final Map<String, String> cardColors;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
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
          titleStyle: textTheme.titleLarge?.copyWith(
            color: colors.heroOnSurface,
          ),
          progress: summary.cardsProgress,
          height: 12,
        ),
        children: [
          for (final bank in invoices) ...[
            Divider(height: 1, color: colors.heroBorder),
            if (invoices.length > 1 || bank.cards.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bank.label,
                        style: AppTypography.eyebrow(colors.brandGold),
                      ),
                    ),
                    Text(
                      'Fatura ${formatCents(bank.spentCents)}',
                      style: AppTypography.moneyRegular(colors.heroMuted)
                          .copyWith(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            for (final c in bank.cards)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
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
                  customColor: parseHexColor(cardColors[c.entry.name]),
                  note: c.entry.note,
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
    this.note,
  });

  final String title;
  final TextStyle? titleStyle;
  final GoalProgress progress;
  final double height;
  final Color? customColor;
  final String? note;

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
              style: AppTypography.moneyRegular(colors.heroMuted)
                  .copyWith(fontSize: 12.5),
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
        if (note != null && note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            note!.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.heroMuted, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// Início de quem ainda não tem dados: convida a conectar a IA.
class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({super.key, required this.onConnectAi});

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
            Icons.inventory_2_outlined,
            tone: AppBadgeTone.onHero,
            size: 48,
            iconSize: 24,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Seu Início começa com a sua IA',
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: colors.heroOnSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Converse com ela (Open Finance, extrato ou fatura) para montar o Mês base e os cartões. Os analisadores aparecem conforme os dados chegam.',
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
