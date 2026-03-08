import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color backgroundBase = Color(0xFF030303);
  static const Color backgroundSecondary = Color(0xFF090A10);
  static const Color deepPurple = Color(0xFF1C2140);
  static const Color indigo = Color(0xFF0E1528);
  static const Color neonBlue = Color(0xFF18D3FF);
  static const Color glassFill = Color(0x2AFFFFFF);
  static const Color glassBorder = Color(0x4DFFFFFF);
  static const Color textPrimary = Color(0xFFF5F7FF);
  static const Color textSecondary = Color(0xFFC3C6E5);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      backgroundBase,
      backgroundSecondary,
      indigo,
    ],
    stops: <double>[0.03, 0.5, 1],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[neonBlue, Color(0xFF5B8BFF)],
  );
}

