import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Barra de progresso: altura 8, raio 4 — SPEC.md "Componentes". [ratio] is
/// clamped to [0, 1]; callers compute the 80%/100% color themselves via
/// [AppColors.budgetColor] since the same bar is reused with different
/// height/track colors (e.g. the dark 6px bar in the bill card).
class LinearProgressBarToken extends StatelessWidget {
  const LinearProgressBarToken({
    super.key,
    required this.ratio,
    this.color,
    this.trackColor,
    this.height = 8,
  });

  final double ratio;

  /// Defaults to AppColors.accent/.track — see the note in app_card.dart on
  /// why these aren't constructor default values.
  final Color? color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = ratio.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: trackColor ?? AppColors.track,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(height: height, color: color ?? AppColors.accent),
        ),
      ),
    );
  }
}
