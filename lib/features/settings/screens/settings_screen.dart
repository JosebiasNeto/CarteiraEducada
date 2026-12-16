import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../core/month/month_key.dart';
import '../../../data/backup/backup_service.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/backup_import.dart';
import '../../about/screens/about_screen.dart';
import '../../security/screens/pin_setup_screen.dart';
import '../../security/store/app_lock_store.dart';
import '../../shared/widgets/form_fields.dart';
import '../store/base_store.dart';
import '../widgets/ai_share_sheet.dart';
import '../widgets/base_item_sheets.dart';
import '../widgets/import_flow.dart';
import '../widgets/reports_section.dart';

/// Configurações: valor investido inicial, despesas e receitas anuais,
/// relatórios e o arquivo único de backup e conversa com IA.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<BaseStore>();
    final backup = getIt<BackupService>();
    final lock = getIt<AppLockStore>();
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: SignalBuilder(
        builder: (context) {
        final annual = store.activeAnnual.value;
        final settings = store.settings.value;
        final lockConfig = lock.config.value;
        final lockEnabled = lockConfig.hasPin;
        final bioAvailable = lock.biometricAvailable.value;

        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          children: [
            const SectionHeader('Investimento'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppCard(
                child: ListTile(
                  key: const Key('initial-investment'),
                  leading: const AppIconBadge(
                    Icons.savings_outlined,
                    tone: AppBadgeTone.gold,
                  ),
                  title: const Text('Valor investido inicial'),
                  subtitle: Text('No começo de ${settings.firstMonth.label}'),
                  trailing: Text(
                    formatCents(settings.initialInvestmentCents),
                    style: AppTypography.moneyMedium(colors.textPrimary),
                  ),
                  onTap: () => _editInitial(context, store, settings),
                ),
              ),
            ),
            for (final (kind, title, label) in const [
              (FlowKind.expense, 'Despesas anuais', 'Adicionar despesa anual'),
              (FlowKind.income, 'Receitas anuais', 'Adicionar receita anual'),
            ]) ...[
              SectionHeader(title),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Builder(
                  builder: (context) {
                    final items = annual
                        .where((a) => a.currentOrNext(store.today).kind == kind)
                        .toList();
                    return AppCard(
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                color: colors.border,
                              ),
                            _annualTile(context, store, items[i]),
                          ],
                          if (items.isNotEmpty)
                            Divider(height: 1, color: colors.border),
                          AddTile(
                            key: Key('add-annual-${kind.name}'),
                            label: label,
                            onTap: () =>
                                showAnnualSheet(context, store, newKind: kind),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            const SectionHeader('Relatórios'),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Text(
                'Cada relatório tem os próprios dados. Toque em um para usá-lo '
                'em todo o app.',
                style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppCard(child: ReportsSection(store: store)),
            ),
            const SectionHeader('Conversa com IA e backup'),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Text(
                'Converse com sua IA (ChatGPT, Gemini, Claude) enviando seu '
                'relatório em JSON — inclusive junto com faturas de cartão ou '
                'extratos — e cole ou importe o JSON devolvido para conferir '
                'as alterações antes de criar um relatório novo.',
                style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppCard(
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('ai-chat-open'),
                      leading: const AppIconBadge(
                        Icons.auto_awesome_rounded,
                        tone: AppBadgeTone.gold,
                      ),
                      title: const Text('Conversar com minha IA'),
                      subtitle: const Text(
                        'Prepara o prompt e envia o JSON para sua IA',
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                      onTap: () => unawaited(
                        showAiShareSheet(context, store, backup),
                      ),
                    ),
                    Divider(height: 1, indent: 68, color: colors.border),
                    ListTile(
                      key: const Key('backup-paste'),
                      leading: const AppIconBadge(
                        Icons.content_paste_go_rounded,
                        tone: AppBadgeTone.neutral,
                      ),
                      title: const Text('Colar JSON da IA'),
                      subtitle: const Text(
                        'Importa direto da área de transferência com conferência',
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                      onTap: () => unawaited(
                        openPasteJsonFlow(context, store, backup),
                      ),
                    ),
                    Divider(height: 1, indent: 68, color: colors.border),
                    ListTile(
                      key: const Key('backup-export'),
                      leading: const AppIconBadge(
                        Icons.ios_share_rounded,
                        tone: AppBadgeTone.neutral,
                      ),
                      title: const Text('Exportar relatório ativo'),
                      subtitle: Text(
                        settings.lastBackupAt == null
                            ? 'Nenhum backup feito ainda'
                            : 'Último backup: '
                                  '${formatBackupDate(settings.lastBackupAt!)}',
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                      onTap: () => _exportBackup(context, store, backup),
                    ),
                    Divider(height: 1, indent: 68, color: colors.border),
                    ListTile(
                      key: const Key('backup-restore'),
                      leading: const AppIconBadge(
                        Icons.file_open_outlined,
                        tone: AppBadgeTone.neutral,
                      ),
                      title: const Text('Importar arquivo'),
                      subtitle: const Text(
                        'Backup ou arquivo .json da IA. Cria um relatório novo',
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: colors.textMuted,
                      ),
                      onTap: () => _importBackup(context, store, backup),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeader('Segurança'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppCard(
                child: Column(
                  children: <Widget>[
                    SwitchListTile.adaptive(
                      key: const Key('security-lock-toggle'),
                      secondary: AppIconBadge(
                        lockEnabled
                            ? Icons.lock_rounded
                            : Icons.lock_open_rounded,
                        tone: lockEnabled
                            ? AppBadgeTone.gold
                            : AppBadgeTone.neutral,
                      ),
                      title: const Text('Bloqueio com PIN'),
                      subtitle: Text(
                        lockEnabled
                            ? 'Exige PIN de 6 dígitos ao abrir o app'
                            : 'Proteja seus dados com PIN de 6 dígitos e biometria',
                      ),
                      value: lockEnabled,
                      onChanged: (value) =>
                          unawaited(_togglePinLock(context, lock, value)),
                    ),
                    if (lockEnabled) ...<Widget>[
                      Divider(height: 1, indent: 68, color: colors.border),
                      ListTile(
                        key: const Key('security-change-pin'),
                        leading: const AppIconBadge(
                          Icons.password_rounded,
                          tone: AppBadgeTone.neutral,
                        ),
                        title: const Text('Alterar PIN'),
                        subtitle: const Text(
                          'Trocar os 6 dígitos usados no bloqueio',
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push<bool>(
                            MaterialPageRoute<bool>(
                              fullscreenDialog: true,
                              builder: (_) => const PinSetupScreen(
                                mode: PinSetupMode.change,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (bioAvailable) ...<Widget>[
                        Divider(height: 1, indent: 68, color: colors.border),
                        SwitchListTile.adaptive(
                          key: const Key('security-biometric-toggle'),
                          secondary: const AppIconBadge(
                            Icons.fingerprint_rounded,
                            tone: AppBadgeTone.gold,
                          ),
                          title: const Text('Digital ou Face ID'),
                          subtitle: const Text(
                            'Usar biometria além do PIN de 6 dígitos',
                          ),
                          value: lockConfig.biometricEnabled,
                          onChanged: (value) =>
                              unawaited(lock.setBiometricEnabled(value)),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            const SectionHeader('Sobre'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppCard(
                child: ListTile(
                  key: const Key('settings-about'),
                  leading: const AppIconBadge(
                    Icons.info_outline_rounded,
                    tone: AppBadgeTone.neutral,
                  ),
                  title: const Text('Sobre e privacidade'),
                  subtitle: const Text('Versão, ajuda rápida e política de privacidade'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textMuted,
                  ),
                  onTap: () => unawaited(
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => const AboutScreen(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _togglePinLock(
    BuildContext context,
    AppLockStore lock,
    bool enable,
  ) async {
    if (enable) {
      await lock.refreshBiometricAvailability();
      if (!context.mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (_) => const PinSetupScreen(mode: PinSetupMode.create),
        ),
      );
      return;
    }

    if (lock.isBiometricEnabled && lock.biometricAvailable.value) {
      final ok = await lock.disableWithBiometrics();
      if (ok || !context.mounted) return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => const PinSetupScreen(mode: PinSetupMode.verify),
      ),
    );
  }

  Widget _annualTile(
    BuildContext context,
    BaseStore store,
    AnnualItem item,
  ) {
    final colors = context.appColors;
    final shown = item.currentOrNext(store.today);
    final activeNow = item.at(store.today) != null;
    final parts = [
      MonthKey.monthNames[shown.monthOfYear - 1],
      if (!activeNow && shown.validFrom != null)
        'a partir de ${shown.validFrom!.label}',
    ];
    return ListTile(
      title: Text(shown.name),
      subtitle: Text(parts.join(' · ')),
      trailing: Text(
        formatCents(shown.amountCents),
        style: AppTypography.moneyMedium(colors.textPrimary),
      ),
      onTap: () => showAnnualSheet(context, store, item: item),
    );
  }

  Future<void> _exportBackup(
    BuildContext context,
    BaseStore store,
    BackupService backup,
  ) async {
    try {
      final shared = await getIt<AppLockStore>().runWithoutRelock(
        backup.exportAndShare,
      );
      if (shared) {
        store.showNotice('Backup exportado com sucesso.');
      }
    } catch (e) {
      if (!context.mounted) return;
      await showImportErrorDialog(context, 'Não foi possível exportar', '$e');
    }
  }

  Future<void> _importBackup(
    BuildContext context,
    BaseStore store,
    BackupService backup,
  ) async {
    try {
      final plan = await getIt<AppLockStore>().runWithoutRelock(
        backup.pickAndPreview,
      );
      if (plan == null || !context.mounted) return;
      await runImportPlan(context, store, backup, plan);
    } on InvalidBackupException catch (e) {
      if (!context.mounted) return;
      await showImportErrorDialog(
        context,
        'Arquivo inválido',
        e.message,
        canCopy: true,
      );
    } catch (e) {
      if (!context.mounted) return;
      await showImportErrorDialog(context, 'Não foi possível importar', '$e');
    }
  }

  Future<void> _editInitial(
    BuildContext context,
    BaseStore store,
    AppSettings settings,
  ) {
    final value = TextEditingController(
      text: formatCents(settings.initialInvestmentCents),
    );
    final formKey = GlobalKey<FormState>();
    final today = store.today;
    final newest = math.max(settings.firstMonth.year, today.year);
    final oldest = math.min(settings.firstMonth.year, today.year - 10);
    var month = settings.firstMonth.month;
    var year = settings.firstMonth.year;
    return showFormSheet<void>(
      context,
      title: 'Valor investido inicial',
      builder: (context) => Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppSheetNotice(
              'Quanto você tinha no começo do mês. A partir dele, o app calcula '
              'o valor investido.',
            ),
            const SizedBox(height: AppSpacing.md),
            MoneyField(
              key: const Key('initial-field'),
              controller: value,
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int>(
                    key: const Key('initial-month'),
                    initialValue: month,
                    decoration: const InputDecoration(labelText: 'Mês'),
                    items: [
                      for (final (i, name) in MonthKey.monthNames.indexed)
                        DropdownMenuItem(value: i + 1, child: Text(name)),
                    ],
                    onChanged: (v) => month = v!,
                    validator: (_) => MonthKey(year, month).isAfter(today)
                        ? 'Não pode ser futuro'
                        : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<int>(
                    key: const Key('initial-year'),
                    initialValue: year,
                    decoration: const InputDecoration(labelText: 'Ano'),
                    items: [
                      for (var y = newest; y >= oldest; y--)
                        DropdownMenuItem(value: y, child: Text('$y')),
                    ],
                    onChanged: (v) => year = v!,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('initial-save'),
              child: const Text('Salvar'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await store.setInitialInvestment(
                  parseCents(value.text)!,
                  MonthKey(year, month),
                );
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
