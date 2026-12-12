import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import 'app_badge.dart';

/// Abre um formulário em bottom sheet que acompanha o teclado e a área segura.
Future<T?> showFormSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required Widget Function(BuildContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      final colors = context.appColors;
      final textTheme = Theme.of(context).textTheme;
      return Padding(
        // Acima do teclado ou, sem ele, dos botões de navegação do sistema.
        padding: EdgeInsets.only(
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          bottom:
              math.max(
                MediaQuery.viewInsetsOf(context).bottom,
                MediaQuery.viewPaddingOf(context).bottom,
              ) +
              AppSpacing.xl,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: colors.border),
              const SizedBox(height: AppSpacing.lg),
              builder(context),
            ],
          ),
        ),
      );
    },
  );
}

/// Banner discreto para informações auxiliares dentro de sheets e telas.
class AppSheetNotice extends StatelessWidget {
  const AppSheetNotice(
    this.text, {
    super.key,
    this.icon = Icons.info_outline_rounded,
    this.tone = AppBadgeTone.neutral,
  });

  final String text;
  final IconData icon;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (bg, fg) = switch (tone) {
      AppBadgeTone.gold => (colors.brandGoldSoft, colors.brandGoldText),
      AppBadgeTone.warning => (colors.warningSoft, colors.warning),
      AppBadgeTone.positive => (colors.positiveSoft, colors.positive),
      AppBadgeTone.negative => (colors.negativeSoft, colors.negative),
      _ => (colors.subtle, colors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadii.smAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
