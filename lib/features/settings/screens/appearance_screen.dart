import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../store/ui_preferences_store.dart';

/// Preferências visuais do app: tema claro/escuro, paleta de cores, layout da
/// interface e densidade — salvas em `users/{uid}/preferences/ui`.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<UiPreferencesStore>();
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Aparência e interface')),
      body: SignalBuilder(
        builder: (context) {
          final prefs = store.preferences.value;
          final brightness = Theme.of(context).brightness;

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              const SectionHeader('Tema'),
              AppCard(
                padding: AppSpacing.cardPadding,
                child: SegmentedButton<AppThemePreference>(
                  key: const Key('theme-mode-selector'),
                  segments: [
                    for (final mode in AppThemePreference.values)
                      ButtonSegment(
                        value: mode,
                        label: Text(mode.label),
                      ),
                  ],
                  selected: {prefs.themeMode},
                  onSelectionChanged: (s) =>
                      unawaited(store.setThemeMode(s.first)),
                ),
              ),
              const SectionHeader('Paleta de cores'),
              AppCard(
                padding: AppSpacing.cardPadding,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final preset in AppColorPreset.values)
                      _ColorPresetChip(
                        key: Key('color-preset-${preset.name}'),
                        preset: preset,
                        swatch: AppColors.forPreset(preset, brightness).brandGold,
                        selected: prefs.colorPreset == preset,
                        onTap: () => unawaited(store.setColorPreset(preset)),
                      ),
                  ],
                ),
              ),
              const SectionHeader('Estilo de interface'),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < AppLayoutPreset.values.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.border),
                      _LayoutOptionTile(
                        key: Key('layout-preset-${AppLayoutPreset.values[i].name}'),
                        preset: AppLayoutPreset.values[i],
                        selected:
                            prefs.layoutPreset == AppLayoutPreset.values[i],
                        onTap: () => unawaited(
                          store.setLayoutPreset(AppLayoutPreset.values[i]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SectionHeader('Densidade'),
              AppCard(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<AppDensity>(
                      key: const Key('density-selector'),
                      segments: [
                        for (final d in AppDensity.values)
                          ButtonSegment(value: d, label: Text(d.label)),
                      ],
                      selected: {prefs.density},
                      onSelectionChanged: (s) =>
                          unawaited(store.setDensity(s.first)),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Compacta exibe mais números na tela; Confortável dá mais respiro.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ColorPresetChip extends StatelessWidget {
  const _ColorPresetChip({
    super.key,
    required this.preset,
    required this.swatch,
    required this.selected,
    required this.onTap,
  });

  final AppColorPreset preset;
  final Color swatch;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: swatch,
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
        ),
      ),
      label: Text(preset.label),
    );
  }
}

class _LayoutOptionTile extends StatelessWidget {
  const _LayoutOptionTile({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppLayoutPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      selected: selected,
      leading: AppIconBadge(
        switch (preset) {
          AppLayoutPreset.executive => Icons.space_dashboard_outlined,
          AppLayoutPreset.detailed => Icons.view_agenda_outlined,
          AppLayoutPreset.visual => Icons.bar_chart_rounded,
        },
        tone: selected ? AppBadgeTone.gold : AppBadgeTone.neutral,
      ),
      title: Text(preset.label),
      subtitle: Text(
        preset.description,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
      trailing: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_unchecked_rounded,
        color: selected ? colors.brandGoldText : colors.textMuted,
      ),
      onTap: onTap,
    );
  }
}
