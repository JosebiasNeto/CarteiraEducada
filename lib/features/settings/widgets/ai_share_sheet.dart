import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../data/backup/backup_platform.dart';
import '../../../data/backup/backup_service.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/ai_prompt.dart';
import '../../security/store/app_lock_store.dart';
import '../store/base_store.dart';
import 'import_flow.dart';

/// Abre o painel "Conversar com minha IA" com modo de prompt, apps instalados
/// (Android), compartilhamento de `.json` e cópia rápida de Prompt + JSON.
Future<void> showAiShareSheet(
  BuildContext context,
  BaseStore store,
  BackupService backup,
) async {
  await showFormSheet<void>(
    context,
    title: 'Conversar com minha IA',
    subtitle:
        'Escolha o objetivo da conversa e envie seu relatório para a IA que '
        'você já usa.',
    builder: (_) => _AiShareSheetBody(store: store, backup: backup),
  );
}

class _AiShareSheetBody extends StatefulWidget {
  const _AiShareSheetBody({required this.store, required this.backup});

  final BaseStore store;
  final BackupService backup;

  @override
  State<_AiShareSheetBody> createState() => _AiShareSheetBodyState();
}

class _AiShareSheetBodyState extends State<_AiShareSheetBody> {
  AiExportPayload? _payload;
  List<InstalledAiApp> _aiApps = const [];
  String? _loadError;
  var _loading = true;
  var _sharing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        widget.backup.prepareAiExport(),
        widget.backup.getInstalledAiApps(),
      ]);
      if (!mounted) return;
      setState(() {
        _payload = results[0] as AiExportPayload;
        _aiApps = results[1] as List<InstalledAiApp>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = '$e';
        _loading = false;
      });
    }
  }

  void _selectMode(AiPromptMode mode) {
    final current = _payload;
    if (current == null || current.mode == mode) return;
    setState(() {
      _payload = widget.backup.withPromptMode(current, mode);
    });
  }

  Future<void> _copyAll() async {
    final payload = _payload;
    if (payload == null) return;
    await Clipboard.setData(ClipboardData(text: payload.promptWithJson));
    if (!mounted) return;
    Navigator.pop(context);
    widget.store.showNotice(
      'Prompt e JSON copiados! Abra sua IA e cole no chat.',
    );
  }

  Future<void> _copyPromptOnly() async {
    final payload = _payload;
    if (payload == null) return;
    await Clipboard.setData(ClipboardData(text: payload.prompt));
    if (!mounted) return;
    widget.store.showNotice('Prompt copiado para a área de transferência.');
  }

  Future<void> _shareToApp(InstalledAiApp app) async {
    final payload = _payload;
    if (payload == null || _sharing) return;
    setState(() => _sharing = true);
    await Clipboard.setData(ClipboardData(text: payload.prompt));
    try {
      final ok = await getIt<AppLockStore>().runWithoutRelock(
        () => widget.backup.shareToAiApp(payload: payload, app: app),
      );
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context);
        widget.store.showNotice(
          'Prompt copiado! Cole no chat do ${app.name} junto com o arquivo.',
        );
      } else {
        setState(() => _sharing = false);
        await _shareGeneric();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sharing = false);
      await showImportErrorDialog(context, 'Não foi possível enviar', '$e');
    }
  }

  Future<void> _shareGeneric() async {
    final payload = _payload;
    if (payload == null || _sharing) return;
    setState(() => _sharing = true);
    await Clipboard.setData(ClipboardData(text: payload.prompt));
    try {
      final ok = await getIt<AppLockStore>().runWithoutRelock(
        () => widget.backup.shareExportPayload(payload),
      );
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context);
        widget.store.showNotice(
          'Prompt copiado! Selecione sua IA e cole no chat junto com o arquivo.',
        );
      } else {
        setState(() => _sharing = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sharing = false);
      await showImportErrorDialog(context, 'Não foi possível compartilhar', '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null || _payload == null) {
      return AppSheetNotice(
        _loadError ?? 'Erro ao preparar o relatório.',
        icon: Icons.error_outline_rounded,
        tone: AppBadgeTone.negative,
      );
    }

    final payload = _payload!;
    final hasAndroidApps = _aiApps.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Objetivo da conversa',
          style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          tone: AppCardTone.subtle,
          child: Column(
            children: [
              for (var i = 0; i < AiPromptMode.values.length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 48, color: colors.border),
                _ModeOptionTile(
                  mode: AiPromptMode.values[i],
                  selected: payload.mode == AiPromptMode.values[i],
                  onTap: () => _selectMode(AiPromptMode.values[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            childrenPadding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            title: Text(
              'Ver prompt pronto',
              style: textTheme.titleSmall,
            ),
            subtitle: Text(
              payload.mode.title,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
            children: [
              Text(
                payload.prompt,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (hasAndroidApps) ...[
          Text(
            'Escolha sua IA',
            style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'O prompt é copiado automaticamente; cole no chat junto com o '
            'arquivo .json.',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < _aiApps.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, indent: 64, color: colors.border),
                  ListTile(
                    key: Key('ai-app-${_aiApps[i].id}'),
                    leading: const AppIconBadge(
                      Icons.auto_awesome_rounded,
                      tone: AppBadgeTone.gold,
                    ),
                    title: Text(_aiApps[i].name),
                    subtitle: const Text('Enviar arquivo .json + copiar prompt'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: colors.textMuted,
                    ),
                    onTap: _sharing ? null : () => _shareToApp(_aiApps[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('ai-share-file'),
            onPressed: _sharing ? null : _shareGeneric,
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Outros apps (.json)'),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.tonalIcon(
            key: const Key('ai-copy-all'),
            onPressed: _sharing ? null : _copyAll,
            icon: const Icon(Icons.copy_all_rounded, size: 18),
            label: const Text('Copiar tudo (Prompt + JSON)'),
          ),
        ] else ...[
          const AppSheetNotice(
            'No celular, você pode copiar tudo de uma vez e colar no chat da '
            'sua IA, ou compartilhar o arquivo .json (o prompt vai copiado).',
            tone: AppBadgeTone.gold,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const Key('ai-copy-all'),
            onPressed: _sharing ? null : _copyAll,
            icon: const Icon(Icons.copy_all_rounded, size: 18),
            label: const Text('Copiar tudo (Prompt + JSON)'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('ai-share-file'),
            onPressed: _sharing ? null : _shareGeneric,
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text('Compartilhar arquivo .json'),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          key: const Key('ai-copy-prompt'),
          onPressed: _sharing ? null : _copyPromptOnly,
          child: const Text('Copiar só o prompt'),
        ),
      ],
    );
  }
}

class _ModeOptionTile extends StatelessWidget {
  const _ModeOptionTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final AiPromptMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      key: Key('ai-mode-${mode.name}'),
      dense: true,
      leading: Icon(
        selected
            ? Icons.radio_button_checked_rounded
            : Icons.radio_button_off_rounded,
        color: selected ? colors.brandGoldText : colors.textMuted,
      ),
      title: Text(
        mode.title,
        style: textTheme.titleSmall?.copyWith(
          color: selected ? colors.textPrimary : colors.textSecondary,
        ),
      ),
      subtitle: Text(
        mode.subtitle,
        style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
      ),
      onTap: onTap,
    );
  }
}
