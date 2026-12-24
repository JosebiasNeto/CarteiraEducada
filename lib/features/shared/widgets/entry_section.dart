import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/card_banks.dart';
import '../../../domain/rules/month_summary.dart';
import '../../../domain/rules/one_off_expenses.dart';
import 'entry_tile.dart';

/// O que identifica um lançamento na lista, além do nome e do valor.
String? entryTags(MonthEntry e) {
  final category = e.category?.trim() ?? '';
  final tags = [
    if (e.source == EntrySource.annual) 'anual',
    if (e.source == EntrySource.oneOff) 'avulsa',
    if (e.source == EntrySource.adjustment) 'ajuste',
    if (category.isNotEmpty) category,
    if (e.isInvestmentMove)
      e.kind == EntryKind.income
          ? 'saque do investimento'
          : 'depósito no investimento',
  ];
  return tags.isEmpty ? null : tags.join(' · ');
}

/// Card da aba Mês atual (somente leitura): o realizado contra o esperado no
/// cabeçalho e, dentro, os lançamentos agrupados entre previsto no Mês base,
/// cartões por banco e fora do Mês base.
class EntrySection extends StatelessWidget {
  const EntrySection({
    super.key,
    required this.title,
    required this.icon,
    required this.tone,
    required this.realizedCents,
    required this.expectedCents,
    required this.realized,
    required this.pending,
    required this.emptyText,
    this.invoices = const [],
    this.paidEarly = const [],
    this.oneOffs = const [],
    this.onOpen,
  });

  final String title;
  final IconData icon;
  final AppBadgeTone tone;
  final int realizedCents;
  final int expectedCents;
  final List<MonthEntry> realized;
  final List<MonthEntry> pending;
  final String emptyText;

  /// Faturas de cartão do mês, uma linha por banco (sem meta).
  final List<BankInvoice> invoices;

  /// Lançamentos deste mês já pagos ou recebidos antes, em outro.
  final List<MonthEntry> paidEarly;

  /// Despesas avulsas do mês, mostradas numa linha só.
  final List<MonthEntry> oneOffs;

  /// Abre o detalhamento de uma linha: título e quais lançamentos ela reúne.
  final void Function(String title, bool Function(MonthEntry) matches)? onOpen;

  Widget _entry(MonthEntry e) => EntryTile(
    entry: e,
    subtitle: entryTags(e),
    onTap: onOpen == null
        ? null
        : () => onOpen!(
            e.name,
            (other) =>
                other.kind == e.kind &&
                other.source == e.source &&
                other.sourceId == e.sourceId &&
                (e.sourceId != null || other.name == e.name),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final baseRows = <Widget>[
      for (final e in realized)
        if (!isOutsideBase(e)) _entry(e),
      for (final e in pending)
        if (!isOutsideBase(e)) _entry(e),
      for (final e in paidEarly) _entry(e),
    ];
    final cardRows = <Widget>[
      for (final invoice in invoices)
        BankInvoiceTile(
          invoice: invoice,
          onTap: onOpen == null
              ? null
              : () => onOpen!(
                  invoice.label,
                  (e) =>
                      e.kind == EntryKind.card && invoice.contains(e.sourceId),
                ),
        ),
    ];
    final outsideRows = <Widget>[
      for (final e in realized)
        if (isOutsideBase(e)) _entry(e),
      for (final e in pending)
        if (isOutsideBase(e)) _entry(e),
      if (oneOffs.isNotEmpty)
        OneOffExpensesTile(
          key: const Key('one-off-expenses-tile'),
          entries: oneOffs,
          onTap: onOpen == null
              ? null
              : () => onOpen!('Despesas avulsas', isOneOffExpense),
        ),
    ];
    final groups = [
      if (baseRows.isNotEmpty) ('Previsto no Mês base', baseRows),
      if (cardRows.isNotEmpty) ('Cartões', cardRows),
      if (outsideRows.isNotEmpty) ('Fora do Mês base', outsideRows),
    ];
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ExpansionTile(
        initiallyExpanded: true,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        iconColor: colors.textSecondary,
        collapsedIconColor: colors.textSecondary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconBadge(icon, tone: tone, size: 30, iconSize: 16),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(title, style: textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ValueRow('Realizadas', realizedCents, bold: true, large: true),
            ValueRow('Esperadas', expectedCents),
          ],
        ),
        children: [
          Divider(height: 1, color: colors.border),
          for (var g = 0; g < groups.length; g++) ...[
            if (g > 0) Divider(height: 1, color: colors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  groups[g].$1,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
            for (var i = 0; i < groups[g].$2.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 52, color: colors.border),
              groups[g].$2[i],
            ],
          ],
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Text(
                emptyText,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
