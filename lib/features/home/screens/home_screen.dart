import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/month_pendencies.dart';
import '../../../domain/rules/month_summary.dart';
import '../../investments/store/investment_store.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/entry_sheets.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';
import '../store/month_store.dart';
import '../widgets/close_month_sheet.dart';

/// Início: resumo do mês, cartões, investimento, pendências, avisos e fechamento.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final investment = getIt<InvestmentStore>();
    final base = getIt<BaseStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Início')),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: Watch((context) {
              final s = store.summary.value;
              final pendencies = store.pendencies.value;
              final unclosed = store.unclosedPrevious.value;
              final backupDue = base.backupReminderDue.value;
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (unclosed.isNotEmpty)
                    _UnclosedBanner(
                      months: unclosed,
                      onOpenMonth: store.selectMonth,
                    ),
                  if (backupDue)
                    _BackupReminderCard(onOpenSettings: onOpenSettings),
                  _SummaryCard(summary: s),
                  if (s.cards.isNotEmpty) _CardsCard(store: store, summary: s),
                  _InvestmentCard(
                    balance: investment.currentBalance.value,
                    delta: s.investmentDeltaCents,
                    expected: store.expectedBalance.value,
                  ),
                  if (!pendencies.isEmpty)
                    _PendenciesCard(store: store, pendencies: pendencies),
                  const SizedBox(height: 8),
                  if (store.isClosed.value)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.lock_open),
                      label: const Text('Reabrir mês'),
                      onPressed: store.reopen,
                    )
                  else
                    FilledButton.icon(
                      key: const Key('close-month'),
                      icon: const Icon(Icons.lock),
                      label: const Text('Fechar mês'),
                      onPressed: () => showCloseMonthSheet(context, store),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _UnclosedBanner extends StatelessWidget {
  const _UnclosedBanner({required this.months, required this.onOpenMonth});

  final List<MonthKey> months;
  final void Function(MonthKey) onOpenMonth;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final first = months.first;
    final title = months.length == 1
        ? '${_cap(first.label)} ainda não foi fechado'
        : '${months.length} meses anteriores ainda não foram fechados';
    final subtitle = months.length == 1
        ? 'Feche os meses em ordem antes de fechar o mês atual.'
        : months.map((m) => m.label).join(', ');
    return Card(
      key: const Key('unclosed-previous-banner'),
      color: cs.secondaryContainer,
      child: ListTile(
        leading: Icon(Icons.warning_amber_rounded, color: cs.onSecondaryContainer),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: TextButton(
          key: const Key('open-unclosed-month'),
          onPressed: () => onOpenMonth(first),
          child: const Text('Ver'),
        ),
      ),
    );
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _BackupReminderCard extends StatelessWidget {
  const _BackupReminderCard({this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('backup-reminder-card'),
      child: ListTile(
        leading: const Icon(Icons.backup_outlined),
        title: const Text('Lembrete de backup'),
        subtitle: const Text(
          'Faz mais de 30 dias desde o último backup. Seus dados ficam só neste aparelho.',
        ),
        trailing: onOpenSettings == null
            ? null
            : TextButton(
                onPressed: onOpenSettings,
                child: const Text('Backup'),
              ),
      ),
    );
  }
}

class _PendenciesCard extends StatelessWidget {
  const _PendenciesCard({required this.store, required this.pendencies});

  final MonthStore store;
  final MonthPendencies pendencies;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final header = pendencies.overdueCount > 0
        ? 'Pendências do mês (${pendencies.totalCount} · ${pendencies.overdueCount} atrasada(s))'
        : 'Pendências do mês (${pendencies.totalCount})';
    return Card(
      key: const Key('pendencies-card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  Icon(
                    Icons.pending_actions,
                    size: 20,
                    color: pendencies.overdueCount > 0 ? cs.error : cs.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      header,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            for (final p in pendencies.all)
              EntryTile(
                entry: p.entry,
                overdue: p.isOverdue,
                subtitle: p.entry.kind == EntryKind.income
                    ? 'receita'
                    : p.entry.kind == EntryKind.card
                    ? 'fatura'
                    : 'despesa',
                onTap: () => p.entry.kind == EntryKind.card
                    ? showCardSheet(context, store, p.entry)
                    : showEntrySheet(context, store, p.entry),
                onConfirm: () => store.confirm(p.entry),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final balance = summary.balanceCents;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo do mês',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ValueRow('Receitas', summary.incomesCents),
            ValueRow('Despesas', summary.expensesCents),
            const Divider(),
            ValueRow(
              balance >= 0 ? 'Sobra' : 'Déficit',
              balance,
              bold: true,
              color: balanceColor(context, balance),
            ),
            const SizedBox(height: 4),
            Text(
              'Recebido ${formatCents(summary.receivedCents)} · '
              'pago ${formatCents(summary.paidCents)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CardsCard extends StatelessWidget {
  const _CardsCard({required this.store, required this.summary});

  final MonthStore store;
  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ValueRow(
                'Cartões (total das faturas)',
                summary.cardsTotalCents,
                bold: true,
              ),
            ),
            for (final c in summary.cards)
              ListTile(
                onTap: () => showCardSheet(context, store, c.entry),
                title: Text(c.entry.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: c.usage.clamp(0, 1).toDouble(),
                      color: c.usage > 1
                          ? cs.error
                          : c.usage >= 0.8
                          ? Colors.amber.shade700
                          : Colors.green.shade700,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Meta ${formatCents(c.goalCents)} · real '
                      '${c.actualCents == null ? '—' : formatCents(c.actualCents!)}'
                      ' · dia ${c.entry.day ?? '—'}',
                    ),
                  ],
                ),
                trailing: Text(
                  formatCents(c.balanceCents),
                  style: TextStyle(
                    color: balanceColor(context, c.balanceCents),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InvestmentCard extends StatelessWidget {
  const _InvestmentCard({
    required this.balance,
    required this.delta,
    required this.expected,
  });

  final int balance;
  final int delta;
  final int expected;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ValueRow('Investimento (saldo atual)', balance, bold: true),
            ValueRow(
              'Entra ou sai no fechamento',
              delta,
              color: balanceColor(context, delta),
            ),
            ValueRow('Saldo esperado após fechar', expected),
          ],
        ),
      ),
    );
  }
}
