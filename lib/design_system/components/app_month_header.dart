import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../features/home/store/month_store.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import 'app_card.dart';

/// `‹ dezembro de 2026 ›` em pílula com deslize lateral.
class MonthHeader extends StatelessWidget {
  const MonthHeader({
    super.key,
    required this.store,
    this.showTodayButton = false,
  });

  final MonthStore store;
  final bool showTodayButton;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return SignalBuilder(
      builder: (context) {
        final month = store.selectedMonth.value;
        final isCurrent = store.isCurrent.value;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -150) {
              store.goNext();
            } else if (v > 150) {
              store.goPrevious();
            }
          },
          child: AppCard(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Mês anterior',
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: store.goPrevious,
                ),
                Expanded(
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            month.label,
                            key: const Key('month-label'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (showTodayButton && !isCurrent) ...[
                          const SizedBox(width: AppSpacing.sm),
                          _TodayPill(colors: colors, onTap: store.goToday),
                        ],
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo mês',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: store.goNext,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Atalho "Hoje" posicionado na AppBar, encostado à direita do título.
class TodayAppBarAction extends StatelessWidget {
  const TodayAppBarAction({super.key, required this.store});

  final MonthStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SignalBuilder(
      builder: (context) {
        if (store.isCurrent.value) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: _TodayPill(
            key: const Key('month-go-today'),
            colors: colors,
            onTap: store.goToday,
          ),
        );
      },
    );
  }
}

class _TodayPill extends StatelessWidget {
  const _TodayPill({super.key, required this.colors, required this.onTap});

  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.brandGoldSoft,
      borderRadius: AppRadii.pillAll,
      child: InkWell(
        borderRadius: AppRadii.pillAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            'Hoje',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.brandGoldText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
