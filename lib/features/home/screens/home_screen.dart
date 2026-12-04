import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/entry_section.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';
import '../store/month_store.dart';
import '../widgets/card_goals_card.dart';

/// Início: metas dos cartões, despesas, receitas e resumo do mês. Só o valor
/// atual das faturas é editável aqui.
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
              final entries = store.entries.value.where((e) => !e.isSkipped);
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (s.cards.isNotEmpty)
                    CardGoalsCard(store: store, summary: s)
                  else
                    CardGoalsEmpty(onRegister: onOpenBase),
                  _EntriesCard(
                    key: const Key('expenses-card'),
                    title: 'Despesas gerais',
                    hint: 'Sem as faturas dos cartões',
                    totalCents: s.expensesCents,
                    entries: entries.where((e) => e.kind == EntryKind.expense),
                    emptyText: 'Nenhuma despesa neste mês.',
                  ),
                  _EntriesCard(
                    key: const Key('incomes-card'),
                    title: 'Receitas totais',
                    totalCents: s.incomesCents,
                    entries: entries.where((e) => e.kind == EntryKind.income),
                    emptyText: 'Nenhuma receita neste mês.',
                  ),
                  _ExpandableCard(
                    key: const Key('summary-card'),
                    header: Column(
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
                          color: balanceColor(context, s.forecastBalanceCents),
                        ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            ValueRow('Receita prevista', s.incomesCents),
                            ValueRow('Gasto até agora', s.spentCents),
                            ValueRow('Gasto previsto', s.forecastSpentCents),
                            ValueRow('• Despesas', s.expensesCents),
                            ValueRow('• Faturas dos cartões', s.invoicesCents),
                          ],
                        ),
                      ),
                    ],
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

class _ExpandableCard extends StatelessWidget {
  const _ExpandableCard({
    super.key,
    required this.header,
    required this.children,
  });

  final Widget header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      shape: const Border(),
      title: header,
      children: children,
    ),
  );
}

/// Total de receitas ou despesas. Expandido, lista cada uma (só leitura).
class _EntriesCard extends StatelessWidget {
  const _EntriesCard({
    super.key,
    required this.title,
    required this.totalCents,
    required this.entries,
    required this.emptyText,
    this.hint,
  });

  final String title;
  final int totalCents;
  final Iterable<MonthEntry> entries;
  final String emptyText;
  final String? hint;

  @override
  Widget build(BuildContext context) => _ExpandableCard(
    header: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueRow(title, totalCents, bold: true),
        if (hint != null)
          Text(hint!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
    children: [
      for (final e in sortedByDay(entries))
        EntryTile(entry: e, subtitle: entryTags(e)),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(emptyText),
        ),
    ],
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
