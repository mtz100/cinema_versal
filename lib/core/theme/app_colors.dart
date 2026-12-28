import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF07060B);
  static const surface = Color(0xFF13111A);
  static const surfaceHigh = Color(0xFF1E1926);
  static const surfaceCard = Color(0xFF171420);
  static const primary = Color(0xFFE23B4A);
  static const primaryLight = Color(0xFFFF5D68);
  static const primaryDeep = Color(0xFF8E1524);
  static const gold = Color(0xFFE4C27A);
  static const goldLight = Color(0xFFF7DE98);
  static const goldDeep = Color(0xFFB8893E);
  static const textPrimary = Color(0xFFF7F2EA);
  static const textSecondary = Color(0xFFA89BB0);
  static const error = Color(0xFFFF6B6B);
  static const success = Color(0xFF3DDC97);
  static const outline = Color(0x28FFFFFF);
  static const outlineGold = Color(0x55E4C27A);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryLight, primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [goldLight, goldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [Color(0xFF221721), Color(0xFF13111A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
