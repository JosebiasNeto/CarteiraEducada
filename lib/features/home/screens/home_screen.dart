import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/rules/month_summary.dart';
import '../../investments/store/investment_store.dart';
import '../../shared/widgets/entry_sheets.dart';
import '../../shared/widgets/form_fields.dart';
import '../../shared/widgets/month_header.dart';
import '../store/month_store.dart';
import '../widgets/close_month_sheet.dart';

/// Início: resumo do mês, cartões, investimento, pendências e fechamento.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    final investment = getIt<InvestmentStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('Início')),
      body: Column(
        children: [
          MonthHeader(store: store),
          Expanded(
            child: Watch((context) {
              final s = store.summary.value;
              return ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  _SummaryCard(summary: s),
                  if (s.cards.isNotEmpty) _CardsCard(store: store, summary: s),
                  _InvestmentCard(
                    balance: investment.currentBalance.value,
                    delta: s.investmentDeltaCents,
                    expected: store.expectedBalance.value,
                  ),
                  if (s.pendingCount > 0)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.pending_actions),
                        title: Text(
                          '${s.pendingCount} lançamento(s) a confirmar',
                        ),
                      ),
                    ),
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
