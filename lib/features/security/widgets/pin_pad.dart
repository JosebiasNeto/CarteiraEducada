import 'package:material_ui/material_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/rules/app_lock_rules.dart';

/// Indicador visual de dígitos preenchidos para PIN de 6 posições.
class PinDots extends StatelessWidget {
  /// Cria o indicador de bolinhas do PIN.
  const PinDots({
    required this.length,
    super.key,
    this.total = pinLength,
    this.hasError = false,
    this.onDark = false,
  });

  /// Quantidade de dígitos já informados.
  final int length;

  /// Quantidade total de dígitos esperados.
  final int total;

  /// Se deve destacar estado de erro.
  final bool hasError;

  /// Se o fundo da tela é escuro (modo banco / bloqueio).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final emptyFill = onDark
        ? AppPalette.textSecondaryDark.withValues(alpha: 0.14)
        : colors.subtle;
    final emptyBorder = onDark
        ? AppPalette.textSecondaryDark.withValues(alpha: 0.45)
        : colors.border;
    final activeFill = hasError ? colors.negative : AppPalette.gold;

    return Semantics(
      label: '$length de $total dígitos preenchidos',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(total, (index) {
          final filled = index < length;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? activeFill : emptyFill,
              border: Border.all(
                color: filled ? activeFill : emptyBorder,
                width: 1.5,
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Teclado numérico estilo banco para entrada e confirmação de PIN.
class PinKeypad extends StatelessWidget {
  /// Cria o teclado numérico com botões opcionais de biometria e apagar.
  const PinKeypad({
    required this.onDigit,
    required this.onBackspace,
    super.key,
    this.onBiometric,
    this.enabled = true,
    this.showBiometric = false,
    this.onDark = false,
  });

  /// Chamado quando um dígito de `0` a `9` é tocado.
  final ValueChanged<String> onDigit;

  /// Chamado ao tocar em apagar o último dígito.
  final VoidCallback onBackspace;

  /// Chamado ao tocar no atalho de biometria.
  final VoidCallback? onBiometric;

  /// Se os botões aceitam toque no momento.
  final bool enabled;

  /// Se exibe o atalho de biometria no canto inferior esquerdo.
  final bool showBiometric;

  /// Se deve usar paleta escura de alto contraste (tela de bloqueio).
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildRow(<String>['1', '2', '3']),
          const SizedBox(height: AppSpacing.md),
          _buildRow(<String>['4', '5', '6']),
          const SizedBox(height: AppSpacing.md),
          _buildRow(<String>['7', '8', '9']),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              if (showBiometric && onBiometric != null)
                _ActionKey(
                  key: const Key('pin-keypad-biometric'),
                  icon: Icons.fingerprint_rounded,
                  tooltip: 'Usar biometria',
                  onTap: enabled ? onBiometric : null,
                  onDark: onDark,
                )
              else
                const SizedBox(width: 72, height: 72),
              _DigitKey(
                key: const Key('pin-key-0'),
                digit: '0',
                enabled: enabled,
                onDark: onDark,
                onTap: () => onDigit('0'),
              ),
              _ActionKey(
                key: const Key('pin-keypad-backspace'),
                icon: Icons.backspace_outlined,
                tooltip: 'Apagar dígito',
                onTap: enabled ? onBackspace : null,
                onDark: onDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: digits
          .map(
            (digit) => _DigitKey(
              key: Key('pin-key-$digit'),
              digit: digit,
              enabled: enabled,
              onDark: onDark,
              onTap: () => onDigit(digit),
            ),
          )
          .toList(growable: false),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.enabled,
    required this.onDark,
    required this.onTap,
    super.key,
  });

  final String digit;
  final bool enabled;
  final bool onDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fill = onDark ? AppPalette.inkSubtle : colors.card;
    final border = onDark
        ? AppPalette.gold.withValues(alpha: 0.22)
        : colors.border;
    final textColor = onDark ? AppPalette.textPrimaryDark : colors.textPrimary;

    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: fill,
        shape: CircleBorder(side: BorderSide(color: border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Center(
            child: Text(
              digit,
              style: AppTypography.moneyLarge(
                enabled ? textColor : textColor.withValues(alpha: 0.4),
              ).copyWith(fontSize: 26, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.onDark,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final color = onDark ? AppPalette.gold : colors.textSecondary;

    return SizedBox(
      width: 72,
      height: 72,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(
          icon,
          size: 28,
          color: onTap != null ? color : color.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
