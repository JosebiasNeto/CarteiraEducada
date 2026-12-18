import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../../home/store/month_store.dart';
import '../store/base_store.dart';
import '../store/ui_preferences_store.dart';

/// Preferências visuais do app: tema, 6 paletas, 10 modos de visualização,
/// categorizador opcional, densidade e cores granulares (variâncias, cartões
/// e categorias) — sincronizadas com a IA via MCP em `preferences/ui`.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  static const _defaultCategories = <String>[
    'Moradia',
    'Alimentação',
    'Assinaturas',
    'Transporte',
    'Lazer',
    'Saúde',
  ];

  @override
  Widget build(BuildContext context) {
    final store = getIt<UiPreferencesStore>();
    final base = getIt<BaseStore>();
    final month = getIt<MonthStore>();
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Aparência e interface')),
      body: SignalBuilder(
        builder: (context) {
          final prefs = store.preferences.value;
          final brightness = Theme.of(context).brightness;
          final cardLabels = [
            for (final c in base.activeCards.value)
              c.currentOrNext(base.today).label,
          ];
          final detectedCategories = <String>{
            ..._defaultCategories,
            ...prefs.categoryColors.keys,
            for (final e in month.entries.value) ...[
              if (e.category != null && e.category!.trim().isNotEmpty)
                e.category!.trim(),
              ...e.categoryTotals.keys,
            ],
          }.toList()..sort();

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              AppCard(
                tone: AppCardTone.subtle,
                padding: AppSpacing.cardPadding,
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 18,
                      color: colors.brandGoldText,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Você também pode pedir à sua IA via MCP para escolher o melhor modo e cores conversando com ela.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SectionHeader('Tema'),
              AppCard(
                padding: AppSpacing.cardPadding,
                child: SegmentedButton<AppThemePreference>(
                  key: const Key('theme-mode-selector'),
                  segments: [
                    for (final mode in AppThemePreference.values)
                      ButtonSegment(value: mode, label: Text(mode.label)),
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
              const SectionHeader('Estilo de interface (10 modos)'),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < AppLayoutPreset.values.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.border),
                      _LayoutOptionTile(
                        key: Key(
                          'layout-preset-${AppLayoutPreset.values[i].name}',
                        ),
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
              const SectionHeader('Categorizador de gastos'),
              AppCard(
                child: SwitchListTile.adaptive(
                  key: const Key('toggle-category-breakdown'),
                  secondary: const AppIconBadge(
                    Icons.pie_chart_outline_rounded,
                    tone: AppBadgeTone.gold,
                  ),
                  title: const Text('Mostrar categorizador de gastos'),
                  subtitle: const Text(
                    'Exibe despesas e faturas por categoria no Início (ativo automaticamente no modo Radar de Categorias).',
                  ),
                  value: prefs.showCategoryBreakdown,
                  onChanged: (v) =>
                      unawaited(store.setShowCategoryBreakdown(v)),
                ),
              ),
              const SectionHeader('Cores das variâncias do mês'),
              AppCard(
                child: Column(
                  children: [
                    _ColorRowTile(
                      key: const Key('variance-positive-tile'),
                      title: 'Sobra / Positivo',
                      selectedHex: prefs.variancePositiveHex,
                      fallbackColor: colors.positive,
                      onPick: (hex) => unawaited(
                        store.setVarianceColors(
                          positiveHex: hex,
                          clearPositive: hex == null,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: colors.border),
                    _ColorRowTile(
                      key: const Key('variance-warning-tile'),
                      title: 'Atenção / Perto da meta',
                      selectedHex: prefs.varianceWarningHex,
                      fallbackColor: colors.warning,
                      onPick: (hex) => unawaited(
                        store.setVarianceColors(
                          warningHex: hex,
                          clearWarning: hex == null,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: colors.border),
                    _ColorRowTile(
                      key: const Key('variance-negative-tile'),
                      title: 'Negativo / Estouro',
                      selectedHex: prefs.varianceNegativeHex,
                      fallbackColor: colors.negative,
                      onPick: (hex) => unawaited(
                        store.setVarianceColors(
                          negativeHex: hex,
                          clearNegative: hex == null,
                        ),
                      ),
                    ),
                    if (prefs.variancePositiveHex != null ||
                        prefs.varianceWarningHex != null ||
                        prefs.varianceNegativeHex != null) ...[
                      Divider(height: 1, color: colors.border),
                      TextButton.icon(
                        key: const Key('reset-variance-colors'),
                        onPressed: () => unawaited(store.resetVarianceColors()),
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: const Text('Restaurar cores de variância'),
                      ),
                    ],
                  ],
                ),
              ),
              if (cardLabels.isNotEmpty) ...[
                const SectionHeader('Cores por cartão'),
                AppCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < cardLabels.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: colors.border),
                        _ColorRowTile(
                          title: cardLabels[i],
                          selectedHex: prefs.cardColors[cardLabels[i]],
                          fallbackColor: colors.brandGold,
                          onPick: (hex) => unawaited(
                            store.setCardColor(cardLabels[i], hex),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SectionHeader('Cores por categoria'),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < detectedCategories.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: colors.border),
                      _ColorRowTile(
                        title: detectedCategories[i],
                        selectedHex: prefs.categoryColors[detectedCategories[i]],
                        fallbackColor: colors.brandGold,
                        onPick: (hex) => unawaited(
                          store.setCategoryColor(detectedCategories[i], hex),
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

class _ColorRowTile extends StatelessWidget {
  const _ColorRowTile({
    super.key,
    required this.title,
    required this.selectedHex,
    required this.fallbackColor,
    required this.onPick,
  });

  final String title;
  final String? selectedHex;
  final Color fallbackColor;
  final ValueChanged<String?> onPick;

  @override
  Widget build(BuildContext context) {
    final activeColor = parseHexColor(selectedHex) ?? fallbackColor;
    final colors = context.appColors;
    return ListTile(
      leading: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: activeColor,
          shape: BoxShape.circle,
          border: Border.all(color: colors.border),
        ),
      ),
      title: Text(title),
      subtitle: Text(
        selectedHex ?? 'Padrão do tema',
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: colors.textMuted),
      onTap: () => unawaited(_showPicker(context)),
    );
  }

  Future<void> _showPicker(BuildContext context) async {
    final picked = await showDialog<({bool changed, String? hex})>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Cor de "$title"'),
        content: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final hex in kSuggestedCustomHexColors)
              InkWell(
                onTap: () =>
                    Navigator.pop(context, (changed: true, hex: hex)),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: parseHexColor(hex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selectedHex == hex
                          ? context.appColors.textPrimary
                          : context.appColors.border,
                      width: selectedHex == hex ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, (changed: true, hex: null)),
            child: const Text('Usar padrão'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, (changed: false, hex: null)),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (picked != null && picked.changed) {
      onPick(picked.hex);
    }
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
          AppLayoutPreset.cardFocus => Icons.credit_card_rounded,
          AppLayoutPreset.categoryRadar => Icons.pie_chart_outline_rounded,
          AppLayoutPreset.investorFirst => Icons.trending_up_rounded,
          AppLayoutPreset.cashflowPulse => Icons.account_balance_wallet_outlined,
          AppLayoutPreset.minimalZen => Icons.filter_center_focus_rounded,
          AppLayoutPreset.detailed => Icons.view_agenda_outlined,
          AppLayoutPreset.visual => Icons.bar_chart_rounded,
          AppLayoutPreset.budgetEnvelope => Icons.inventory_2_outlined,
          AppLayoutPreset.aiCoach => Icons.auto_awesome_rounded,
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
