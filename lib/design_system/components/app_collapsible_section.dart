import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'app_card.dart';

/// Seção em card com o total no cabeçalho, que recolhe e expande (começa expandida).
class CollapsibleSection extends StatelessWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.totalCents,
    required this.children,
    this.hint,
    this.accentColor,
    this.icon,
  });

  final String title;
  final int totalCents;
  final List<Widget> children;

  /// O que entra na seção.
  final String? hint;
  final Color? accentColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        iconColor: colors.textSecondary,
        collapsedIconColor: colors.textSecondary,
        title: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: accentColor ?? colors.brandGoldText),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              formatCents(totalCents),
              style: AppTypography.moneyMedium(
                accentColor ?? colors.textPrimary,
              ),
            ),
          ],
        ),
        subtitle: hint == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxs),
                child: Text(
                  hint!,
                  style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ),
        children: [
          Divider(height: 1, color: colors.border),
          ...children,
        ],
      ),
    );
  }
}
