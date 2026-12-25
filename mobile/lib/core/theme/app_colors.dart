import 'package:flutter/widgets.dart';

/// Brand colour tokens (docs/UX_DESIGN.md §1.1).
abstract final class AppColors {
  static const navy = Color(0xFF14213D);
  static const navy700 = Color(0xFF1F3157);
  static const navy50 = Color(0xFFE8EBF2);
  static const background = Color(0xFFF4F6FA);
  static const surface = Color(0xFFFFFFFF);

  static const emerald = Color(0xFF16A36A);
  static const emerald700 = Color(0xFF0E7A4E);
  static const emerald50 = Color(0xFFE6F6EF);

  static const amber = Color(0xFFF4A62A);
  static const amber800 = Color(0xFF8A5A00);
  static const amber50 = Color(0xFFFEF4E2);

  static const red = Color(0xFFDC4545);
  static const red700 = Color(0xFFB02E2E);
  static const red50 = Color(0xFFFCE9E9);

  /// Graph bars that carry no good/bad meaning. Checked against [emerald] for colour-blind readers.
  static const chartBlue = Color(0xFF3E5C9A);

  static const textPrimary = Color(0xFF14213D);
  static const textSecondary = Color(0xFF5B6478);
  static const border = Color(0xFFDDE2EC);
}

/// 4-pt spacing scale.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}
