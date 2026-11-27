import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// White card with a 1px border — the base surface used across every
/// screen (SPEC.md "Componentes"). `prominent: true` is the 20px-radius
/// variant used for the balance/bill hero cards.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.prominent = false,
    this.color,
    this.borderColor,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final bool prominent;

  /// Defaults to AppColors.surface/.border — not a constructor default
  /// value because those are getters (they vary with AppColors.isDark), not
  /// compile-time constants.
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = prominent ? 20.0 : 16.0;
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
