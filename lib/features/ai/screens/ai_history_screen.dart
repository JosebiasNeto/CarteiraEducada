import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/ai_models.dart';
import '../store/ai_history_store.dart';

/// Histórico auditável de alterações feitas pela IA via MCP, com Undo em
/// cascata ordenada (`seq` reverso).
class AiHistoryScreen extends StatelessWidget {
  const AiHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<AiHistoryStore>();
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Histórico da IA')),
      body: SignalBuilder(
        builder: (context) {
          final list = [...store.mutations.value]
            ..sort((a, b) => b.seq.compareTo(a.seq));
          final undoingId = store.undoingId.value;

          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: AppCard(
                  padding: AppSpacing.heroPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIconBadge(
                        Icons.history_toggle_off_rounded,
                        tone: AppBadgeTone.gold,
                        size: 48,
                        iconSize: 24,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Nenhuma alteração registrada ainda',
                        style: textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Quando sua IA atualizar o Mês base, faturas ou investimentos pelo MCP, cada passo aparecerá aqui com opção de desfazer.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return ListView(
            padding: AppSpacing.screenPadding,
            children: [
              AppCard(
                tone: AppCardTone.subtle,
                padding: AppSpacing.cardPadding,
                child: Text(
                  'Se você desfizer uma criação (como um cartão), todas as alterações que dependem dela (como faturas ou lançamentos) são revertidas juntas, da mais nova para a mais antiga.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < list.length; i++) ...[
                _MutationCard(
                  mutation: list[i],
                  isUndoing: undoingId == list[i].id,
                  onUndo: list[i].isApplied && undoingId == null
                      ? () => unawaited(_confirmUndo(context, store, list[i]))
                      : null,
                ),
                if (i < list.length - 1) const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmUndo(
    BuildContext context,
    AiHistoryStore store,
    AiMutation target,
  ) async {
    final cascade = store.previewUndoCascade(target.id);
    if (cascade.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desfazer alterações da IA?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cascade.length == 1
                    ? 'Será desfeita 1 alteração:'
                    : 'Serão desfeitas ${cascade.length} alterações na ordem abaixo (da mais recente para a raiz):',
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < cascade.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Expanded(
                        child: Text(
                          '#${cascade[i].seq} · ${cascade[i].summary}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-undo-mutation'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              cascade.length == 1
                  ? 'Desfazer'
                  : 'Desfazer tudo (${cascade.length})',
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await store.undoMutation(target.id);
    }
  }
}

class _MutationCard extends StatelessWidget {
  const _MutationCard({
    required this.mutation,
    required this.isUndoing,
    required this.onUndo,
  });

  final AiMutation mutation;
  final bool isUndoing;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final applied = mutation.isApplied;

    return AppCard(
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBadge(
                applied ? Icons.auto_awesome_rounded : Icons.undo_rounded,
                tone: applied ? AppBadgeTone.gold : AppBadgeTone.neutral,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${mutation.seq} · ${mutation.clientName}',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Text(
                      mutation.toolName,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              AppBadge(
                applied ? 'Aplicada' : 'Desfeita',
                tone: applied ? AppBadgeTone.positive : AppBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            mutation.summary,
            style: textTheme.bodyLarge?.copyWith(
              color: applied ? colors.textPrimary : colors.textMuted,
              decoration: applied ? null : TextDecoration.lineThrough,
            ),
          ),
          if (mutation.dependsOnEntities.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Depende de: ${mutation.dependsOnEntities.join(', ')}',
              style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
          if (applied) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                key: Key('undo-mutation-${mutation.id}'),
                onPressed: onUndo,
                icon: isUndoing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Desfazer'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
