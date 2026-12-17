import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../store/base_store.dart';

/// Lista somente leitura de relatórios disponíveis. Tocar escolhe qual relatório
/// visualizar no app. Criação/renomeação/exclusão acontecem via IA (MCP).
class ReportsSection extends StatelessWidget {
  const ReportsSection({super.key, required this.store});

  final BaseStore store;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SignalBuilder(
      builder: (context) {
        final reports = store.reports.value;
        return Column(
          children: [
            for (var i = 0; i < reports.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 52, color: colors.border),
              _reportTile(context, reports[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _reportTile(BuildContext context, Report report) {
    final colors = context.appColors;
    return Container(
      color: report.isActive
          ? colors.brandGoldSoft.withValues(alpha: 0.45)
          : null,
      child: ListTile(
        key: Key('report-${report.id}'),
        selected: report.isActive,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        leading: Icon(
          report.isActive
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: report.isActive ? colors.brandGoldText : colors.textMuted,
        ),
        title: Text(
          report.name,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontWeight: report.isActive ? FontWeight.w700 : FontWeight.w500,
            color: colors.textPrimary,
          ),
        ),
        subtitle: report.isActive
            ? Text(
                'Ativo',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.brandGoldText,
                ),
              )
            : null,
        onTap: report.isActive ? null : () => store.selectReport(report.id),
      ),
    );
  }
}
