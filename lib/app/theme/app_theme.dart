
import 'package:flutter/material.dart';

/// Brand colours. Widgets never use these directly: they read `Theme.of(context).colorScheme`,
/// so light and dark mode both work everywhere and a palette change only touches this file.
class AppColors {
  AppColors._();

  // Light palette (soft pink / dusty rose / warm off-white)
  static const lightPrimary = Color(0xFFB84876);
  static const lightPrimaryContainer = Color(0xFFFBE0E9);
  static const lightBackground = Color(0xFFFFF8F9);
  static const lightText = Color(0xFF2E2428);
  static const lightMuted = Color(0xFF6F5F65);
  static const lightBorder = Color(0xFFEBD9DF);

  // Dark palette (deep plum-charcoal)
  static const darkPrimary = Color(0xFFF0A0BE);
  static const darkPrimaryContainer = Color(0xFF5A2640);
  static const darkBackground = Color(0xFF1B1317);
  static const darkCard = Color(0xFF261B20);
  static const darkText = Color(0xFFF3E7EB);
  static const darkMuted = Color(0xFFB9A5AC);
  static const darkBorder = Color(0xFF3B2B32);
}

class AppSizes {
  AppSizes._();

  static const double radius = 16;
  static const double buttonHeight = 48;
  static const double pagePadding = 16;
  static const double maxContentWidth = 1100;
  static const double maxFormWidth = 640;
}

const _fontFamily = 'Tajawal';

ColorScheme _scheme(Brightness brightness) {
  if (brightness == Brightness.dark) {
    return ColorScheme.fromSeed(
      seedColor: AppColors.lightPrimary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.darkPrimary,
      onPrimary: const Color(0xFF3D0C21),
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: const Color(0xFFFFD9E5),
      secondary: const Color(0xFFE5B5C1),
      onSecondary: const Color(0xFF3F2029),
      secondaryContainer: const Color(0xFF55343E),
      onSecondaryContainer: const Color(0xFFFFD9E1),
      tertiary: const Color(0xFFE2C2A5),
      tertiaryContainer: const Color(0xFF4A3828),
      onTertiaryContainer: const Color(0xFFF7DFC9),
      error: const Color(0xFFF2B8B5),
      surface: AppColors.darkBackground,
      onSurface: AppColors.darkText,
      onSurfaceVariant: AppColors.darkMuted,
      outline: const Color(0xFF7A656D),
      outlineVariant: AppColors.darkBorder,
      surfaceContainerLowest: AppColors.darkCard,
      surfaceContainerLow: const Color(0xFF2B2025),
      surfaceContainer: const Color(0xFF30242A),
      surfaceContainerHigh: const Color(0xFF362931),
      surfaceContainerHighest: const Color(0xFF3D2F37),
    );
  }

  return ColorScheme.fromSeed(
    seedColor: AppColors.lightPrimary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.lightPrimary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.lightPrimaryContainer,
    onPrimaryContainer: const Color(0xFF5E1D37),
    secondary: const Color(0xFF9C5F6E),
    onSecondary: Colors.white,
    secondaryContainer: const Color(0xFFF0DCE1),
    onSecondaryContainer: const Color(0xFF4A2A33),
    tertiary: const Color(0xFF8A6A4F),
    tertiaryContainer: const Color(0xFFF3E6DA),
    onTertiaryContainer: AppColors.lightText,
    error: const Color(0xFFB3261E),
    surface: AppColors.lightBackground,
    onSurface: AppColors.lightText,
    onSurfaceVariant: AppColors.lightMuted,
    outline: const Color(0xFFCDB8BF),
    outlineVariant: AppColors.lightBorder,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFFCF0F3),
    surfaceContainer: const Color(0xFFF9EBEF),
    surfaceContainerHigh: const Color(0xFFF5E5EA),
    surfaceContainerHighest: const Color(0xFFF1DFE5),
  );
}

/// One function builds both themes, so light and dark can never drift apart.
ThemeData buildTheme(Brightness brightness) {
  final scheme = _scheme(brightness);
  final base = ThemeData(
    brightness: brightness,
    fontFamily: _fontFamily,
  );

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );

  final buttonSize = const Size.fromHeight(AppSizes.buttonHeight);

  // Fixed: explicitly assign the theme text color to every custom text style.
  final textTheme = base.textTheme
      .apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      )
      .copyWith(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: scheme.onSurface,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: scheme.onSurface,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: scheme.onSurface,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          height: 1.4,
          color: scheme.onSurface,
        ),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: _fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: textTheme,

    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),

    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radius),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: _fontFamily,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),

    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primaryContainer,
      selectedIconTheme: IconThemeData(color: scheme.primary),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        fontFamily: _fontFamily,
        color: scheme.primary,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontFamily: _fontFamily,
        color: scheme.onSurfaceVariant,
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: buttonSize,
        shape: shape,
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.primary,
        side: BorderSide(color: scheme.primary),
        minimumSize: buttonSize,
        shape: shape,
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: TextStyle(
        fontFamily: _fontFamily,
        color: scheme.onSurface,
      ),
      checkmarkColor: scheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    tabBarTheme: TabBarThemeData(
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      indicatorColor: scheme.primary,
      dividerColor: scheme.outlineVariant,
      labelStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(
        fontFamily: _fontFamily,
        fontWeight: FontWeight.w500,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHighest,
      ),
    ),

    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
    ),

    listTileTheme: ListTileThemeData(
      iconColor: scheme.primary,
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        fontFamily: _fontFamily,
        color: scheme.onInverseSurface,
      ),
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
  );
}
