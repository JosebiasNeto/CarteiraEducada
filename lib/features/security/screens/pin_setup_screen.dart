import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/app_lock_rules.dart';
import '../store/app_lock_store.dart';
import '../widgets/pin_pad.dart';

/// Modos disponíveis para o fluxo guiado de PIN.
enum PinSetupMode {
  /// Cria um novo PIN de 6 dígitos com confirmação.
  create,

  /// Verifica o PIN atual antes de desativar o bloqueio.
  verify,

  /// Valida o PIN atual e grava um novo PIN com confirmação.
  change,
}

enum _PinStep { current, enterNew, confirmNew }

/// Tela de criação, confirmação ou troca do PIN de 6 dígitos.
class PinSetupScreen extends StatefulWidget {
  /// Cria a tela no modo informado.
  const PinSetupScreen({required this.mode, super.key});

  /// Fluxo desejado para a operação.
  final PinSetupMode mode;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final AppLockStore _store = getIt<AppLockStore>();

  late _PinStep _step;
  String _pin = '';
  String? _draftNewPin;
  String? _errorMessage;
  bool _saving = false;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _step = switch (widget.mode) {
      PinSetupMode.create => _PinStep.enterNew,
      PinSetupMode.verify || PinSetupMode.change => _PinStep.current,
    };
    _syncCooldownTimer();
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

  void _onDigit(String digit) {
    if (_saving || _pin.length >= pinLength) return;
    if (_step == _PinStep.current && _store.isInCooldown()) return;

    final next = '$_pin$digit';
    setState(() {
      _pin = next;
      _errorMessage = null;
    });
    if (next.length == pinLength) {
      unawaited(_handleCompletedPin(next));
    }
  }

  void _onBackspace() {
    if (_saving || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  Future<void> _handleCompletedPin(String completed) async {
    switch (_step) {
      case _PinStep.current:
        if (widget.mode == PinSetupMode.verify) {
          setState(() => _saving = true);
          final disabled = await _store.disableWithPin(completed);
          if (!mounted) return;
          if (disabled) {
            Navigator.of(context).pop(true);
            return;
          }
          _syncCooldownTimer();
          setState(() {
            _saving = false;
            _pin = '';
            _errorMessage = _store.isInCooldown()
                ? 'Muitas tentativas. Aguarde ${_store.remainingCooldownSeconds()}s.'
                : 'PIN atual incorreto. Tente novamente.';
          });
          return;
        }
        if (!_store.checkPin(completed)) {
          _syncCooldownTimer();
          setState(() {
            _pin = '';
            _errorMessage = _store.isInCooldown()
                ? 'Muitas tentativas. Aguarde ${_store.remainingCooldownSeconds()}s.'
                : 'PIN atual incorreto. Tente novamente.';
          });
          return;
        }
        setState(() {
          _pin = '';
          _errorMessage = null;
          _step = _PinStep.enterNew;
        });

      case _PinStep.enterNew:
        setState(() {
          _draftNewPin = completed;
          _pin = '';
          _errorMessage = null;
          _step = _PinStep.confirmNew;
        });

      case _PinStep.confirmNew:
        if (completed != _draftNewPin) {
          setState(() {
            _pin = '';
            _errorMessage = 'Os PINs não conferem. Digite de novo.';
          });
          return;
        }
        setState(() => _saving = true);
        if (widget.mode == PinSetupMode.create) {
          var enableBio = false;
          if (_store.biometricAvailable.value && mounted) {
            enableBio = await _askEnableBiometrics();
          }
          await _store.enablePin(completed, enableBiometric: enableBio);
        } else {
          await _store.changePin(completed);
        }
        if (!mounted) return;
        Navigator.of(context).pop(true);
    }
  }

  Future<bool> _askEnableBiometrics() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Usar digital ou Face ID?'),
        content: const Text(
          'Além do PIN de 6 dígitos, você pode desbloquear o app usando a biometria cadastrada neste aparelho.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Só o PIN'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ativar biometria'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final appBarTitle = switch (widget.mode) {
      PinSetupMode.create => 'Ativar PIN do app',
      PinSetupMode.verify => 'Confirmar PIN',
      PinSetupMode.change => 'Alterar PIN',
    };

    return Scaffold(
      appBar: AppBar(title: Text(appBarTitle)),
      body: SafeArea(
        child: SignalBuilder(
          builder: (context) {
            final inCooldown =
                _step == _PinStep.current && _store.isInCooldown();
            final cooldownSeconds = _store.remainingCooldownSeconds();

            final String heading = switch (_step) {
              _PinStep.current => 'Digite seu PIN atual',
              _PinStep.enterNew =>
                widget.mode == PinSetupMode.change
                    ? 'Escolha o novo PIN de 6 dígitos'
                    : 'Crie um PIN de 6 dígitos',
              _PinStep.confirmNew => 'Confirme o PIN de 6 dígitos',
            };

            final String? subtitle = inCooldown
                ? 'Aguarde ${cooldownSeconds}s antes de tentar novamente.'
                : _errorMessage;

            final textTheme = Theme.of(context).textTheme;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: <Widget>[
                  if (widget.mode == PinSetupMode.create &&
                      _step == _PinStep.enterNew)
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.lg),
                      child: AppSheetNotice(
                        'O PIN fica salvo apenas neste aparelho. Como o app é 100% offline, não existe recuperação por e-mail.',
                      ),
                    ),
                  Text(
                    heading,
                    textAlign: TextAlign.center,
                    style: textTheme.titleLarge?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle ??
                        'Use 6 números fáceis de lembrar e difíceis de adivinhar.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: subtitle != null
                          ? colors.negative
                          : colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PinDots(
                    length: _pin.length,
                    hasError: _errorMessage != null || inCooldown,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PinKeypad(
                    enabled: !_saving && !inCooldown,
                    onDigit: _onDigit,
                    onBackspace: _onBackspace,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
