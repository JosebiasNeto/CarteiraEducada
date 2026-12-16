import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/backup_codec.dart';
import '../../../domain/rules/backup_diff.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/backup_schema.dart';

/// Resumo do relatório que vai ser criado, com diff e opção de renomear.
/// Devolve o nome escolhido se confirmado, ou `null` se cancelado.
class ImportPreviewScreen extends StatefulWidget {
  const ImportPreviewScreen({super.key, required this.plan});

  final ReportImport plan;

  @override
  State<ImportPreviewScreen> createState() => _ImportPreviewScreenState();
}

class _ImportPreviewScreenState extends State<ImportPreviewScreen> {
  static const _initialVisibleDiffs = 12;

  late TextEditingController _nameController;
  late String _reportName;
  var _editingName = false;
  var _showAllDiffs = false;

  @override
  void initState() {
    super.initState();
    _reportName = widget.plan.name;
    _nameController = TextEditingController(text: _reportName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleNameEditor() {
    setState(() {
      if (_editingName) {
        final trimmed = _nameController.text.trim();
        if (trimmed.isNotEmpty) {
          _reportName = trimmed;
        } else {
          _nameController.text = _reportName;
        }
        _editingName = false;
      } else {
        _nameController.text = _reportName;
        _editingName = true;
      }
    });
  }

  void _confirm() {
    final trimmed = _editingName ? _nameController.text.trim() : _reportName;
    final finalName = trimmed.isNotEmpty ? trimmed : widget.plan.name;
    Navigator.pop(context, finalName);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final plan = widget.plan;
    final data = plan.data;
    final rows = backupRows(data);
    final firstMonth = MonthKey.fromInt(
      int.parse(data.settings[settingFirstMonth]!),
    );
    final initialCents = int.parse(data.settings[settingInitialInvestment]!);
    final countSections = backupSections.where((s) => !s.single).toList();
    final diff = plan.diff;

    return Scaffold(
      appBar: AppBar(title: const Text('Conferir importação')),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          AppCard(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_editingName)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('import-name-field'),
                          controller: _nameController,
                          autofocus: true,
                          decoration: const InputDecoration(
                            labelText: 'Nome do novo relatório',
                            isDense: true,
                          ),
                          onSubmitted: (_) => _toggleNameEditor(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      IconButton(
                        key: const Key('import-rename-button'),
                        tooltip: 'Salvar nome',
                        icon: const Icon(Icons.check_rounded),
                        onPressed: _toggleNameEditor,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _reportName,
                          key: const Key('import-name'),
                          style: textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        key: const Key('import-rename-button'),
                        tooltip: 'Renomear relatório',
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                        onPressed: _toggleNameEditor,
                      ),
                    ],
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
          if (diff != null) ...[
            const SizedBox(height: AppSpacing.md),
            _DiffCard(
              diff: diff,
              showAll: _showAllDiffs,
              maxInitialItems: _initialVisibleDiffs,
              onShowAll: () => setState(() => _showAllDiffs = true),
            ),
          ],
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
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  key: const Key('confirm-import'),
                  onPressed: _confirm,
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

class _DiffCard extends StatelessWidget {
  const _DiffCard({
    required this.diff,
    required this.showAll,
    required this.maxInitialItems,
    required this.onShowAll,
  });

  final BackupDiff diff;
  final bool showAll;
  final int maxInitialItems;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    if (!diff.hasChanges) {
      return AppCard(
        key: const Key('import-diff-empty'),
        tone: AppCardTone.subtle,
        padding: AppSpacing.cardPadding,
        child: Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 18,
              color: colors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Nenhuma diferença em relação ao relatório ativo.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final rows = <_DiffDisplayRow>[
      if (diff.monthlySurplusChanged)
        _DiffDisplayRow(
          kind: DiffKind.updated,
          group: 'Mês base',
          label: 'Sobra mensal para investir',
          detail:
              '${formatCents(diff.monthlySurplusBeforeCents)} → '
              '${formatCents(diff.monthlySurplusAfterCents)}',
        ),
      if (diff.initialInvestmentChanged)
        _DiffDisplayRow(
          kind: DiffKind.updated,
          group: 'Investimento',
          label: 'Valor investido inicial',
          detail:
              '${formatCents(diff.initialInvestmentBeforeCents)} '
              '(${diff.initialMonthBefore.label}) → '
              '${formatCents(diff.initialInvestmentAfterCents)} '
              '(${diff.initialMonthAfter.label})',
        ),
      for (final (group, list) in [
        ('Cartões', diff.cards),
        ('Faturas dos meses', diff.invoices),
        ('Receitas fixas', diff.recurringIncomes),
        ('Despesas fixas', diff.recurringExpenses),
        ('Itens anuais', diff.annualItems),
        ('Lançamentos dos meses', diff.monthEntries),
        ('Rendimentos e prejuízos', diff.investmentMoves),
      ])
        for (final item in list)
          _DiffDisplayRow(
            kind: item.kind,
            group: group,
            label: item.label,
            detail: item.detail,
          ),
    ];

    final visible = showAll || rows.length <= maxInitialItems
        ? rows
        : rows.take(maxInitialItems).toList();
    final remaining = rows.length - visible.length;

    return AppCard(
      key: const Key('import-diff-card'),
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.compare_arrows_rounded,
                size: 18,
                color: colors.brandGoldText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${diff.totalChanges} '
                  '${diff.totalChanges == 1 ? 'alteração' : 'alterações'} '
                  'em relação ao relatório ativo',
                  style: textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _DiffRowWidget(row: visible[i]),
          ],
          if (remaining > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              key: const Key('import-diff-show-all'),
              onPressed: onShowAll,
              child: Text('Ver todas as ${rows.length} alterações'),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiffDisplayRow {
  const _DiffDisplayRow({
    required this.kind,
    required this.group,
    required this.label,
    this.detail,
  });

  final DiffKind kind;
  final String group;
  final String label;
  final String? detail;
}

class _DiffRowWidget extends StatelessWidget {
  const _DiffRowWidget({required this.row});

  final _DiffDisplayRow row;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final (symbol, color) = switch (row.kind) {
      DiffKind.added => ('+', colors.positive),
      DiffKind.updated => ('~', colors.brandGoldText),
      DiffKind.removed => ('−', colors.negative),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          child: Text(
            symbol,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${row.group} · ${row.label}',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (row.detail != null)
                Text(
                  row.detail!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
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
