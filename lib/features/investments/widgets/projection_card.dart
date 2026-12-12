import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/investment_projection.dart';
import '../store/investment_store.dart';

/// Patrimônio e renda passiva ao longo dos anos, com a taxa editável.
class ProjectionCard extends StatelessWidget {
  const ProjectionCard({
    super.key,
    required this.store,
    required this.settings,
    required this.month,
  });

  final InvestmentStore store;
  final AppSettings settings;
  final MonthKey month;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return SignalBuilder(
      builder: (context) {
      final points = store.projectionFrom(month);
      final largest = points.fold(
        0,
        (max, p) => p.balanceCents > max ? p.balanceCents : max,
      );
      return AppCard(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const AppIconBadge(
                  Icons.auto_graph_rounded,
                  tone: AppBadgeTone.gold,
                  size: 34,
                  iconSize: 18,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Projeção', style: textTheme.titleMedium),
                      Text(
                        'Investindo ${formatCents(store.monthlyCents.value)} '
                        'por mês, a sobra do Mês base.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              tone: AppCardTone.subtle,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    key: const Key('annual-rate'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${formatRate(settings.annualRateBps)} ao ano',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: settings.selicUpdatedAt == null
                        ? null
                        : Text(
                            'Selic de '
                            '${formatBackupDate(settings.selicUpdatedAt!)}',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                    trailing: Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: colors.brandGoldText,
                    ),
                    onTap: () => _editRate(context),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SignalBuilder(
                    builder: (context) => OutlinedButton.icon(
                      key: const Key('update-selic'),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        store.updatingSelic.value
                            ? 'Buscando...'
                            : 'Atualizar Selic',
                      ),
                      onPressed:
                          store.updatingSelic.value ? null : store.updateSelic,
                    ),
                  ),
                ],
              ),
            ),
            for (final p in points) _ProjectionRow(point: p, largest: largest),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Estimativa com juros compostos, sem descontar impostos. Os valores de hoje '
              'descontam uma inflação de ${formatRate(projectionInflationBps)} ao ano.',
              style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      );
    });
  }

  Future<void> _editRate(BuildContext context) {
    final rate = TextEditingController(
      text: formatRate(settings.annualRateBps).replaceAll('%', ''),
    );
    final formKey = GlobalKey<FormState>();
    return showFormSheet<void>(
      context,
      title: 'Taxa anual',
      builder: (context) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('rate-field'),
              controller: rate,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Taxa ao ano',
                suffixText: '%',
              ),
              validator: (v) =>
                  parseRate(v ?? '') == null ? 'Taxa entre 0 e 100%' : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('rate-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.setAnnualRate(parseRate(rate.text)!);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Uma linha do gráfico de barras: os valores ficam sempre escritos.
class _ProjectionRow extends StatelessWidget {
  const _ProjectionRow({required this.point, required this.largest});

  final ProjectionPoint point;
  final int largest;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final fraction = largest == 0 || point.balanceCents < 0
        ? 0.0
        : (point.balanceCents / largest).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueRow(
            point.years == 1 ? '1 ano' : '${point.years} anos',
            point.balanceCents,
            bold: true,
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: AppRadii.pillAll,
            child: Container(
              height: 9,
              width: double.infinity,
              color: colors.subtle,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppPalette.gold,
                    borderRadius: AppRadii.pillAll,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            'Renda passiva: ${formatCents(point.monthlyIncomeCents)} por mês',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          Text(
            'Em valores de hoje: ${formatCents(point.monthlyIncomeTodayCents)} '
            'por mês (patrimônio ${formatCents(point.balanceTodayCents)})',
            style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
