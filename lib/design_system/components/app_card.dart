import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';

enum AppCardTone { standard, hero, subtle, warning }

/// Card padronizado do Design System com suporte às variantes de superfície.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.tone = AppCardTone.standard,
    this.padding,
    this.margin,
    this.onTap,
  });

  final Widget child;
  final AppCardTone tone;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = tone == AppCardTone.hero
        ? AppRadii.xlAll
        : tone == AppCardTone.subtle
        ? AppRadii.mdAll
        : AppRadii.lgAll;

    final BoxDecoration decoration = switch (tone) {
      AppCardTone.standard => BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.border),
      ),
      AppCardTone.hero => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroSurface, AppPalette.inkSubtle],
        ),
        borderRadius: radius,
        border: Border.all(
          color: colors.brandGold.withValues(alpha: 0.28),
        ),
      ),
      AppCardTone.subtle => BoxDecoration(
        color: colors.subtle,
        borderRadius: radius,
        border: Border.all(color: colors.border.withValues(alpha: 0.7)),
      ),
      AppCardTone.warning => BoxDecoration(
        color: colors.warningSoft,
        borderRadius: radius,
        border: Border.all(
          color: colors.warning.withValues(alpha: 0.35),
        ),
      ),
    };

    final body = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    return Container(
      margin: margin,
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? body
            : InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: body,
              ),
      ),
    );
  }
}
