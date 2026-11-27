import 'package:flutter/material.dart';

/// Design tokens straight out of docs/design-handoff/SPEC.md — do not rename
/// or recolor the *light* values without updating the spec, they're the
/// contract with the design file. The dark palette isn't in the design
/// (SPEC.md only specifies light) — it's a reasonable extension of the same
/// tokens, reusing #5FD3AE, the one dark-surface accent the design already
/// uses on the black bill card, as the dark theme's accent.
///
/// Every field below is a `static get`, not `static const`, so flipping
/// [isDark] and forcing a rebuild (see `main.dart`'s ValueListenableBuilder
/// on [darkModeNotifier]) is enough for the whole app to repaint in the new
/// palette — no BuildContext/Theme plumbing needed at any of the ~70 call
/// sites that just write `AppColors.text` etc.
class AppColors {
  AppColors._();

  static final ValueNotifier<bool> darkModeNotifier =
      ValueNotifier<bool>(false);

  static bool get isDark => darkModeNotifier.value;
  static void setDark(bool value) => darkModeNotifier.value = value;

  static Color get background =>
      isDark ? const Color(0xFF121412) : const Color(0xFFF5F6F3);
  static Color get surface =>
      isDark ? const Color(0xFF1B1E1A) : const Color(0xFFFFFFFF);
  static Color get border =>
      isDark ? const Color(0xFF2B2F29) : const Color(0xFFE4E6E1);
  static Color get borderControl =>
      isDark ? const Color(0xFF3A3F37) : const Color(0xFFDDE0DA);
  static Color get text =>
      isDark ? const Color(0xFFF2F4F0) : const Color(0xFF15181B);
  static Color get textSecondary =>
      isDark ? const Color(0xFF9BA39B) : const Color(0xFF5B6168);
  static Color get textMuted =>
      isDark ? const Color(0xFFC8CDC4) : const Color(0xFF3A3F45);

  static Color get accent =>
      isDark ? const Color(0xFF5FD3AE) : const Color(0xFF0B6E55);
  static Color get accentSoft =>
      isDark ? const Color(0xFF1C3A30) : const Color(0xFFE3F1EC);

  static Color get warning =>
      isDark ? const Color(0xFFFFB36B) : const Color(0xFFB85C12);
  static Color get warningBg =>
      isDark ? const Color(0xFF3A2A16) : const Color(0xFFFFF4E8);
  static Color get warningBorder =>
      isDark ? const Color(0xFF5C4020) : const Color(0xFFF2D4B0);

  static Color get critical =>
      isDark ? const Color(0xFFFF8A80) : const Color(0xFFB42318);
  static Color get criticalBg =>
      isDark ? const Color(0xFF3C1F1D) : const Color(0xFFFDECEA);
  static Color get criticalBorder =>
      isDark ? const Color(0xFF5C2E2A) : const Color(0xFFF4C7C1);

  static Color get track =>
      isDark ? const Color(0xFF272B25) : const Color(0xFFECEEEA);

  /// The bill hero card's background (SPEC.md: "Card da fatura (preto)") —
  /// always a near-black, independent of [isDark]. It used to just reuse
  /// [text] (which happens to be near-black in light mode), but [text]
  /// flips to near-white in dark mode, which turned the "black" bill card
  /// into an unreadable white-on-white card. This is its own token instead.
  static Color get heroSurface =>
      isDark ? const Color(0xFF000000) : const Color(0xFF15181B);

  /// < 80% verde; 80–99% laranja; ≥ 100% vermelho — regra de cor do
  /// orçamento (SPEC.md, seção Orçamento).
  static Color budgetColor(double ratio) {
    if (ratio >= 1) return critical;
    if (ratio >= 0.8) return warning;
    return accent;
  }
}
