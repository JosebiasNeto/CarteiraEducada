import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/investment_store.dart';
import '../widgets/projection_card.dart';

/// Investimentos: só o valor investido, rendimentos, prejuízos e projeção.
class InvestmentsScreen extends StatelessWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<InvestmentStore>();
    final monthStore = getIt<MonthStore>();
    final base = getIt<BaseStore>();
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Investimentos')),
      body: Column(
        children: [
          MonthHeader(store: monthStore),
          Expanded(
            child: SignalBuilder(
              builder: (context) {
              final month = monthStore.selectedMonth.value;
              final settings = base.settings.value;
              final moves = store.moves.value
                  .where((m) => m.monthKey == month)
                  .toList();
              if (!store.ledger.value.counts(month)) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: AppCard(
                      padding: AppSpacing.heroPadding,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppIconBadge(
                            Icons.savings_outlined,
                            tone: AppBadgeTone.gold,
                            size: 48,
                            iconSize: 24,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Seu investimento começa em ${settings.firstMonth.label}. '
                            'Para mudar, edite o valor investido inicial em '
                            'Configurações.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              return ListView(
                padding: AppSpacing.screenPadding,
                children: [
                  _BalanceCard(store: store, month: month),
                  const SectionHeader('Rendimentos e prejuízos'),
                  AppCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < moves.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 68,
                              color: colors.border,
                            ),
                          _moveTile(context, store, moves[i]),
                        ],
                        if (moves.isNotEmpty)
                          Divider(height: 1, color: colors.border),
                        AddTile(
                          key: const Key('add-move'),
                          label: 'Lançar rendimento ou prejuízo',
                          onTap: () => _addMove(context, store, month),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ProjectionCard(
                    store: store,
                    settings: settings,
                    month: month,
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _moveTile(
    BuildContext context,
    InvestmentStore store,
    InvestmentMove move,
  ) {
    final colors = context.appColors;
    final isLoss = move.amountCents < 0;
    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.xs,
      ),
      leading: AppIconBadge(
        isLoss ? Icons.trending_down_rounded : Icons.trending_up_rounded,
        tone: isLoss ? AppBadgeTone.negative : AppBadgeTone.positive,
      ),
      title: Text(isLoss ? 'Prejuízo' : 'Rendimento'),
      subtitle: move.note == null
          ? null
          : Text(
              move.note!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatCents(move.amountCents),
            style: AppTypography.moneyMedium(
              isLoss ? colors.negative : colors.positive,
            ),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: colors.textMuted,
            ),
            onPressed: () => _confirmDelete(context, store, move),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    InvestmentStore store,
    InvestmentMove move,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          move.amountCents < 0 ? 'Excluir prejuízo?' : 'Excluir rendimento?',
        ),
        content: const Text('O valor investido é recalculado.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-delete-move'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) await store.deleteMove(move);
  }

  Future<void> _addMove(
    BuildContext context,
    InvestmentStore store,
    MonthKey month,
  ) {
    final value = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var isLoss = false;
    return showFormSheet<void>(
      context,
      title: 'Lançar em ${month.label}',
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Rendimento')),
                  ButtonSegment(value: true, label: Text('Prejuízo')),
                ],
                selected: {isLoss},
                onSelectionChanged: (s) => setState(() => isLoss = s.single),
              ),
              const SizedBox(height: AppSpacing.md),
              MoneyField(
                key: const Key('move-value'),
                controller: value,
                autofocus: true,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('move-note'),
                controller: note,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('move-save'),
                child: const Text('Lançar'),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final cents = parseCents(value.text)!;
                  final noteText = note.text.trim();
                  await store.addMove(
                    month,
                    isLoss ? -cents : cents,
                    note: noteText.isEmpty ? null : noteText,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O valor investido no mês e de onde ele vem.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.store, required this.month});

  final InvestmentStore store;
  final MonthKey month;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ledger = store.ledger.value;
    return AppCard(
      tone: AppCardTone.hero,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PATRIMÔNIO ACUMULADO',
            style: AppTypography.eyebrow(AppPalette.gold),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Valor investido em ${month.label}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.heroMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatCents(ledger.balanceAtEndOf(month)),
            key: const Key('investment-balance'),
            style: AppTypography.moneyHero(colors.heroOnSurface),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, color: colors.heroBorder),
          ),
          ValueRow(
            'Rendimentos',
            ledger.gainsIn(month),
            onDark: true,
            color: AppPalette.positiveDark,
          ),
          ValueRow(
            'Prejuízos',
            -ledger.lossesIn(month),
            onDark: true,
            color: AppPalette.negativeDark,
          ),
        ],
      ),
    );
  }
}
