import 'dart:ui';

enum SemanticCluster({
  required final Color gradientTop,
  required final Color gradientBottom,
  required final Color accent,
  required final Color ambientGlow,
  required final Color ambientGlowAlt,
  required final Color chipFill,
}) {
  coral(
    gradientTop: Color(0xFFFF6B4A),
    gradientBottom: Color(0xFFFA3852),
    accent: Color(0xFFFF524E),
    ambientGlow: Color(0xFF381418),
    ambientGlowAlt: Color(0xFF3A1A10),
    chipFill: Color(0x2EFA3852),
  ),
  amber(
    gradientTop: Color(0xFFFFE57F),
    gradientBottom: Color(0xFFF5B71A),
    accent: Color(0xFFF5B71A),
    ambientGlow: Color(0xFF3A2B0E),
    ambientGlowAlt: Color(0xFF34260A),
    chipFill: Color(0x2EF5B71A),
  ),
  mint(
    gradientTop: Color(0xFF6FF2A8),
    gradientBottom: Color(0xFF28B872),
    accent: Color(0xFF49B675),
    ambientGlow: Color(0xFF113022),
    ambientGlowAlt: Color(0xFF0E291C),
    chipFill: Color(0x2E28B872),
  ),
  sky(
    gradientTop: Color(0xFF8AB4FF),
    gradientBottom: Color(0xFF5A6BFF),
    accent: Color(0xFF7B8CFF),
    ambientGlow: Color(0xFF151D3B),
    ambientGlowAlt: Color(0xFF111A36),
    chipFill: Color(0x2E7B8CFF),
  ),
}

enum EditorialPalette({
  required final Color gradientTop,
  required final Color gradientBottom,
}) {
  darkOlive(gradientTop: Color(0xFF364028), gradientBottom: Color(0xFF22291A)),
  pineForest(gradientTop: Color(0xFF23472B), gradientBottom: Color(0xFF16301C)),
  dustyLilac(gradientTop: Color(0xFF6D5A9E), gradientBottom: Color(0xFF4D3F73)),
  nightBlue(gradientTop: Color(0xFF163256), gradientBottom: Color(0xFF0E2038)),
  plumBerry(gradientTop: Color(0xFF6E3252), gradientBottom: Color(0xFF4A2036)),
  oliveChartreuse(
    gradientTop: Color(0xFF7A8A14),
    gradientBottom: Color(0xFF57640C),
  ),
  warmTaupe(gradientTop: Color(0xFF847A6E), gradientBottom: Color(0xFF635B52)),
  deepTeal(gradientTop: Color(0xFF125866), gradientBottom: Color(0xFF0A3B46)),
  pineSlate(gradientTop: Color(0xFF0C383A), gradientBottom: Color(0xFF072426)),
  dustyTerracottaRose(
    gradientTop: Color(0xFFB8847E),
    gradientBottom: Color(0xFF8F625D),
  ),
  deepMahogany(
    gradientTop: Color(0xFF5C2224),
    gradientBottom: Color(0xFF3B1416),
  ),
}

abstract final class const AppColors._() {
  static const Color canvas = Color(0xFF000000);
  static const Color nightCatalogTop = Color(0xFF091224);
  static const Color nightCatalogMid = Color(0xFF050914);
  static const Color nightCatalogBottom = Color(0xFF000000);

  static const Color surfacePrimary = Color(0xFF121212);
  static const Color surfaceSecondary = Color(0xFF141414);
  static const Color surfaceAmbientBase = Color(0xFF0E0A0A);
  static const Color surfaceDock = Color(0xE6161616);
  static const Color surfaceElevated = Color(0xFF1E1E1E);
  static const Color surfaceElevatedHigh = Color(0xFF222222);
  static const Color surfaceNearBlack = Color(0xFF050505);
  static const Color surfaceCoachmark = Color(0xFFFFFFFF);
  static const Color surfaceSkip = Color(0xFF1C1C1C);
  static const Color surfaceUtility = Color(0xFF262626);
  static const Color surfaceUtilityDark = Color(0xFF1A1A1A);
  static const Color surfaceAmbientButton = Color(0x14FFFFFF);
  static const Color surfaceDisabled = Color(0xFF4A4A4A);
  static const Color surfaceSelectedMono = Color(0xFFE5E5E5);
  static const Color surfaceActiveSegment = Color(0xFF2A2A2A);
  static const Color surfaceWeeklyPast = Color(0x8A28282C);
  static const Color surfaceWeeklyFuture = Color(0x6E222226);
  static const Color borderWeeklySlot = Color(0x22FFFFFF);
  static const Color borderWeeklyFilledSlot = Color(0x14FFFFFF);
  static const Color borderWeeklyFutureSlot = Color(0x12FFFFFF);
  static const Color inkWeeklyPlus = Color(0x8FFFFFFF);

  static const Color scrimBarrier = Color(0x73000000);
  static const Color backlightHalo = Color(0x0FFFFFFF);

  static const Color trackInactive = Color(0xFF3A3A3A);
  static const Color trackRing = Color(0xFF222222);
  static const Color tickInactive = Color(0xFF484848);
  static const Color tickActive = Color(0xFFB0B0B0);

  static const Color borderHairline = Color(0xFF262626);
  static const Color borderDivider = Color(0xFF1F1F1F);
  static const Color borderChip = Color(0xFF2E2E2E);
  static const Color borderDock = Color(0x14FFFFFF);
  static const Color borderGhost = Color(0xFF666666);
  static const Color borderDestructive = Color(0xFF848484);
  static const Color borderMonoCircle = Color(0xFF3C3C3C);
  static const Color borderUtilityOutline = Color(0xFF3C424E);
  static const Color borderToolboxDash = Color(0xFF2E333D);
  static const Color borderStreak = Color(0xFF222222);

  static const Color inkPrimary = Color(0xFFFFFFFF);
  static const Color inkSecondary = Color(0xFF8E8E93);
  static const Color inkSubtitleAlt = Color(0xFF9A9A9A);
  static const Color inkTertiary = Color(0xFF6E6E6E);
  static const Color navIconInactive = Color(0xFF8A8A8F);
  static const Color inkMuted = Color(0xFF7A7A7A);
  static const Color inkBodySoft = Color(0xFFF2F2F2);
  static const Color inkLink = Color(0xFFE5E5E5);
  static const Color inkSkip = Color(0xFFD8D8D8);
  static const Color inkCoachmarkBody = Color(0xFF3C3C43);
  static const Color inkOnLight = Color(0xFF0E0E0E);
  static const Color inkOnPureWhite = Color(0xFF000000);
  static const Color inkArrow = Color(0xFFE5E5E5);
  static const Color inkToggleIcon = Color(0xFFE0E0E0);
  static const Color inkStepperDisabled = Color(0xFF4A4A4A);

  static const Color accentCrimson = Color(0xFFFA3852);

  static const Color success = Color(0xFF28B872);
  static const Color successTint = Color(0xFF0E291C);

  static const Color warning = Color(0xFFF5B71A);
  static const Color warningTint = Color(0xFF2B2108);

  static const Color danger = Color(0xFFFF4D5E);
  static const Color dangerTint = Color(0xFF2E1015);

  static const Color gems = Color(0xFF8AB4FF);
  static const Color gemsTint = Color(0xFF111D33);

  static const Color tabSocialStart = Color(0xFF34C77B);
  static const Color tabSocialEnd = Color(0xFFF5B71A);
  static const Color tabLibraryTop = Color(0xFFF5B71A);
  static const Color tabLibraryLegs = Color(0xFF7B8CFF);
}
