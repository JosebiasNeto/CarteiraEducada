import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import 'app_badge.dart';
import 'app_card.dart';
import 'app_value_row.dart';

enum AppTotalTone { neutral, income, expense }

/// Cartão só com o nome e o total, sem expandir.
class TotalCard extends StatelessWidget {
  const TotalCard(
    this.label,
    this.cents, {
    super.key,
    this.icon,
    this.tone = AppTotalTone.neutral,
    this.subtitle,
  });

  final String label;
  final int cents;
  final IconData? icon;
  final AppTotalTone tone;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final (badgeTone, valueColor) = switch (tone) {
      AppTotalTone.income => (AppBadgeTone.positive, colors.positive),
      AppTotalTone.expense => (AppBadgeTone.negative, colors.textPrimary),
      AppTotalTone.neutral => (AppBadgeTone.gold, colors.textPrimary),
    };
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            AppIconBadge(icon!, tone: badgeTone, size: 34, iconSize: 18),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ValueRow(
                  label,
                  cents,
                  bold: true,
                  large: true,
                  labelColor: colors.textPrimary,
                  color: valueColor,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
