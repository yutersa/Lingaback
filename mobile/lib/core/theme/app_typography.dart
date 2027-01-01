import 'package:flutter/widgets.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';

extension AppTypography on TextStyle {
  static const String serifFontFamily = 'SourceSerif4';
  static const String sansFontFamily = 'Inter';
  static const String fontFamily = sansFontFamily;

  static const List<FontVariation> _w400 = [FontVariation.weight(400)];
  static const List<FontVariation> _w500 = [FontVariation.weight(500)];
  static const List<FontVariation> _w600 = [FontVariation.weight(600)];
  static const List<FontVariation> _w700 = [FontVariation.weight(700)];

  static const TextStyle h1 = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    height: 1.08,
    letterSpacing: -0.5,
    color: AppColors.inkPrimary,
  );

  static const TextStyle h1SemiBold = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 1.08,
    letterSpacing: -0.5,
    color: AppColors.inkPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    height: 1.12,
    color: AppColors.inkPrimary,
  );

  static const TextStyle h2SemiBold = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 1.12,
    color: AppColors.inkPrimary,
  );

  static const TextStyle glyphLabel = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 1.12,
    color: AppColors.inkOnLight,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    height: 1.35,
    color: AppColors.inkSecondary,
  );

  static const TextStyle rowTitle = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    height: 1.3,
    color: AppColors.inkPrimary,
  );

  static const TextStyle ctaPrimary = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 1.2,
    color: AppColors.inkOnPureWhite,
  );

  static const TextStyle eyebrow = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    fontVariations: _w700,
    height: 1.2,
    letterSpacing: 0.9,
    color: AppColors.inkPrimary,
  );

  static const TextStyle meta = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    height: 1.35,
    color: AppColors.inkSecondary,
  );

  static const TextStyle link = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    fontVariations: _w500,
    height: 1.35,
    color: AppColors.inkLink,
  );

  static const TextStyle display = h1SemiBold;
  static const TextStyle headline = h2SemiBold;

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 22 / 17,
    color: AppColors.inkPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    height: 1.35,
    color: AppColors.inkPrimary,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 1.35,
    color: AppColors.inkPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    fontVariations: _w400,
    height: 1.35,
    color: AppColors.inkSecondary,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: sansFontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    fontVariations: _w600,
    height: 14 / 11,
    color: AppColors.inkSecondary,
  );

  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
