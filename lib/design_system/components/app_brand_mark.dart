import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

/// Logomarca oficial 3D (Dark Glass & Ouro) da Carteira Educada.
class AppBrandMark extends StatelessWidget {
  const AppBrandMark({
    super.key,
    this.size = 44,
    this.onDark = false,
  });

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: radius,
        border: Border.all(
          color: onDark
              ? AppPalette.gold.withValues(alpha: 0.5)
              : AppPalette.borderLight,
          width: size >= 48 ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/images/logo_mark.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// Medalhão completo com a logomarca 3D, título e subtítulo editorial.
class AppBrandLockup extends StatelessWidget {
  const AppBrandLockup({super.key, this.markSize = 68});

  final double markSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final badgeSize = markSize + 18;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(badgeSize * 0.24),
            boxShadow: [
              BoxShadow(
                color: AppPalette.ink.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: AppBrandMark(size: badgeSize, onDark: true),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Carteira Educada',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'PLANEJAMENTO FINANCEIRO E INVESTIMENTOS',
          textAlign: TextAlign.center,
          style: AppTypography.eyebrow(colors.brandGoldText).copyWith(
            fontSize: 10,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}
