import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../data/backup/backup_service.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_import.dart';
import '../../../domain/rules/base_versioning.dart';
import '../../investments/store/investment_store.dart';
import '../../shared/widgets/entry_tile.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/base_store.dart';
import '../widgets/base_item_sheets.dart';
import '../widgets/reports_section.dart';
import 'import_preview_screen.dart';

/// Configurações: mês base, cartões, anuais, investimento inicial,
/// primeiro mês, relatórios e o arquivo único de backup e conversa com IA.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<BaseStore>();
    final investment = getIt<InvestmentStore>();
    final backup = getIt<BackupService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Watch((context) {
        final recurring = store.activeRecurring.value;
        final incomes = recurring.where((i) => i.kind == FlowKind.income);
        final expenses = recurring.where((i) => i.kind == FlowKind.expense);
        final cards = store.activeCards.value;
        final annual = store.activeAnnual.value;
        final settings = store.settings.value;
        final applyChoices = applyFromOptions(
          today: store.today,
          months: investment.months.value,
        );

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SectionHeader('Receitas fixas (mês base)'),
            for (final i in incomes) _recurringTile(context, store, i, applyChoices),
            _AddTile(
              key: const Key('add-income'),
              label: 'Adicionar receita fixa',
              onTap: () => showRecurringSheet(
                context,
                store,
                kind: FlowKind.income,
                applyFromChoices: applyChoices,
              ),
            ),
            const SectionHeader('Despesas fixas (mês base)'),
            for (final i in expenses)
              _recurringTile(context, store, i, applyChoices),
            _AddTile(
              key: const Key('add-expense'),
              label: 'Adicionar despesa fixa',
              onTap: () => showRecurringSheet(
                context,
                store,
                kind: FlowKind.expense,
                applyFromChoices: applyChoices,
              ),
            ),
            const SectionHeader('Cartões e metas'),
            for (final c in cards) _cardTile(context, store, c, applyChoices),
            _AddTile(
              key: const Key('add-card'),
              label: 'Adicionar cartão',
              onTap: () => showCardEditSheet(
                context,
                store,
                applyFromChoices: applyChoices,
              ),
            ),
            const SectionHeader('Itens anuais'),
            for (final a in annual) _annualTile(context, store, a, applyChoices),
            _AddTile(
              label: 'Adicionar item anual',
              onTap: () => showAnnualSheet(
                context,
                store,
                applyFromChoices: applyChoices,
              ),
            ),
            const SectionHeader('Investimento'),
            ListTile(
              key: const Key('initial-investment'),
              leading: const Icon(Icons.savings_outlined),
              title: const Text('Valor investido inicial'),
              subtitle: Text('No começo de ${settings.firstMonth.label}'),
              trailing: Text(formatCents(settings.initialInvestmentCents)),
              onTap: () => _editInitial(context, store, settings),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Primeiro mês do app'),
              subtitle: const Text(
                'Meses antes dele não contam no investimento',
              ),
              trailing: Text(settings.firstMonth.label),
              onTap: () => _editFirstMonth(context, store, settings),
            ),
            const SectionHeader('Relatórios'),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Cada relatório tem os próprios dados. Toque em um para usá-lo '
                'em todo o app.',
              ),
            ),
            ReportsSection(store: store),
            const SectionHeader('Backup e conversa com IA'),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'O mesmo arquivo serve para guardar seus dados e para conversar '
                'com a IA que você já usa (ChatGPT, Claude, Gemini). Envie o '
                'arquivo para ela, peça mudanças e importe o arquivo que ela '
                'devolver: ele vira um relatório novo. O app não acessa a '
                'internet: você escolhe com quem compartilhar.',
              ),
            ),
            ListTile(
              key: const Key('backup-export'),
              leading: const Icon(Icons.ios_share),
              title: const Text('Exportar relatório ativo'),
              subtitle: Text(
                settings.lastBackupAt == null
                    ? 'Nenhum backup feito ainda'
                    : 'Último backup: ${formatBackupDate(settings.lastBackupAt!)}',
              ),
              onTap: () => _exportBackup(context, store, backup),
            ),
            ListTile(
              key: const Key('backup-restore'),
              leading: const Icon(Icons.file_open_outlined),
              title: const Text('Importar arquivo'),
              subtitle: const Text(
                'Backup ou arquivo da IA. Sempre cria um relatório novo',
              ),
              onTap: () => _importBackup(context, store, backup),
            ),
          ],
        );
      }),
    );
  }

  Widget _recurringTile(
    BuildContext context,
    BaseStore store,
    RecurringItem item,
    List<MonthKey> applyChoices,
  ) {
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final nextChange = activeNow ? item.nextChangeAfter(store.today) : null;
    final parts = [
      if (shown.day != null) 'dia ${shown.day}',
      if (shown.paidWithCardId != null)
        'no cartão ${store.cardName(shown.paidWithCardId) ?? ''}',
      if (shown.isInvestmentMove)
        shown.kind == FlowKind.income
            ? 'saque do investimento'
            : 'depósito no investimento',
      if (!activeNow && shown.validFrom != null)
        'a partir de ${shown.validFrom!.label}',
      if (nextChange != null)
        'muda em ${nextChange.validFrom!.label} para ${formatCents(nextChange.amountCents)}',
    ];
    return ListTile(
      title: Text(shown.name),
      subtitle: parts.isEmpty ? null : Text(parts.join(' · ')),
      trailing: Text(formatCents(shown.amountCents)),
      onTap: () => showRecurringSheet(
        context,
        store,
        kind: item.kind,
        item: item,
        applyFromChoices: applyChoices,
      ),
    );
  }

  Widget _cardTile(
    BuildContext context,
    BaseStore store,
    CreditCard card,
    List<MonthKey> applyChoices,
  ) {
    final shown = card.currentOrNext(store.today);
    final activeNow = card.at(store.today) != null;
    final nextChange = activeNow ? card.nextChangeAfter(store.today) : null;
    final parts = [
      'meta ${formatCents(shown.goalCents)}',
      'paga dia ${shown.paymentDay}',
      if (!activeNow && shown.validFrom != null)
        'a partir de ${shown.validFrom!.label}',
      if (nextChange != null)
        'muda em ${nextChange.validFrom!.label} (meta ${formatCents(nextChange.goalCents)})',
    ];
    return ListTile(
      leading: const Icon(Icons.credit_card),
      title: Text(shown.label),
      subtitle: Text(parts.join(' · ')),
      onTap: () => showCardEditSheet(
        context,
        store,
        card: card,
        applyFromChoices: applyChoices,
      ),
    );
  }

  Widget _annualTile(
    BuildContext context,
    BaseStore store,
    AnnualItem item,
    List<MonthKey> applyChoices,
  ) {
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final parts = [
      MonthKey.monthNames[shown.monthOfYear - 1],
      shown.kind == FlowKind.income ? 'receita' : 'despesa',
      if (!activeNow && shown.validFrom != null)
        'a partir de ${shown.validFrom!.label}',
    ];
    return ListTile(
      title: Text(shown.name),
      subtitle: Text(parts.join(' · ')),
      trailing: Text(formatCents(shown.amountCents)),
      onTap: () => showAnnualSheet(
        context,
        store,
        item: item,
        applyFromChoices: applyChoices,
      ),
    );
  }

  Future<void> _exportBackup(
    BuildContext context,
    BaseStore store,
    BackupService backup,
  ) async {
    try {
      final shared = await backup.exportAndShare();
      if (shared) {
        store.notice.value = 'Backup exportado com sucesso.';
      }
    } catch (e) {
      if (!context.mounted) return;
      await _showError(context, 'Não foi possível exportar', '$e');
    }
  }

  Future<void> _importBackup(
    BuildContext context,
    BaseStore store,
    BackupService backup,
  ) async {
    try {
      final plan = await backup.pickAndPreview();
      if (plan == null || !context.mounted) return;
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ImportPreviewScreen(plan: plan),
        ),
      );
      if (confirmed != true) return;
      final id = await backup.createReport(plan);
      if (!context.mounted) return;
      if (await _askToActivate(context, plan.name)) {
        await store.selectReport(id);
      }
    } on InvalidBackupException catch (e) {
      if (!context.mounted) return;
      await _showError(context, 'Arquivo inválido', e.message, canCopy: true);
    } catch (e) {
      if (!context.mounted) return;
      await _showError(context, 'Não foi possível importar', '$e');
    }
  }

  Future<bool> _askToActivate(BuildContext context, String name) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Relatório criado'),
          content: Text('Quer usar "$name" agora como relatório ativo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Agora não'),
            ),
            FilledButton(
              key: const Key('activate-report'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Usar agora'),
            ),
          ],
        ),
      ) ??
      false;

  /// `canCopy`: o texto pode ser colado na IA para ela corrigir o arquivo.
  Future<void> _showError(
    BuildContext context,
    String title,
    String message, {
    bool canCopy = false,
  }) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text('$message\n\nNada foi alterado no app.'),
      actions: [
        if (canCopy)
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: message)),
            child: const Text('Copiar para a IA'),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  Future<void> _editInitial(
    BuildContext context,
    BaseStore store,
    AppSettings settings,
  ) {
    final value = TextEditingController(
      text: formatCents(settings.initialInvestmentCents),
    );
    final formKey = GlobalKey<FormState>();
    return showFormSheet<void>(
      context,
      title: 'Valor investido inicial',
      builder: (context) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mudar este valor reabre os meses fechados para conferir de novo.',
            ),
            MoneyField(
              key: const Key('initial-field'),
              controller: value,
              autofocus: true,
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('initial-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.setInitialInvestment(parseCents(value.text)!);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editFirstMonth(
    BuildContext context,
    BaseStore store,
    AppSettings settings,
  ) async {
    final options = MonthKey(
      store.today.year - 2,
      store.today.month,
    ).rangeTo(store.today).reversed.toList();
    final chosen = await showDialog<MonthKey>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Primeiro mês do app'),
        children: [
          for (final m in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, m),
              child: Text(
                m.label,
                style: m == settings.firstMonth
                    ? const TextStyle(fontWeight: FontWeight.bold)
                    : null,
              ),
            ),
        ],
      ),
    );
    if (chosen != null && chosen != settings.firstMonth) {
      await store.setFirstMonth(chosen);
    }
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.add),
    title: Text(label),
    onTap: onTap,
  );
}
