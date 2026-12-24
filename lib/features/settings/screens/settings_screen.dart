import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../about/screens/about_screen.dart';
import '../../ai/screens/ai_history_screen.dart';
import '../../ai/screens/connect_ai_screen.dart';
import '../../ai/store/ai_history_store.dart';
import '../../auth/store/auth_store.dart';
import '../../security/screens/pin_setup_screen.dart';
import '../../security/store/app_lock_store.dart';
import '../screens/analyzers_screen.dart';
import '../screens/appearance_screen.dart';
import '../store/ui_preferences_store.dart';

/// Configurações v2: conexão MCP, histórico da IA + Undo, aparência/cores,
/// segurança local, conta e sobre.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthStore>();
    final uiPrefs = getIt<UiPreferencesStore>();
    final aiHistory = getIt<AiHistoryStore>();
    final lock = getIt<AppLockStore>();
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: SignalBuilder(
        builder: (context) {
          final prefs = uiPrefs.preferences.value;
          final appliedCount = aiHistory.appliedMutations.value.length;
          final user = auth.user.value;
          final lockConfig = lock.config.value;
          final lockEnabled = lockConfig.hasPin;
          final bioAvailable = lock.biometricAvailable.value;

          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
            children: [
              const SectionHeader('Inteligência Artificial (MCP)'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: AppCard(
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('settings-connect-ai'),
                        leading: const AppIconBadge(
                          Icons.auto_awesome_rounded,
                          tone: AppBadgeTone.gold,
                        ),
                        title: const Text('Conectar IA (MCP)'),
                        subtitle: const Text(
                          'Abrir no Claude ou ChatGPT com guia automático',
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const ConnectAiScreen(),
                            ),
                          ),
                        ),
                      ),
                      Divider(height: 1, indent: 68, color: colors.border),
                      ListTile(
                        key: const Key('settings-ai-history'),
                        leading: const AppIconBadge(
                          Icons.history_rounded,
                          tone: AppBadgeTone.neutral,
                        ),
                        title: const Text('Histórico da IA e desfazer'),
                        subtitle: Text(
                          appliedCount == 0
                              ? 'Nenhuma ação ativa registrada'
                              : '$appliedCount alterações ativas auditáveis',
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const AiHistoryScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SectionHeader('Aparência e interface'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: AppCard(
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('settings-appearance'),
                        leading: const AppIconBadge(
                          Icons.palette_outlined,
                          tone: AppBadgeTone.gold,
                        ),
                        title: const Text('Cores, tema e interface'),
                        subtitle: Text(
                          '${prefs.colorPreset.label} · ${prefs.themeMode.label}',
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const AppearanceScreen(),
                            ),
                          ),
                        ),
                      ),
                      Divider(height: 1, indent: 68, color: colors.border),
                      ListTile(
                        key: const Key('settings-analyzers'),
                        leading: const AppIconBadge(
                          Icons.view_agenda_outlined,
                          tone: AppBadgeTone.neutral,
                        ),
                        title: const Text('Analisadores do Início'),
                        subtitle: const Text(
                          'Mostrar, esconder e mudar a ordem',
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
                        ),
                        onTap: () => unawaited(
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const AnalyzersScreen(),
                            ),
                          ),
                        ),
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
              const SectionHeader('Conta'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: AppCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: AppIconBadge(
                          user?.isDemo == true
                              ? Icons.visibility_outlined
                              : Icons.verified_user_outlined,
                          tone: AppBadgeTone.neutral,
                        ),
                        title: Text(
                          user?.isDemo == true
                              ? 'Modo Demonstração'
                              : (user?.email ?? 'Conta autenticada'),
                        ),
                        subtitle: Text(
                          user?.isDemo == true
                              ? 'Dados locais de exemplo · somente leitura'
                              : 'Sincronizado em tempo real com Cloud Firestore',
                        ),
                      ),
                      Divider(height: 1, indent: 68, color: colors.border),
                      ListTile(
                        key: const Key('settings-sign-out'),
                        leading: const AppIconBadge(
                          Icons.logout_rounded,
                          tone: AppBadgeTone.negative,
                        ),
                        title: Text(
                          user?.isDemo == true
                              ? 'Sair da demonstração'
                              : 'Sair da conta',
                        ),
                        onTap: () => unawaited(auth.signOut()),
                      ),
                      if (user != null && !user.isDemo) ...<Widget>[
                        Divider(height: 1, indent: 68, color: colors.border),
                        ListTile(
                          key: const Key('settings-delete-account'),
                          leading: const AppIconBadge(
                            Icons.delete_forever_rounded,
                            tone: AppBadgeTone.negative,
                          ),
                          title: Text(
                            'Excluir conta',
                            style: TextStyle(color: colors.negative),
                          ),
                          subtitle: const Text(
                            'Apaga permanentemente sua conta e todos os dados',
                          ),
                          onTap: () =>
                              unawaited(_confirmDeleteAccount(context, auth)),
                        ),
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
                    subtitle: const Text(
                      'Versão, ajuda rápida e política de privacidade',
                    ),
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
        },
      ),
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

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AuthStore auth,
  ) async {
    final colors = context.appColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir conta permanentemente?'),
        content: const Text(
          'Sua conta, todos os seus dados financeiros, o histórico da IA, '
          'preferências e conexões MCP serão removidos permanentemente sem '
          'possibilidade de recuperação.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            key: const Key('confirm-delete-account'),
            style: TextButton.styleFrom(foregroundColor: colors.negative),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir conta'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await auth.deleteAccount();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              auth.errorMessage.value ??
                  'Não foi possível excluir a conta. Tente novamente.',
            ),
          ),
        );
    }
  }
}
