import 'package:flutter/material.dart';

import '../../../domain/rules/backup_import.dart';

/// Mostra o que a importação muda. Devolve `true` se o usuário confirmar.
class ImportPreviewScreen extends StatelessWidget {
  const ImportPreviewScreen({super.key, required this.plan});

  final BackupImport plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = plan.data.summary;
    final removed = plan.count(BackupChangeType.removed);
    final hasChanges = plan.changes.isNotEmpty;
    final sections = <String, List<BackupChange>>{};
    for (final c in plan.changes) {
      (sections[c.section] ??= []).add(c);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Conferir importação')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (summary.exportedAt != null)
            Text('Arquivo de ${formatBackupDate(summary.exportedAt!)}'),
          Text('Depois de importar: ${summary.description}.'),
          const SizedBox(height: 12),
          Text(
            hasChanges
                ? 'Novos: ${plan.count(BackupChangeType.added)} · '
                      'Alterados: ${plan.count(BackupChangeType.changed)} · '
                      'Removidos: $removed'
                : 'O arquivo é igual aos dados atuais. Nada muda.',
            key: const Key('import-counts'),
            style: theme.textTheme.titleMedium,
          ),
          if (removed > 0)
            Text(
              'Confira os itens removidos: eles não estão no arquivo e vão '
              'sair do app.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (plan.reopened.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Voltam a ficar abertos, para conferir de novo: '
                '${plan.reopened.map((m) => m.label).join(', ')}.',
              ),
            ),
          for (final w in plan.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          for (final MapEntry(key: title, value: changes) in sections.entries)
            ExpansionTile(
              title: Text('$title (${changes.length})'),
              // Listas longas (ex.: lançamentos) começam fechadas.
              initiallyExpanded: changes.length <= 10,
              tilePadding: EdgeInsets.zero,
              children: [for (final c in changes) _ChangeTile(c)],
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(hasChanges ? 'Cancelar' : 'Fechar'),
              ),
            ),
            if (hasChanges) ...[
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('confirm-restore'),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Importar'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChangeTile extends StatelessWidget {
  const _ChangeTile(this.change);

  final BackupChange change;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (icon, color, label) = switch (change.type) {
      BackupChangeType.added => (
        Icons.add_circle_outline,
        Colors.green.shade700,
        'Novo',
      ),
      BackupChangeType.changed => (Icons.edit_outlined, cs.primary, 'Alterado'),
      BackupChangeType.removed => (
        Icons.remove_circle_outline,
        cs.error,
        'Removido',
      ),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(change.title),
      subtitle: Text([label, ...change.details].join('\n')),
    );
  }
}
