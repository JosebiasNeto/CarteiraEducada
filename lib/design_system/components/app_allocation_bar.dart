import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

/// Segmento de uma barra proporcional de alocação financeira.
@immutable
class AppAllocationSegment {
  const AppAllocationSegment({
    required this.label,
    required this.valueCents,
    required this.color,
  });

  final String label;
  final int valueCents;
  final Color color;
}

/// Barra proporcional horizontal com legenda compacta para visualizar distribuição.
class AppAllocationBar extends StatelessWidget {
  const AppAllocationBar({
    super.key,
    required this.segments,
    this.height = 10,
    this.showLegend = true,
  });

  final List<AppAllocationSegment> segments;
  final double height;
  final bool showLegend;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final visible = segments.where((s) => s.valueCents > 0).toList();
    final total = visible.fold<int>(0, (sum, s) => sum + s.valueCents);

    if (total <= 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Container(
          height: height,
          color: colors.subtle,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  Expanded(
                    flex: visible[i].valueCents,
                    child: Container(color: visible[i].color),
                  ),
                  if (i < visible.length - 1) const SizedBox(width: 2),
                ],
              ],
            ),
          ),
        ),
        if (showLegend) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final segment in visible)
                _LegendItem(segment: segment, total: total),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.segment, required this.total});

  final AppAllocationSegment segment;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final pct = ((segment.valueCents / total) * 100).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: segment.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '${segment.label} ($pct%)',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}
