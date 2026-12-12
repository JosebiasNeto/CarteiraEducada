import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';
import '../store/month_store.dart';
import '../widgets/card_goals_card.dart';

/// Início: metas dos cartões, total de despesas, total de receitas e resumo do
/// mês. Só as faturas são editáveis aqui.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenBase,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenBase;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const AppBrandMark(size: 28),
            const SizedBox(width: AppSpacing.sm + 2),
            const Text('Início'),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: SignalBuilder(
                builder: (context) {
                  final name = base.activeReport.value?.name ?? '';
                return AppBadge(
                  name,
                  key: const Key('active-report'),
                  tone: AppBadgeTone.gold,
                );
              }),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: SignalBuilder(
              builder: (context) {
                final s = store.summary.value;
              final removed = store.entries.value.where(
                (e) => e.kind == EntryKind.card && e.isSkipped,
              );
              return ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  if (s.cards.isNotEmpty || removed.isNotEmpty)
                    CardGoalsCard(store: store, summary: s, removed: removed)
                  else
                    CardGoalsEmpty(onRegister: onOpenBase),
                  const SizedBox(height: AppSpacing.md),
                  TotalCard(
                    'Despesas gerais',
                    s.expensesCents,
                    icon: Icons.arrow_downward_rounded,
                    tone: AppTotalTone.expense,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TotalCard(
                    'Receitas totais',
                    s.incomesCents,
                    icon: Icons.arrow_upward_rounded,
                    tone: AppTotalTone.income,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Resumo do mês',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ValueRow(
                            'Receita − gasto até agora',
                            s.availableNowCents,
                            bold: true,
                            color: balanceColor(context, s.availableNowCents),
                          ),
                          ValueRow(
                            'Receita − gasto previsto',
                            s.forecastBalanceCents,
                            bold: true,
                            color: balanceColor(
                              context,
                              s.forecastBalanceCents,
                            ),
                          ),
                        ],
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      children: [
                        Divider(height: 1, color: colors.border),
                        const SizedBox(height: AppSpacing.sm),
                        ValueRow('Receita prevista', s.incomesCents),
                        ValueRow('Gasto até agora', s.spentCents),
                        ValueRow('Gasto previsto', s.forecastSpentCents),
                        ValueRow('• Despesas', s.expensesCents),
                        ValueRow('• Faturas dos cartões', s.invoicesCents),
                      ],
                    ),
                  ),
                  if (base.backupReminderDue.value) ...[
                    const SizedBox(height: AppSpacing.md),
                    _BackupReminderCard(onOpenSettings: onOpenSettings),
                  ],
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _BackupReminderCard extends StatelessWidget {
  const _BackupReminderCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppCard(
      key: const Key('backup-reminder-card'),
      tone: AppCardTone.warning,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: const AppIconBadge(
          Icons.backup_outlined,
          tone: AppBadgeTone.warning,
        ),
        title: Text(
          'Lembrete de backup',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          'Faz mais de 30 dias desde o último backup. Seus dados ficam só neste '
          'aparelho.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colors.textSecondary,
          ),
        ),
        trailing: TextButton(
          onPressed: onOpenSettings,
          child: const Text('Backup'),
        ),
      ),
    );
  }
}
