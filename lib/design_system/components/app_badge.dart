import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';

enum AppBadgeTone { neutral, gold, positive, warning, negative, onHero }

(Color bg, Color fg) _resolveBadgeColors(AppColors colors, AppBadgeTone tone) =>
    switch (tone) {
      AppBadgeTone.neutral => (colors.subtle, colors.textSecondary),
      AppBadgeTone.gold => (colors.brandGoldSoft, colors.brandGoldText),
      AppBadgeTone.positive => (colors.positiveSoft, colors.positive),
      AppBadgeTone.warning => (colors.warningSoft, colors.warning),
      AppBadgeTone.negative => (colors.negativeSoft, colors.negative),
      AppBadgeTone.onHero => (
        AppPalette.gold.withValues(alpha: 0.16),
        AppPalette.gold,
      ),
    };

/// Pílula compacta de estado, categoria ou relatório ativo.
class AppBadge extends StatelessWidget {
  const AppBadge(
    this.label, {
    super.key,
    this.tone = AppBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _resolveBadgeColors(context.appColors, tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícone dentro de contêiner arredondado com fundo semântico suave.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge(
    this.icon, {
    super.key,
    this.tone = AppBadgeTone.gold,
    this.size = 38,
    this.iconSize = 20,
  });

  final IconData icon;
  final AppBadgeTone tone;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _resolveBadgeColors(context.appColors, tone);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.smAll,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}
