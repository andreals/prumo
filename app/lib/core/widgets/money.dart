import 'package:intl/intl.dart';

/// Formats integer cents (the backend's Cents scalar — see
/// backend/internal/graph/model/scalars.go) as a BRL string. `showCents:
/// false` rounds to whole reais, matching how the budget screens in the
/// design never show centavos.
String formatCents(int cents, {bool showCents = true}) {
  final reais = cents / 100;
  final pattern = showCents ? '#,##0.00' : '#,##0';
  return 'R\$ ${NumberFormat(pattern, 'pt_BR').format(reais)}';
}

/// Signed amount with the design's "− R$ 1,00" / "+ R$ 1,00" convention
/// (U+2212 minus, not a hyphen) — positive is income, negative is expense.
String formatSignedCents(int signedCents, {bool showCents = true}) {
  final sign = signedCents >= 0 ? '+ ' : '− ';
  return sign + formatCents(signedCents.abs(), showCents: showCents);
}
