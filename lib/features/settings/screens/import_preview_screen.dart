import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/rules/backup_codec.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/backup_schema.dart';

/// Resumo do relatório que vai ser criado. Devolve `true` se confirmado.
class ImportPreviewScreen extends StatelessWidget {
  const ImportPreviewScreen({super.key, required this.plan});

  final ReportImport plan;

  @override
  Widget build(BuildContext context) {
    final data = plan.data;
    final rows = backupRows(data);
    final firstMonth = MonthKey.fromInt(
      int.parse(data.settings[settingFirstMonth]!),
    );
    final initialCents = int.parse(data.settings[settingInitialInvestment]!);
    return Scaffold(
      appBar: AppBar(title: const Text('Novo relatório')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            plan.name,
            key: const Key('import-name'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (data.exportedAt != null)
            Text('Arquivo de ${formatBackupDate(data.exportedAt!)}'),
          const SizedBox(height: 8),
          const Text(
            'O arquivo vira um relatório novo. Os outros relatórios não mudam.',
          ),
          if (plan.reopened.isNotEmpty)
            _Notice(
              'Voltam a ficar abertos, para conferir de novo: '
              '${plan.reopened.map((m) => m.label).join(', ')}.',
            ),
          for (final w in plan.warnings) _Notice(w),
          const SizedBox(height: 8),
          _Line('Primeiro mês', firstMonth.label),
          _Line('Valor investido inicial', formatCents(initialCents)),
          for (final s in backupSections)
            if (!s.single) _Line(s.title, '${rows[s.key]!.length}'),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const Key('confirm-import'),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Criar relatório'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    trailing: Text(value),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
