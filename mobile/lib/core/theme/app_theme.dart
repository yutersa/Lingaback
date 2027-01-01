import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/theme/app_colors.dart';
import 'package:yazykoved_mobile/core/theme/app_tokens.dart';
import 'package:yazykoved_mobile/core/theme/app_typography.dart';

extension AppTheme on ThemeData {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    splashFactory: InkRipple.splashFactory,
    scaffoldBackgroundColor: AppColors.canvas,
    fontFamily: AppTypography.sansFontFamily,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.inkPrimary,
      secondary: AppColors.accentCrimson,
      onSecondary: AppColors.inkPrimary,
      surfaceContainerHighest: AppColors.surfaceSecondary,
      onSurfaceVariant: AppColors.inkSecondary,
      outline: AppColors.borderHairline,
      error: AppColors.danger,
      onError: AppColors.inkOnLight,
    ),
    textTheme: const TextTheme(
      displayLarge: AppTypography.h1,
      headlineMedium: AppTypography.h2,
      titleMedium: AppTypography.sectionTitle,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.body,
      titleSmall: AppTypography.bodyStrong,
      bodySmall: AppTypography.caption,
      labelSmall: AppTypography.micro,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfacePrimary,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.borderDivider,
      thickness: 1,
      space: 1,
    ),
    chipTheme: const ChipThemeData(
      showCheckmark: false,
      backgroundColor: AppColors.surfaceSecondary,
      selectedColor: AppColors.surfaceSelectedMono,
      side: BorderSide(color: AppColors.borderChip),
      shape: StadiumBorder(),
      labelStyle: AppTypography.bodyStrong,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.inkPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceElevated,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.modal),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.inkPrimary,
        foregroundColor: AppColors.inkOnPureWhite,
        disabledBackgroundColor: AppColors.surfaceDisabled,
        disabledForegroundColor: AppColors.inkOnLight,
        minimumSize: const Size(48, 54),
        elevation: 0,
        textStyle: AppTypography.ctaPrimary,
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.inkPrimary,
        backgroundColor: Colors.transparent,
        minimumSize: const Size(48, 46),
        elevation: 0,
        side: const BorderSide(color: AppColors.borderGhost),
        textStyle: AppTypography.bodyStrong,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.inkLink,
        textStyle: AppTypography.link,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surfaceSecondary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: AppTypography.body.copyWith(color: AppColors.inkTertiary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderChip),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderChip),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.inkPrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    ),
  );
}
