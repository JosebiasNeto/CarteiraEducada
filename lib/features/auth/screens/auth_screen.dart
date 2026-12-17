import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../design_system/design_system.dart';
import '../store/auth_store.dart';

/// Tela inicial de entrada: conta Firebase (e-mail/senha) ou Modo Demonstração.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  var _isRegister = false;
  var _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = getIt<AuthStore>();
    final firebaseReady = getIt<bool>(instanceName: 'firebaseReady');
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SignalBuilder(
                builder: (context) {
                  final busy = auth.isBusy.value;
                  final error = auth.errorMessage.value;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppBrandMark(size: 56)),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Carteira Educada',
                        textAlign: TextAlign.center,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Painel financeiro 100% alimentado pela sua IA via MCP.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (!firebaseReady) ...[
                        AppCard(
                          tone: AppCardTone.warning,
                          padding: AppSpacing.cardPadding,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: colors.warning,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Firebase não configurado neste build. Entre no Modo Demonstração para explorar o app ou rode com Emulators.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      AppCard(
                        padding: AppSpacing.heroPadding,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _isRegister ? 'Criar conta' : 'Entrar na conta',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key('auth-email'),
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                  labelText: 'E-mail',
                                  prefixIcon: Icon(Icons.mail_outline_rounded),
                                ),
                                validator: (v) {
                                  final value = v?.trim() ?? '';
                                  if (value.isEmpty || !value.contains('@')) {
                                    return 'Informe um e-mail válido.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key('auth-password'),
                                controller: _passCtrl,
                                obscureText: _obscure,
                                autofillHints: const [AutofillHints.password],
                                decoration: InputDecoration(
                                  labelText: 'Senha',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _obscure ? 'Mostrar' : 'Ocultar',
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                                validator: (v) {
                                  if ((v ?? '').length < 6) {
                                    return 'Mínimo de 6 caracteres.';
                                  }
                                  return null;
                                },
                              ),
                              if (error != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  error,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.negative,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton(
                                key: const Key('auth-submit'),
                                onPressed: busy
                                    ? null
                                    : () => unawaited(_submit(auth)),
                                child: busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        _isRegister
                                            ? 'Criar conta e continuar'
                                            : 'Entrar',
                                      ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              TextButton(
                                key: const Key('auth-toggle-mode'),
                                onPressed: busy
                                    ? null
                                    : () {
                                        auth.clearError();
                                        setState(
                                          () => _isRegister = !_isRegister,
                                        );
                                      },
                                child: Text(
                                  _isRegister
                                      ? 'Já tenho conta — Entrar'
                                      : 'Primeira vez? Criar conta',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      OutlinedButton.icon(
                        key: const Key('enter-demo-mode'),
                        onPressed: busy
                            ? null
                            : () => unawaited(auth.enterDemoMode()),
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: const Text('Entrar no Modo Demonstração'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(AuthStore auth) async {
    if (!_formKey.currentState!.validate()) return;
    if (_isRegister) {
      await auth.registerWithEmail(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    } else {
      await auth.signInWithEmail(
        email: _emailCtrl.text,
        password: _passCtrl.text,
      );
    }
  }
}
