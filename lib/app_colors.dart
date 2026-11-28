import 'package:flutter/material.dart';

import 'theme_service.dart';

/// Central color palette (light + dark). All old getter names are kept.
class AppColors {
  AppColors._();

  static bool get isDark => ThemeService.darkMode.value;
  static Color _p(Color light, Color dark) => isDark ? dark : light;

  // Backgrounds / surfaces
  static Color get bg => _p(const Color(0xFFE3F0E9), const Color(0xFF17343B));
  static Color get surface =>
      _p(const Color(0xFFF5FBF7), const Color(0xFF203F43));
  static Color get subtle =>
      _p(const Color(0xFFDCEEE6), const Color(0xFF294B49));

  // Borders
  static Color get border =>
      _p(const Color(0xFFC4DED2), const Color(0xFF41695E));
  static Color get borderStrong =>
      _p(const Color(0xFFA9CBBE), const Color(0xFF527D70));

  // Text
  static Color get text => _p(const Color(0xFF17343B), const Color(0xFFE2F5EB));
  static Color get textSecondary =>
      _p(const Color(0xFF365C53), const Color(0xFFC5E5D8));
  static Color get textMuted =>
      _p(const Color(0xFF496A60), const Color(0xFFA9D8C5));
  static Color get textFaint =>
      _p(const Color(0xFF52746A), const Color(0xFF9DC5B7));

  // Tinted chips / banners
  static Color get indigoBg =>
      _p(const Color(0xFFE2E8F5), const Color(0xFF303F59));
  static Color get blueBg =>
      _p(const Color(0xFFDCECF3), const Color(0xFF254651));
  static Color get greenBg =>
      _p(const Color(0xFFD5EBDD), const Color(0xFF254D40));
  static Color get selectedBg =>
      _p(const Color(0xFFC5E5D8), const Color(0xFF326253));
  static Color get redBg =>
      _p(const Color(0xFFFCE8E8), const Color(0xFF482D35));
  static Color get redBorder =>
      _p(const Color(0xFFDDA6AC), const Color(0xFF94505C));

  // Tinted text
  static Color get greenText =>
      _p(const Color(0xFF205A40), const Color(0xFFA9E8B8));
  static Color get redText =>
      _p(const Color(0xFFA32839), const Color(0xFFFFB8BE));
  static Color get indigoText =>
      _p(const Color(0xFF47578F), const Color(0xFFC2CFFF));
  static Color get accent =>
      _p(const Color(0xFF326253), const Color(0xFFA9D8C5));

  // TaskMind brand
  static Color get brand =>
      _p(const Color(0xFF326253), const Color(0xFFA9D8C5));
  static Color get brandSoft =>
      _p(const Color(0xFFC5E5D8), const Color(0xFF326253));
  static const Color brandDeep = Color(0xFF285B48);
  static const Color amber = Color(0xFFF5A524);
  static const Color coral = Color(0xFFFF6B57);
}
