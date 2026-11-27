import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles from SPEC.md's "Tokens visuais" table. Named after the
/// spec's own labels so a design review can map one to one back to it.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _inter(double size, FontWeight weight,
      {Color? color, double? letterSpacing}) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.text,
      letterSpacing: letterSpacing,
    );
  }

  /// 22 / 700 — título da tela.
  static TextStyle screenTitle({Color? color}) =>
      _inter(22, FontWeight.w700, color: color);

  /// 32 / 700, letter-spacing -0.5 — valor de destaque (saldo, fatura, orçamento).
  static TextStyle highlightValue({Color? color}) =>
      _inter(32, FontWeight.w700, color: color, letterSpacing: -0.5);

  /// 16 / 600 — título de seção.
  static TextStyle sectionTitle({Color? color}) =>
      _inter(16, FontWeight.w600, color: color);

  /// 15 / 500 — corpo.
  static TextStyle body({Color? color}) =>
      _inter(15, FontWeight.w500, color: color);

  /// 15 / 600 — corpo em destaque (valores de transação, botões).
  static TextStyle bodyStrong({Color? color}) =>
      _inter(15, FontWeight.w600, color: color);

  /// 13–14 / 400–600 — secundário.
  static TextStyle secondary(
          {Color? color, FontWeight weight = FontWeight.w400}) =>
      _inter(13, weight, color: color ?? AppColors.textSecondary);

  static TextStyle secondary14(
          {Color? color, FontWeight weight = FontWeight.w500}) =>
      _inter(14, weight, color: color ?? AppColors.text);

  /// 12 / 400 — metadado.
  static TextStyle meta({Color? color}) =>
      _inter(12, FontWeight.w400, color: color ?? AppColors.textSecondary);

  /// 11 / 400 (600 quando ativa) — aba da navegação inferior.
  static TextStyle tab({required bool active}) => _inter(
        11,
        active ? FontWeight.w600 : FontWeight.w400,
        color: active ? AppColors.accent : AppColors.textSecondary,
      );
}
