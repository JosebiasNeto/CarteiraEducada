import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

/// Linha "rótulo ........ valor" com números tabulares.
class ValueRow extends StatelessWidget {
  const ValueRow(
    this.label,
    this.cents, {
    super.key,
    this.bold = false,
    this.color,
    this.labelColor,
    this.onDark = false,
    this.large = false,
  });

  final String label;
  final int cents;
  final bool bold;
  final Color? color;
  final Color? labelColor;
  final bool onDark;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final defaultLabelColor = onDark
        ? colors.heroMuted
        : (bold ? colors.textPrimary : colors.textSecondary);
    final defaultValueColor = onDark ? colors.heroOnSurface : colors.textPrimary;

    final labelStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: large ? 15 : 14,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      color: labelColor ?? color ?? defaultLabelColor,
    );
    final valueStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: large ? 17 : 14,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
      color: color ?? defaultValueColor,
      fontFeatures: AppTypography.tabularFeatures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          const SizedBox(width: 8),
          Text(formatCents(cents), style: valueStyle),
        ],
      ),
    );
  }
}
