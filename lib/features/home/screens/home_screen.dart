import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Início'),
            Watch(
              (context) => Text(
                base.activeReport.value?.name ?? '',
                key: const Key('active-report'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: Watch((context) {
              final s = store.summary.value;
              final removed = store.entries.value.where(
                (e) => e.kind == EntryKind.card && e.isSkipped,
              );
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (s.cards.isNotEmpty || removed.isNotEmpty)
                    CardGoalsCard(store: store, summary: s, removed: removed)
                  else
                    CardGoalsEmpty(onRegister: onOpenBase),
                  _TotalCard('Despesas gerais', s.expensesCents),
                  _TotalCard('Receitas totais', s.incomesCents),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      shape: const Border(),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Resumo do mês',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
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
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        ValueRow('Receita prevista', s.incomesCents),
                        ValueRow('Gasto até agora', s.spentCents),
                        ValueRow('Gasto previsto', s.forecastSpentCents),
                        ValueRow('• Despesas', s.expensesCents),
                        ValueRow('• Faturas dos cartões', s.invoicesCents),
                      ],
                    ),
                  ),
                  if (base.backupReminderDue.value)
                    _BackupReminderCard(onOpenSettings: onOpenSettings),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Só o nome e o total.
class _TotalCard extends StatelessWidget {
  const _TotalCard(this.label, this.cents);

  final String label;
  final int cents;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: ValueRow(label, cents, bold: true),
    ),
  );
}

class _BackupReminderCard extends StatelessWidget {
  const _BackupReminderCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => Card(
    key: const Key('backup-reminder-card'),
    child: ListTile(
      leading: const Icon(Icons.backup_outlined),
      title: const Text('Lembrete de backup'),
      subtitle: const Text(
        'Faz mais de 30 dias desde o último backup. Seus dados ficam só neste '
        'aparelho.',
      ),
      trailing: TextButton(
        onPressed: onOpenSettings,
        child: const Text('Backup'),
      ),
    ),
  );
}
