import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Escala tipográfica da Carteira Educada usando Plus Jakarta Sans local.
abstract final class AppTypography {
  static const fontFamily = 'PlusJakartaSans';

  static const tabularFeatures = [FontFeature.tabularFigures()];

  static TextTheme textTheme(AppColors colors) {
    final base = TextStyle(
      fontFamily: fontFamily,
      color: colors.textPrimary,
      letterSpacing: -0.1,
    );
    return TextTheme(
      displaySmall: base.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.8,
      ),
      headlineMedium: base.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.18,
        letterSpacing: -0.6,
      ),
      headlineSmall: base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.24,
        letterSpacing: -0.4,
      ),
      titleLarge: base.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.28,
        letterSpacing: -0.3,
      ),
      titleMedium: base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.32,
        letterSpacing: -0.2,
      ),
      titleSmall: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: -0.1,
      ),
      bodyLarge: base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: base.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: colors.textSecondary,
      ),
      labelLarge: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      labelMedium: base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      labelSmall: base.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.4,
        color: colors.textSecondary,
      ),
    );
  }

  static TextStyle moneyHero(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.8,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle moneyLarge(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle moneyMedium(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle moneyRegular(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle eyebrow(Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 1.3,
    color: color,
  );
}
