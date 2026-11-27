import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// The 96px progress ring on the Orçamento screen (SPEC.md "Resumo"):
/// an SVG circle in the design with stroke-dasharray on a r=15.9/viewBox=36
/// circle — ported here as a CustomPainter at the same proportions.
class BudgetRing extends StatelessWidget {
  const BudgetRing({super.key, required this.ratio, this.size = 96});

  final double ratio;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pct = (ratio.clamp(0.0, 1.0) * 100).round();
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(ratio: ratio.clamp(0.0, 1.0)),
        child: Center(
          child: Text('$pct%', style: AppTextStyles.bodyStrong()),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.ratio});
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    // Matches the design's viewBox="0 0 36 36" circle at r=15.9, stroke 3.4,
    // scaled up to this widget's actual size.
    const viewBox = 36.0;
    const r = 15.9;
    const strokeWidth = 3.4;
    final scale = size.width / viewBox;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = r * scale;
    final stroke = strokeWidth * scale;

    final track = Paint()
      ..color = AppColors.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, track);

    final fg = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const startAngle = -3.1415926535 / 2;
    final sweep = 2 * 3.1415926535 * ratio;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle,
        sweep, false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.ratio != ratio;
}
