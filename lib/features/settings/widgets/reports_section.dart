import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../domain/models/models.dart';
import '../store/base_store.dart';

enum _ReportAction { rename, delete }

/// Lista de relatórios. Tocar escolhe o ativo.
class ReportsSection extends StatelessWidget {
  const ReportsSection({super.key, required this.store});

  final BaseStore store;

  @override
  Widget build(BuildContext context) => Watch(
    (context) => Column(
      children: [
        for (final report in store.reports.value)
          ListTile(
            key: Key('report-${report.id}'),
            selected: report.isActive,
            leading: Icon(
              report.isActive
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(report.name),
            subtitle: report.isActive ? const Text('Ativo') : null,
            onTap: report.isActive ? null : () => store.selectReport(report.id),
            trailing: PopupMenuButton<_ReportAction>(
              key: Key('report-menu-${report.id}'),
              tooltip: 'Opções do relatório',
              onSelected: (action) => switch (action) {
                _ReportAction.rename => _rename(context, report),
                _ReportAction.delete => _delete(context, report),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: _ReportAction.rename,
                  child: Text('Renomear'),
                ),
                const PopupMenuItem(
                  value: _ReportAction.delete,
                  child: Text('Excluir'),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Future<void> _rename(BuildContext context, Report report) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialName: report.name),
    );
    if (name != null) await store.renameReport(report.id, name);
  }

  Future<void> _delete(BuildContext context, Report report) async {
    final isOnly = store.reports.value.length == 1;
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: isOnly
            ? Icon(Icons.warning_amber_rounded, color: colors.error)
            : null,
        title: Text(
          isOnly ? 'Apagar todos os dados do app?' : 'Excluir relatório?',
        ),
        content: Text(
          isOnly
              ? 'Este é seu único relatório. Excluí-lo apaga todos os dados do '
                    'app, e ele volta ao começo. Não dá para desfazer.'
              : 'Todos os dados de "${report.name}" serão apagados deste '
                    'aparelho. Não dá para desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-delete-report'),
            style: isOnly
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(isOnly ? 'Apagar tudo' : 'Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) await store.deleteReport(report.id);
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Renomear relatório'),
    content: TextField(
      key: const Key('report-name'),
      controller: _name,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Nome'),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const Key('report-rename-save'),
        onPressed: _save,
        child: const Text('Salvar'),
      ),
    ],
  );
}
