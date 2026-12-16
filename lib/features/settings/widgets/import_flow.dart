import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/backup/backup_service.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/backup_import.dart';
import '../screens/import_preview_screen.dart';
import '../store/base_store.dart';

/// Executa a conferência (com diff e renomeação) e cria o relatório novo.
Future<void> runImportPlan(
  BuildContext context,
  BaseStore store,
  BackupService backup,
  ReportImport plan,
) async {
  final confirmedName = await Navigator.of(context).push<String>(
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => ImportPreviewScreen(plan: plan),
    ),
  );
  if (confirmedName == null || !context.mounted) return;
  final id = await backup.createReport(plan, customName: confirmedName);
  if (!context.mounted) return;
  if (await _askToActivate(context, confirmedName)) {
    await store.selectReport(id);
  }
}

/// Fluxo "Colar JSON": lê a área de transferência ou abre editor manual.
Future<void> openPasteJsonFlow(
  BuildContext context,
  BaseStore store,
  BackupService backup,
) async {
  final clip = await Clipboard.getData(Clipboard.kTextPlain);
  final clipText = clip?.text?.trim() ?? '';
  String? initialError;
  if (clipText.isNotEmpty) {
    try {
      final plan = await backup.previewFromText(clipText);
      if (!context.mounted) return;
      await runImportPlan(context, store, backup, plan);
      return;
    } on InvalidBackupException catch (e) {
      initialError = e.message;
    }
  }
  if (!context.mounted) return;
  final plan = await showFormSheet<ReportImport>(
    context,
    title: 'Colar JSON da IA',
    subtitle:
        'Cole a resposta da IA (pode incluir o texto e o bloco ```json```).',
    builder: (context) => _PasteJsonSheet(
      backup: backup,
      initialText: clipText,
      initialError: initialError,
    ),
  );
  if (plan == null || !context.mounted) return;
  await runImportPlan(context, store, backup, plan);
}

Future<bool> _askToActivate(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Relatório criado'),
        content: Text('Quer usar "$name" agora como relatório ativo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Agora não'),
          ),
          FilledButton(
            key: const Key('activate-report'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Usar agora'),
          ),
        ],
      ),
    ) ??
    false;

/// Diálogo padronizado de erro na importação ou exportação.
Future<void> showImportErrorDialog(
  BuildContext context,
  String title,
  String message, {
  bool canCopy = false,
}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    scrollable: true,
    title: Text(title),
    content: Text('$message\n\nNada foi alterado no app.'),
    actions: [
      if (canCopy)
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: message)),
          child: const Text('Copiar para a IA'),
        ),
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('OK'),
      ),
    ],
  ),
);

class _PasteJsonSheet extends StatefulWidget {
  const _PasteJsonSheet({
    required this.backup,
    required this.initialText,
    this.initialError,
  });

  final BackupService backup;
  final String initialText;
  final String? initialError;

  @override
  State<_PasteJsonSheet> createState() => _PasteJsonSheetState();
}

class _PasteJsonSheetState extends State<_PasteJsonSheet> {
  late final TextEditingController _controller;
  String? _error;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _error = widget.initialError;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clip?.text ?? '';
    if (!mounted) return;
    setState(() {
      _controller.text = text;
      _error = text.trim().isEmpty
          ? 'A área de transferência está vazia.'
          : null;
    });
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Cole o JSON devolvido pela IA.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final plan = await widget.backup.previewFromText(text);
      if (!mounted) return;
      Navigator.pop(context, plan);
    } on InvalidBackupException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          AppSheetNotice(
            _error!,
            icon: Icons.error_outline_rounded,
            tone: AppBadgeTone.negative,
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: _error!)),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copiar erro para a IA'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        TextField(
          key: const Key('paste-json-field'),
          controller: _controller,
          maxLines: 7,
          minLines: 4,
          style: Theme.of(context).textTheme.bodySmall,
          decoration: InputDecoration(
            hintText: '{\n  "app": "carteira_educada",\n  ...\n}',
            border: OutlineInputBorder(
              borderRadius: AppRadii.mdAll,
              borderSide: BorderSide(color: colors.border),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('paste-from-clipboard'),
                onPressed: _busy ? null : _pasteFromClipboard,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Colar'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: FilledButton(
                key: const Key('paste-import-submit'),
                onPressed: _busy ? null : _submit,
                child: const Text('Conferir e importar'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
