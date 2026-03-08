import 'package:flutter/material.dart';

class UiConstants {
  UiConstants._();

  static const double screenPadding = 20;
  static const double cardRadius = 24;
  static const double artworkRadius = 28;
  static const double blurSigma = 18;

  static const List<BoxShadow> glowShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x402980FF),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x26000000),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];
}

