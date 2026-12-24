import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/payment_history.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_tile.dart';
import '../store/payment_history_store.dart';

/// Detalhamento de uma linha de despesa do Mês atual (somente leitura): os
/// itens do mês selecionado e os pagamentos já feitos nos outros meses.
class ExpenseDetailScreen extends StatefulWidget {
  const ExpenseDetailScreen({
    super.key,
    required this.title,
    required this.matches,
  });

  final String title;

  /// Quais lançamentos fazem parte desta linha.
  final bool Function(MonthEntry) matches;

  static void open(
    BuildContext context, {
    required String title,
    required bool Function(MonthEntry) matches,
  }) => unawaited(
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExpenseDetailScreen(title: title, matches: matches),
      ),
    ),
  );

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends State<ExpenseDetailScreen> {
  final _month = getIt<MonthStore>();
  late final _history = PaymentHistoryStore(dataSource: _month.dataSource)
    ..startListening();

  @override
  void dispose() {
    _history.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SignalBuilder(
        builder: (context) {
          final selected = _month.selectedMonth.value;
          final current = [
            for (final e in _month.entries.value)
              if ((!e.isSkipped || e.isPaidEarly) && widget.matches(e)) e,
          ];
          final hasError = _history.hasError.value;
          final ready = !_history.isLoading.value && !hasError;
          final history = PaymentHistory.of(
            _history.entriesByMonth.value,
            widget.matches,
          );
          final others = [
            for (final m in history.months)
              if (m.month != selected) m,
          ];
          return ListView(
            padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 28),
            children: [
              if (hasError)
                const _Message('Não foi possível carregar o histórico.')
              else if (!ready)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                AppCard(
                  key: const Key('payment-history-summary'),
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _countLabel(history.count),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (history.count > 0)
                        ValueRow('Total pago', history.totalCents),
                    ],
                  ),
                ),
              SectionHeader(selected.label),
              if (current.isEmpty)
                const _Message('Nada neste mês.')
              else
                _EntriesCard(current),
              if (ready && others.isNotEmpty) ...[
                const SectionHeader('Outros meses'),
                for (final m in others) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: ValueRow(
                      m.month.label,
                      m.totalCents,
                      labelColor: colors.textPrimary,
                    ),
                  ),
                  _EntriesCard(m.payments),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  static String _countLabel(int count) => switch (count) {
    0 => 'Nenhum pagamento feito ainda',
    1 => '1 pagamento feito',
    _ => '$count pagamentos feitos',
  };
}

class _EntriesCard extends StatelessWidget {
  const _EntriesCard(this.entries);

  final List<MonthEntry> entries;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: 52, color: context.appColors.border),
            _PaymentTile(entries[i]),
          ],
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile(this.entry);

  final MonthEntry entry;

  String get _status {
    if (entry.isPaidEarly) {
      return 'Já paga em ${entry.paidInMonthKey!.label}';
    }
    if (entry.isDone) {
      final day = entry.paidOn;
      return day == null
          ? 'Pago · Dia não informado'
          : 'Pago em ${_two(day.day)}/${_two(day.month)}/${day.year}';
    }
    return entry.kind == EntryKind.card ? 'Em aberto' : 'A pagar';
  }

  int get _amountCents {
    if (entry.isPaidEarly) return 0;
    return entry.kind == EntryKind.card ? entry.realCents : entry.forecastCents;
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final category = entry.category?.trim() ?? '';
    return FlowTile(
      title: entry.name,
      status: category.isEmpty ? _status : '$_status · $category',
      amountCents: _amountCents,
      done: entry.isDone || entry.isPaidEarly,
      note: entry.note,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.appColors.textSecondary),
      ),
    );
  }
}
