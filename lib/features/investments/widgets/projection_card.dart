import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/investment_projection.dart';
import '../../shared/widgets/form_fields.dart';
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
  Widget build(BuildContext context) => Watch((context) {
    final points = store.projectionFrom(month);
    final largest = points.fold(
      0,
      (max, p) => p.balanceCents > max ? p.balanceCents : max,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Projeção', style: Theme.of(context).textTheme.titleMedium),
            Text(
              'Investindo ${formatCents(store.monthlyCents.value)} por mês, '
              'a sobra do Mês base.',
            ),
            ListTile(
              key: const Key('annual-rate'),
              contentPadding: EdgeInsets.zero,
              title: Text('${formatRate(settings.annualRateBps)} ao ano'),
              subtitle: settings.selicUpdatedAt == null
                  ? null
                  : Text(
                      'Selic de ${formatBackupDate(settings.selicUpdatedAt!)}',
                    ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editRate(context),
            ),
            Watch(
              (context) => OutlinedButton.icon(
                key: const Key('update-selic'),
                icon: const Icon(Icons.refresh),
                label: Text(
                  store.updatingSelic.value ? 'Buscando...' : 'Atualizar Selic',
                ),
                onPressed: store.updatingSelic.value ? null : store.updateSelic,
              ),
            ),
            for (final p in points) _ProjectionRow(point: p, largest: largest),
            const SizedBox(height: 12),
            Text(
              'Estimativa com juros compostos, sem descontar impostos. Os valores de hoje '
              'descontam uma inflação de ${formatRate(projectionInflationBps)} ao ano.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  });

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
            const SizedBox(height: 12),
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
    final cs = Theme.of(context).colorScheme;
    final fraction = largest == 0 || point.balanceCents < 0
        ? 0.0
        : point.balanceCents / largest;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueRow(
            point.years == 1 ? '1 ano' : '${point.years} anos',
            point.balanceCents,
            bold: true,
          ),
          FractionallySizedBox(
            widthFactor: fraction,
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Renda passiva: ${formatCents(point.monthlyIncomeCents)} por mês',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Em valores de hoje: ${formatCents(point.monthlyIncomeTodayCents)} '
            'por mês (patrimônio ${formatCents(point.balanceTodayCents)})',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
