import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';

/// Um recado publicado pela IA.
class InsightCard extends StatelessWidget {
  const InsightCard({super.key, required this.insight});

  final AiInsight insight;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tone = switch (insight.severity) {
      InsightSeverity.positive => AppBadgeTone.positive,
      InsightSeverity.warning => AppBadgeTone.warning,
      InsightSeverity.info => AppBadgeTone.gold,
    };
    final icon = switch (insight.severity) {
      InsightSeverity.positive => Icons.trending_up_rounded,
      InsightSeverity.warning => Icons.warning_amber_rounded,
      InsightSeverity.info => Icons.auto_awesome_rounded,
    };
    return AppCard(
      padding: AppSpacing.cardPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon, tone: tone, size: 34, iconSize: 18),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  insight.body,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
