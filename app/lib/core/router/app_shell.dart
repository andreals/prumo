import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/theme_aware.dart';

/// Bottom-nav shell for the 4 tabs in SPEC.md's navigation ("Barra inferior
/// fixa com 4 abas"). Conexões is reachable from Início's sync badge but has
/// no tab of its own — it's a plain top-level route in app_router.dart.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _icons = [
    (Icons.home_outlined, Icons.home, 'Início'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Transações'),
    (Icons.credit_card_outlined, Icons.credit_card, 'Cartões'),
    (Icons.pie_chart_outline, Icons.pie_chart, 'Orçamento'),
  ];

  @override
  Widget build(BuildContext context) {
    return ThemeAware(
      builder: (context) => Scaffold(
        body: navigationShell,
        bottomNavigationBar: Container(
          height: 76,
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: List.generate(_icons.length, (index) {
              final active = index == navigationShell.currentIndex;
              final (outlined, filled, label) = _icons[index];
              return Expanded(
                child: InkWell(
                  onTap: () => navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(active ? filled : outlined,
                          size: 22,
                          color: active
                              ? AppColors.accent
                              : AppColors.textSecondary),
                      const SizedBox(height: 4),
                      Text(label, style: AppTextStyles.tab(active: active)),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
