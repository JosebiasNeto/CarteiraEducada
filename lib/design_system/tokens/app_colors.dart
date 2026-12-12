import 'package:material_ui/material_ui.dart';

/// Paleta bruta derivada da identidade visual oficial da Carteira Educada.
abstract final class AppPalette {
  /// Dourado principal da marca (média extraída da logo).
  static const gold = Color(0xFFF7BB32);

  /// Dourado saturado de destaque (pico da logo).
  static const goldBright = Color(0xFFFFBA1C);

  /// Dourado escuro para textos e ícones sobre superfícies claras (contraste >= 4.6:1).
  static const goldDark = Color(0xFF9A6500);

  static const goldSoftLight = Color(0xFFFFF5DC);
  static const goldSoftDark = Color(0xFF2B220B);

  /// Obsidiana azulada da logo e dos hero cards.
  static const ink = Color(0xFF0D1319);
  static const inkElevated = Color(0xFF151E28);
  static const inkSubtle = Color(0xFF1D2834);

  /// Fundos e superfícies claras/escuras.
  static const canvasLight = Color(0xFFF6F5F0);
  static const canvasDark = Color(0xFF0B1015);
  static const cardLight = Color(0xFFFFFFFF);
  static const cardDark = Color(0xFF131B23);
  static const subtleLight = Color(0xFFEFEDE6);
  static const subtleDark = Color(0xFF1B2530);
  static const borderLight = Color(0xFFE5E1D6);
  static const borderDark = Color(0xFF253240);

  /// Hierarquia de texto.
  static const textPrimaryLight = Color(0xFF0D1319);
  static const textPrimaryDark = Color(0xFFF4F6F8);
  static const textSecondaryLight = Color(0xFF54616E);
  static const textSecondaryDark = Color(0xFF9BA8B6);
  static const textMutedLight = Color(0xFF84919E);
  static const textMutedDark = Color(0xFF6B7987);

  /// Cores semânticas financeiras.
  static const positiveLight = Color(0xFF0F7B55);
  static const positiveSoftLight = Color(0xFFE5F5EE);
  static const positiveDark = Color(0xFF34D399);
  static const positiveSoftDark = Color(0xFF102A21);

  static const warningLight = Color(0xFFB46900);
  static const warningSoftLight = Color(0xFFFFF3D6);
  static const warningDark = Color(0xFFF7BB32);
  static const warningSoftDark = Color(0xFF2E230A);

  static const negativeLight = Color(0xFFC62839);
  static const negativeSoftLight = Color(0xFFFDEBED);
  static const negativeDark = Color(0xFFF87171);
  static const negativeSoftDark = Color(0xFF34151A);
}

/// Tokens semânticos de cor adaptados para tema claro e escuro.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brandGold,
    required this.brandGoldText,
    required this.brandGoldSoft,
    required this.brandInk,
    required this.canvas,
    required this.card,
    required this.subtle,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.heroSurface,
    required this.heroOnSurface,
    required this.heroMuted,
    required this.heroBorder,
    required this.positive,
    required this.positiveSoft,
    required this.warning,
    required this.warningSoft,
    required this.negative,
    required this.negativeSoft,
  });

  final Color brandGold;
  final Color brandGoldText;
  final Color brandGoldSoft;
  final Color brandInk;
  final Color canvas;
  final Color card;
  final Color subtle;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color heroSurface;
  final Color heroOnSurface;
  final Color heroMuted;
  final Color heroBorder;
  final Color positive;
  final Color positiveSoft;
  final Color warning;
  final Color warningSoft;
  final Color negative;
  final Color negativeSoft;

  static const light = AppColors(
    brandGold: AppPalette.gold,
    brandGoldText: AppPalette.goldDark,
    brandGoldSoft: AppPalette.goldSoftLight,
    brandInk: AppPalette.ink,
    canvas: AppPalette.canvasLight,
    card: AppPalette.cardLight,
    subtle: AppPalette.subtleLight,
    border: AppPalette.borderLight,
    textPrimary: AppPalette.textPrimaryLight,
    textSecondary: AppPalette.textSecondaryLight,
    textMuted: AppPalette.textMutedLight,
    heroSurface: AppPalette.ink,
    heroOnSurface: Color(0xFFF8FAFC),
    heroMuted: Color(0xFFA7B3BF),
    heroBorder: Color(0xFF283544),
    positive: AppPalette.positiveLight,
    positiveSoft: AppPalette.positiveSoftLight,
    warning: AppPalette.warningLight,
    warningSoft: AppPalette.warningSoftLight,
    negative: AppPalette.negativeLight,
    negativeSoft: AppPalette.negativeSoftLight,
  );

  static const dark = AppColors(
    brandGold: AppPalette.gold,
    brandGoldText: AppPalette.gold,
    brandGoldSoft: AppPalette.goldSoftDark,
    brandInk: AppPalette.ink,
    canvas: AppPalette.canvasDark,
    card: AppPalette.cardDark,
    subtle: AppPalette.subtleDark,
    border: AppPalette.borderDark,
    textPrimary: AppPalette.textPrimaryDark,
    textSecondary: AppPalette.textSecondaryDark,
    textMuted: AppPalette.textMutedDark,
    heroSurface: AppPalette.inkElevated,
    heroOnSurface: Color(0xFFF8FAFC),
    heroMuted: Color(0xFF9BA8B6),
    heroBorder: Color(0xFF2B3A4A),
    positive: AppPalette.positiveDark,
    positiveSoft: AppPalette.positiveSoftDark,
    warning: AppPalette.warningDark,
    warningSoft: AppPalette.warningSoftDark,
    negative: AppPalette.negativeDark,
    negativeSoft: AppPalette.negativeSoftDark,
  );

  @override
  AppColors copyWith({
    Color? brandGold,
    Color? brandGoldText,
    Color? brandGoldSoft,
    Color? brandInk,
    Color? canvas,
    Color? card,
    Color? subtle,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? heroSurface,
    Color? heroOnSurface,
    Color? heroMuted,
    Color? heroBorder,
    Color? positive,
    Color? positiveSoft,
    Color? warning,
    Color? warningSoft,
    Color? negative,
    Color? negativeSoft,
  }) {
    return AppColors(
      brandGold: brandGold ?? this.brandGold,
      brandGoldText: brandGoldText ?? this.brandGoldText,
      brandGoldSoft: brandGoldSoft ?? this.brandGoldSoft,
      brandInk: brandInk ?? this.brandInk,
      canvas: canvas ?? this.canvas,
      card: card ?? this.card,
      subtle: subtle ?? this.subtle,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      heroSurface: heroSurface ?? this.heroSurface,
      heroOnSurface: heroOnSurface ?? this.heroOnSurface,
      heroMuted: heroMuted ?? this.heroMuted,
      heroBorder: heroBorder ?? this.heroBorder,
      positive: positive ?? this.positive,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      negative: negative ?? this.negative,
      negativeSoft: negativeSoft ?? this.negativeSoft,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      brandGold: Color.lerp(brandGold, other.brandGold, t)!,
      brandGoldText: Color.lerp(brandGoldText, other.brandGoldText, t)!,
      brandGoldSoft: Color.lerp(brandGoldSoft, other.brandGoldSoft, t)!,
      brandInk: Color.lerp(brandInk, other.brandInk, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      card: Color.lerp(card, other.card, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroOnSurface: Color.lerp(heroOnSurface, other.heroOnSurface, t)!,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveSoft: Color.lerp(positiveSoft, other.positiveSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
      negativeSoft: Color.lerp(negativeSoft, other.negativeSoft, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  /// Atalho para acessar os tokens de cor semânticos do tema atual.
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}

/// Cor de saldo: positivo/zero ou negativo, respeitando tema claro e escuro.
Color balanceColor(BuildContext context, int cents) {
  final colors = context.appColors;
  return cents < 0 ? colors.negative : colors.positive;
}
