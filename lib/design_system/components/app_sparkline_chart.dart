import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

/// Ponto discreto em uma curva de evolução patrimonial ou mensal.
@immutable
class AppSparklinePoint {
  const AppSparklinePoint({
    required this.label,
    required this.valueCents,
  });

  final String label;
  final double valueCents;
}

/// Gráfico leve de linha + área preenchida para projeções e evolução visual.
class AppSparklineChart extends StatelessWidget {
  const AppSparklineChart({
    super.key,
    required this.points,
    this.height = 120,
    this.lineColor,
  });

  final List<AppSparklinePoint> points;
  final double height;
  final Color? lineColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final accent = lineColor ?? colors.brandGold;

    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Sem série suficiente para gráfico',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: colors.textMuted),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _SparklinePainter(
              points: points,
              lineColor: accent,
              gridColor: colors.border,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              points.first.label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.textMuted),
            ),
            Text(
              points[points.length ~/ 2].label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.textMuted),
            ),
            Text(
              points.last.label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.points,
    required this.lineColor,
    required this.gridColor,
  });

  final List<AppSparklinePoint> points;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final values = points.map((p) => p.valueCents).toList();
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = math.max(1.0, maxVal - minVal);
    const padV = 8.0;
    final drawH = math.max(1.0, size.height - padV * 2);

    // Linhas de grade sutis (base e meio).
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - padV),
      Offset(size.width, size.height - padV),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      gridPaint,
    );

    final path = Path();
    final area = Path();
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm = (points[i].valueCents - minVal) / span;
      final y = (size.height - padV) - (norm * drawH);
      if (i == 0) {
        path.moveTo(x, y);
        area.moveTo(x, size.height - padV);
        area.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        area.lineTo(x, y);
      }
    }
    area.lineTo(size.width, size.height - padV);
    area.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(area, fillPaint);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Ponto final destacado.
    final lastNorm = (points.last.valueCents - minVal) / span;
    final lastY = (size.height - padV) - (lastNorm * drawH);
    canvas.drawCircle(
      Offset(size.width - 3, lastY),
      3.5,
      Paint()..color = lineColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}
