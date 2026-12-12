import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/app_lock_rules.dart';
import '../store/app_lock_store.dart';
import '../widgets/pin_pad.dart';

/// Tela de bloqueio estilo banco exigindo PIN de 6 dígitos ou biometria.
class LockScreen extends StatefulWidget {
  /// Cria a tela de bloqueio lendo o [AppLockStore] registrado no `GetIt`.
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final AppLockStore _store = getIt<AppLockStore>();

  String _pin = '';
  bool _hasError = false;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncCooldownTimer();
      if (_store.isBiometricEnabled && _store.biometricAvailable.value) {
        unawaited(_tryBiometrics());
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _syncCooldownTimer() {
    if (_store.isInCooldown()) {
      _cooldownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (!_store.isInCooldown()) {
          _cooldownTimer?.cancel();
          _cooldownTimer = null;
        }
        setState(() {});
      });
    } else {
      _cooldownTimer?.cancel();
      _cooldownTimer = null;
    }
  }

  Future<void> _tryBiometrics() async {
    await _store.unlockWithBiometrics();
    if (!mounted) return;
    _syncCooldownTimer();
  }

  void _onDigit(String digit) {
    if (_store.isInCooldown() || _pin.length >= pinLength) return;
    final next = '$_pin$digit';
    setState(() {
      _pin = next;
      _hasError = false;
    });
    if (next.length < pinLength) return;

    final unlocked = _store.unlockWithPin(next);
    if (unlocked) return;

    _syncCooldownTimer();
    setState(() {
      _pin = '';
      _hasError = true;
    });
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _hasError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('app-lock-screen'),
      backgroundColor: AppPalette.ink,
      body: SafeArea(
        child: SignalBuilder(
          builder: (context) {
            final inCooldown = _store.isInCooldown();
            final cooldownSeconds = _store.remainingCooldownSeconds();
            final failed = _store.failedAttempts.value;
            final showBio =
                _store.isBiometricEnabled && _store.biometricAvailable.value;
            final authenticating = _store.isAuthenticating.value;

            final String statusText;
            final Color statusColor;
            if (inCooldown) {
              statusText =
                  'Muitas tentativas erradas. Aguarde ${cooldownSeconds}s.';
              statusColor = AppPalette.negativeDark;
            } else if (_hasError) {
              final remaining = maxPinAttempts - failed;
              statusText = remaining > 0
                  ? 'PIN incorreto. Restam $remaining tentativas.'
                  : 'PIN incorreto. Tente novamente.';
              statusColor = AppPalette.negativeDark;
            } else {
              statusText = 'Digite seu PIN de 6 dígitos para entrar';
              statusColor = AppPalette.textSecondaryDark;
            }
            final bodyStyle = Theme.of(context).textTheme.bodyMedium!;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const AppBrandMark(size: 72, onDark: true),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Carteira Educada',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.textPrimaryDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      statusText,
                      key: const Key('lock-status-text'),
                      textAlign: TextAlign.center,
                      style: bodyStyle.copyWith(color: statusColor),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PinDots(
                      length: _pin.length,
                      hasError: _hasError || inCooldown,
                      onDark: true,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PinKeypad(
                      enabled: !inCooldown && !authenticating,
                      showBiometric: showBio,
                      onDark: true,
                      onDigit: _onDigit,
                      onBackspace: _onBackspace,
                      onBiometric: () => unawaited(_tryBiometrics()),
                    ),
                    if (showBio) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      TextButton.icon(
                        key: const Key('lock-biometric-button'),
                        onPressed: authenticating
                            ? null
                            : () => unawaited(_tryBiometrics()),
                        icon: const Icon(
                          Icons.fingerprint_rounded,
                          color: AppPalette.gold,
                        ),
                        label: Text(
                          authenticating
                              ? 'Aguardando biometria...'
                              : 'Usar digital ou Face ID',
                          style: bodyStyle.copyWith(
                            color: AppPalette.gold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
