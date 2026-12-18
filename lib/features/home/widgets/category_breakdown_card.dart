import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/category_totals.dart';

const _fallbackPalette = <Color>[
  Color(0xFF3B82F6),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
  Color(0xFF14B8A6),
  Color(0xFFE06D3B),
  Color(0xFF64748B),
];

/// Card de categorização de gastos (100% leitura), somando despesas do caixa e
/// subtotais por categoria informados pela IA nas faturas (sem duplicar).
class CategoryBreakdownCard extends StatelessWidget {
  const CategoryBreakdownCard({
    super.key,
    required this.entries,
    this.categoryColors = const {},
  });

  final List<MonthEntry> entries;
  final Map<String, String> categoryColors;

  Color _colorFor(String name, int index) {
    final custom = parseHexColor(categoryColors[name]);
    if (custom != null) return custom;
    return _fallbackPalette[index % _fallbackPalette.length];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final items = computeCategoryBreakdown(entries);
    final total = items.fold<int>(0, (sum, item) => sum + item.cents);

    return AppCard(
      key: const Key('category-breakdown-card'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIconBadge(
                Icons.pie_chart_outline_rounded,
                tone: AppBadgeTone.gold,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Categorizador de gastos', style: textTheme.titleMedium),
                    Text(
                      'Caixa e faturas consolidados por categoria',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatCents(total),
                style: AppTypography.moneyMedium(colors.textPrimary),
              ),
            ],
          ),
          if (items.isEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Nenhuma categoria registrada neste mês. Peça à sua IA para categorizar suas despesas e faturas.',
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            AppAllocationBar(
              showLegend: false,
              segments: [
                for (var i = 0; i < items.length; i++)
                  AppAllocationSegment(
                    label: items[i].name,
                    valueCents: items[i].cents,
                    color: _colorFor(items[i].name, i),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(height: AppSpacing.md, color: colors.border),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _colorFor(items[i].name, i),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      items[i].name,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '${total > 0 ? ((items[i].cents / total) * 100).round() : 0}%',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    formatCents(items[i].cents),
                    style: AppTypography.moneyMedium(colors.textPrimary),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
