import 'package:flutter/material.dart';

class HybreakTheme {
  static const Color primary = Color(0xFFADFF2F);
  static const Color primaryAlt = Color(0xFFB2EC5D);
  static const Color canvas = Colors.white;
  static const Color card = Colors.white;
  static const Color text = Colors.black87;
  static const Color muted = Colors.black54;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  static const double gapXs = 4;
  static const double gapSm = 8;
  static const double gapMd = 12;
  static const double gapLg = 16;
  static const double gapXl = 24;

  static ButtonStyle primaryButton(BuildContext context) => ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.black,
        minimumSize: const Size(140, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMd)),
      );
}


