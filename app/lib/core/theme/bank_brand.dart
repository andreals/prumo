import 'package:flutter/material.dart';

import 'app_colors.dart';

/// A bank's brand color + short mark, used to render a lightweight "logo"
/// badge instead of a real trademarked logo image — this is a mock app with
/// no license to reproduce bank logos, so a colored initials badge in the
/// bank's known brand color is the honest stand-in. Swap for real logo
/// assets (SvgPicture per bank) when there's a licensed asset to use.
class BankBrand {
  const BankBrand({required this.color, required this.mark});
  final Color color;
  final String mark;
}

const _brands = <String, BankBrand>{
  'Nubank': BankBrand(color: Color(0xFF820AD1), mark: 'nu'),
  'Itaú': BankBrand(color: Color(0xFFEC7000), mark: 'i'),
  'Inter': BankBrand(color: Color(0xFFFF7A00), mark: 'inter'),
  'Bradesco': BankBrand(color: Color(0xFFCC092F), mark: 'B'),
  'XP': BankBrand(color: Color(0xFF000000), mark: 'XP'),
};

BankBrand bankBrand(String bankName) {
  final known = _brands[bankName];
  if (known != null) return known;
  final initial = bankName.isEmpty ? '?' : bankName[0].toUpperCase();
  return BankBrand(color: AppColors.textMuted, mark: initial);
}

/// The badge itself — a rounded-square with the bank's brand color and mark.
class BankLogo extends StatelessWidget {
  const BankLogo({super.key, required this.bankName, this.size = 28});

  final String bankName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brand = bankBrand(bankName);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: brand.color, borderRadius: BorderRadius.circular(size * 0.3)),
      child: FittedBox(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size * 0.12),
          child: Text(
            brand.mark,
            maxLines: 1,
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.42),
          ),
        ),
      ),
    );
  }
}
