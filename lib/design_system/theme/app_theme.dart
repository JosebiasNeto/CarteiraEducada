import 'package:material_ui/material_ui.dart';

import '../../domain/models/ai_models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_typography.dart';

/// Temas claro e escuro oficiais do Carteira Educada.
abstract final class AppTheme {
  static ThemeData light({
    AppColorPreset preset = AppColorPreset.gold,
    AppDensity density = AppDensity.comfortable,
    String? variancePositiveHex,
    String? varianceWarningHex,
    String? varianceNegativeHex,
  }) =>
      _build(
        Brightness.light,
        AppColors.forPreset(
          preset,
          Brightness.light,
          variancePositiveHex: variancePositiveHex,
          varianceWarningHex: varianceWarningHex,
          varianceNegativeHex: varianceNegativeHex,
        ),
        density,
      );

  static ThemeData dark({
    AppColorPreset preset = AppColorPreset.gold,
    AppDensity density = AppDensity.comfortable,
    String? variancePositiveHex,
    String? varianceWarningHex,
    String? varianceNegativeHex,
  }) =>
      _build(
        Brightness.dark,
        AppColors.forPreset(
          preset,
          Brightness.dark,
          variancePositiveHex: variancePositiveHex,
          varianceWarningHex: varianceWarningHex,
          varianceNegativeHex: varianceNegativeHex,
        ),
        density,
      );

  static ThemeData _build(
    Brightness brightness,
    AppColors colors,
    AppDensity density,
  ) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: colors.brandGold,
            onPrimary: AppPalette.ink,
            primaryContainer: colors.brandGoldSoft,
            onPrimaryContainer: colors.brandGold,
            secondary: colors.brandGold,
            onSecondary: AppPalette.ink,
            secondaryContainer: AppPalette.inkSubtle,
            onSecondaryContainer: AppPalette.textPrimaryDark,
            surface: colors.card,
            onSurface: colors.textPrimary,
            onSurfaceVariant: colors.textSecondary,
            surfaceContainerHighest: colors.subtle,
            error: colors.negative,
            onError: AppPalette.ink,
            errorContainer: colors.negativeSoft,
            onErrorContainer: colors.negative,
            outline: colors.textMuted,
            outlineVariant: colors.border,
          )
        : ColorScheme.light(
            primary: colors.heroSurface,
            onPrimary: Colors.white,
            primaryContainer: colors.brandGoldSoft,
            onPrimaryContainer: AppPalette.ink,
            secondary: colors.brandGold,
            onSecondary: AppPalette.ink,
            secondaryContainer: AppPalette.subtleLight,
            onSecondaryContainer: AppPalette.ink,
            surface: colors.card,
            onSurface: colors.textPrimary,
            onSurfaceVariant: colors.textSecondary,
            surfaceContainerHighest: colors.subtle,
            error: colors.negative,
            onError: Colors.white,
            errorContainer: colors.negativeSoft,
            onErrorContainer: colors.negative,
            outline: colors.textMuted,
            outlineVariant: colors.border,
          );

    final textTheme = AppTypography.textTheme(colors);
    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadii.mdAll,
      borderSide: BorderSide(color: colors.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      visualDensity: density == AppDensity.compact
          ? VisualDensity.compact
          : VisualDensity.standard,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.canvas,
      textTheme: textTheme,
      extensions: [colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontSize: 20),
      ),
      cardTheme: CardThemeData(
        color: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.lgAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: colors.brandGoldSoft,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? (isDark ? colors.brandGold : colors.brandInk)
                : colors.textMuted,
          );
        }),
        // "Configurações" precisa caber numa linha com 5 abas.
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 10.5,
            letterSpacing: 0,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? colors.textPrimary : colors.textMuted,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.subtle,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
        helperStyle: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        helperMaxLines: 2,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: colors.negative),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: colors.negative, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: colors.border),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.smAll),
          textStyle: textTheme.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: colors.border)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? colors.brandGold : colors.brandGoldSoft;
            }
            return colors.card;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colors.brandInk;
            }
            return colors.textSecondary;
          }),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colors.textSecondary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppPalette.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdAll,
          side: BorderSide(color: colors.brandGold.withValues(alpha: 0.35)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        iconColor: colors.textSecondary,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: textTheme.bodySmall,
      ),
    );
  }
}
