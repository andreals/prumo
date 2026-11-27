import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Icon tint for a transaction's category avatar. "Cores de alerta são
/// calculadas no app a partir desses campos" (SPEC.md) — the API only sends
/// a category name, so the bg/fg pair is derived here instead of stored on
/// the model. Known categories match the design's exact example colors;
/// anything else gets a deterministic fallback from a small neutral palette
/// so new categories never crash or look identical to a known one.
class CategoryVisual {
  const CategoryVisual(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

// Not `const` — AppColors.accentSoft/accent vary with AppColors.isDark.
CategoryVisual get _income =>
    CategoryVisual(AppColors.accentSoft, AppColors.accent);

const _known = <String, CategoryVisual>{
  'Mercado': CategoryVisual(Color(0xFFE3F1EC), Color(0xFF0B6E55)),
  'Transporte': CategoryVisual(Color(0xFFE8ECF3), Color(0xFF2F4A7A)),
  'Restaurantes': CategoryVisual(Color(0xFFFBEBDD), Color(0xFF8F4A10)),
};

const _fallbackPalette = <CategoryVisual>[
  CategoryVisual(Color(0xFFECEEEA), Color(0xFF3A3F45)),
  CategoryVisual(Color(0xFFEFE6F6), Color(0xFF6B3FA0)),
  CategoryVisual(Color(0xFFFCE8EF), Color(0xFF9C3A62)),
  CategoryVisual(Color(0xFFE8F0FC), Color(0xFF2F5DA7)),
];

CategoryVisual categoryVisual(String category, {bool isIncome = false}) {
  if (isIncome) return _income;
  final known = _known[category];
  if (known != null) return known;
  return _fallbackPalette[category.hashCode.abs() % _fallbackPalette.length];
}
