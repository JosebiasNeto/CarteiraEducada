import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/home_analyzers.dart';
import '../store/ui_preferences_store.dart';

/// Ordem e visibilidade dos analisadores exibidos no Início.
class AnalyzersScreen extends StatelessWidget {
  const AnalyzersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<UiPreferencesStore>();
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analisadores'),
        actions: [
          TextButton(
            key: const Key('restore-analyzers'),
            onPressed: () => unawaited(store.restoreAnalyzers()),
            child: const Text('Restaurar padrão'),
          ),
        ],
      ),
      body: SignalBuilder(
        builder: (context) {
          final prefs = store.preferences.value.homeAnalyzers;
          final order = prefs.order;

          return ReorderableListView.builder(
            padding: AppSpacing.screenPadding,
            buildDefaultDragHandles: false,
            header: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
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
                        'Você também pode pedir à sua IA para mostrar, esconder ou mudar a ordem dos analisadores.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            itemCount: order.length,
            onReorderItem: (oldIndex, newIndex) =>
                unawaited(store.moveAnalyzer(order[oldIndex], newIndex)),
            itemBuilder: (context, index) {
              final analyzer = order[index];
              final visible = !prefs.hidden.contains(analyzer);
              return _AnalyzerTile(
                key: Key('analyzer-${analyzer.name}'),
                analyzer: analyzer,
                index: index,
                visible: visible,
                onToggle: (show) =>
                    unawaited(store.setAnalyzerHidden(analyzer, hide: !show)),
              );
            },
          );
        },
      ),
    );
  }
}

class _AnalyzerTile extends StatelessWidget {
  const _AnalyzerTile({
    super.key,
    required this.analyzer,
    required this.index,
    required this.visible,
    required this.onToggle,
  });

  final HomeAnalyzer analyzer;
  final int index;
  final bool visible;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: ReorderableDragStartListener(
          key: Key('drag-${analyzer.name}'),
          index: index,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Icon(Icons.drag_handle_rounded, color: colors.textMuted),
          ),
        ),
        title: Text(
          analyzer.label,
          style: textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: visible ? colors.textPrimary : colors.textSecondary,
          ),
        ),
        subtitle: Text(
          analyzer.description,
          style: textTheme.bodySmall?.copyWith(
            color: visible ? colors.textSecondary : colors.textMuted,
          ),
        ),
        trailing: Switch.adaptive(
          key: Key('toggle-${analyzer.name}'),
          value: visible,
          onChanged: onToggle,
        ),
      ),
    );
  }
}
