import 'package:material_ui/material_ui.dart';

import '../../domain/models/ai_models.dart';

/// Especificação cromática de uma paleta selecionável pelo usuário.
@immutable
class _AccentSpec {
  const _AccentSpec({
    required this.accent,
    required this.accentBright,
    required this.accentTextLight,
    required this.softLight,
    required this.softDark,
    required this.heroLight,
    required this.heroDark,
  });

  final Color accent;
  final Color accentBright;
  final Color accentTextLight;
  final Color softLight;
  final Color softDark;
  final Color heroLight;
  final Color heroDark;
}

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

  static _AccentSpec _specFor(AppColorPreset preset) {
    return switch (preset) {
      AppColorPreset.gold => const _AccentSpec(
        accent: gold,
        accentBright: goldBright,
        accentTextLight: goldDark,
        softLight: goldSoftLight,
        softDark: goldSoftDark,
        heroLight: ink,
        heroDark: inkElevated,
      ),
      AppColorPreset.emerald => const _AccentSpec(
        accent: Color(0xFF10B981),
        accentBright: Color(0xFF34D399),
        accentTextLight: Color(0xFF047857),
        softLight: Color(0xFFD1FAE5),
        softDark: Color(0xFF0B291F),
        heroLight: Color(0xFF0B221B),
        heroDark: Color(0xFF112D24),
      ),
      AppColorPreset.sapphire => const _AccentSpec(
        accent: Color(0xFF3B82F6),
        accentBright: Color(0xFF60A5FA),
        accentTextLight: Color(0xFF1D4ED8),
        softLight: Color(0xFFDBEAFE),
        softDark: Color(0xFF11223E),
        heroLight: Color(0xFF0E1B33),
        heroDark: Color(0xFF152645),
      ),
      AppColorPreset.terracotta => const _AccentSpec(
        accent: Color(0xFFE06D3B),
        accentBright: Color(0xFFF48759),
        accentTextLight: Color(0xFFB44318),
        softLight: Color(0xFFFFE6DB),
        softDark: Color(0xFF35190E),
        heroLight: Color(0xFF28140E),
        heroDark: Color(0xFF341B14),
      ),
      AppColorPreset.violet => const _AccentSpec(
        accent: Color(0xFF8B5CF6),
        accentBright: Color(0xFFA78BFA),
        accentTextLight: Color(0xFF6D28D9),
        softLight: Color(0xFFEDE9FE),
        softDark: Color(0xFF23163E),
        heroLight: Color(0xFF1A1230),
        heroDark: Color(0xFF241A40),
      ),
      AppColorPreset.slate => const _AccentSpec(
        accent: Color(0xFF64748B),
        accentBright: Color(0xFF94A3B8),
        accentTextLight: Color(0xFF334155),
        softLight: Color(0xFFE2E8F0),
        softDark: Color(0xFF1E293B),
        heroLight: Color(0xFF141C26),
        heroDark: Color(0xFF1C2634),
      ),
    };
  }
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

  /// Constrói os tokens semânticos combinando paleta de destaque, brilho e
  /// overrides opcionais das cores de variância do mês (sobra/atenção/estouro).
  static AppColors forPreset(
    AppColorPreset preset,
    Brightness brightness, {
    String? variancePositiveHex,
    String? varianceWarningHex,
    String? varianceNegativeHex,
  }) {
    final spec = AppPalette._specFor(preset);
    final base = brightness == Brightness.dark ? dark : light;
    final isDark = brightness == Brightness.dark;
    final customPositive = parseHexColor(variancePositiveHex);
    final customWarning = parseHexColor(varianceWarningHex);
    final customNegative = parseHexColor(varianceNegativeHex);
    final alphaSoft = isDark ? 0.22 : 0.14;

    return base.copyWith(
      brandGold: spec.accent,
      brandGoldText: isDark ? spec.accentBright : spec.accentTextLight,
      brandGoldSoft: isDark ? spec.softDark : spec.softLight,
      heroSurface: isDark ? spec.heroDark : spec.heroLight,
      positive: customPositive ?? base.positive,
      positiveSoft: customPositive != null
          ? customPositive.withValues(alpha: alphaSoft)
          : base.positiveSoft,
      warning: customWarning ?? base.warning,
      warningSoft: customWarning != null
          ? customWarning.withValues(alpha: alphaSoft)
          : base.warningSoft,
      negative: customNegative ?? base.negative,
      negativeSoft: customNegative != null
          ? customNegative.withValues(alpha: alphaSoft)
          : base.negativeSoft,
    );
  }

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

/// Converte string hexadecimal `#RRGGBB` para [Color], ou `null` se inválida.
Color? parseHexColor(String? raw) {
  final sanitized = sanitizeHexColor(raw);
  if (sanitized == null) return null;
  final value = int.tryParse(sanitized.substring(1), radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

/// Paleta sugerida para personalização rápida de variâncias, cartões e categorias.
const List<String> kSuggestedCustomHexColors = <String>[
  '#10B981',
  '#0F7B55',
  '#3B82F6',
  '#2563EB',
  '#820AD1',
  '#8B5CF6',
  '#F59E0B',
  '#E06D3B',
  '#EF4444',
  '#EC4899',
  '#14B8A6',
  '#475569',
];
