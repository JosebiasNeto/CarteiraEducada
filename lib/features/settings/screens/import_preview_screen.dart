import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/backup_codec.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/backup_schema.dart';

/// Resumo do relatório que vai ser criado. Devolve `true` se confirmado.
class ImportPreviewScreen extends StatelessWidget {
  const ImportPreviewScreen({super.key, required this.plan});

  final ReportImport plan;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final data = plan.data;
    final rows = backupRows(data);
    final firstMonth = MonthKey.fromInt(
      int.parse(data.settings[settingFirstMonth]!),
    );
    final initialCents = int.parse(data.settings[settingInitialInvestment]!);
    final countSections = backupSections.where((s) => !s.single).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Novo relatório')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.name,
                  key: const Key('import-name'),
                  style: textTheme.headlineSmall,
                ),
                if (data.exportedAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Arquivo de ${formatBackupDate(data.exportedAt!)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.brandGoldText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'O arquivo vira um relatório novo. Os outros relatórios não mudam.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (plan.warnings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              tone: AppCardTone.warning,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < plan.warnings.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    _Notice(plan.warnings[i]),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              children: [
                _Line(
                  'Valor investido no começo de ${firstMonth.label}',
                  formatCents(initialCents),
                ),
                for (final s in countSections) ...[
                  Divider(height: 1, indent: 16, color: colors.border),
                  _Line(s.title, '${rows[s.key]!.length}'),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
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
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(
        value,
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: colors.warning),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
