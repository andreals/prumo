import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Subscribes directly to [AppColors.darkModeNotifier] so this subtree
/// repaints on theme toggle even though it sits inside a go_router
/// StatefulShellRoute page — those pages are cached by the router's own
/// delegate and don't rebuild just because some ancestor outside the router
/// (e.g. the ValueListenableBuilder around MaterialApp.router in main.dart)
/// rebuilt. Each screen wraps its top-level Scaffold in this instead.
class ThemeAware extends StatelessWidget {
  const ThemeAware({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppColors.darkModeNotifier,
      builder: (context, _, __) => builder(context),
    );
  }
}
