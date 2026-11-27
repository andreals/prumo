import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';

/// "+ Nova categoria no orçamento" — the one dashed-border control in the
/// design (SPEC.md "Componentes" doesn't list it separately, but the
/// Orçamento screen's button is drawn with `border: 1px dashed`, which
/// Flutter has no built-in widget for).
class DashedBorderButton extends StatelessWidget {
  const DashedBorderButton(
      {super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPressed,
      child: CustomPaint(
        painter:
            _DashedRRectPainter(radius: 14, color: const Color(0xFF9AA19A)),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          child: Text(label,
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const dashWidth = 5.0;
    const gapWidth = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapWidth;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
