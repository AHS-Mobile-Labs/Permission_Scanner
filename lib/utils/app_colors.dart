import 'package:flutter/material.dart';

class AppPalette {
  final Color primary;
  final Color primaryContainer;
  final Color secondary;
  final Color secondaryContainer;
  final Color background;
  final Color cardBackground;
  final Color surfaceVariant;
  final Color textDark;
  final Color textMedium;
  final Color textLight;
  final Color riskSafe;
  final Color riskSafeContainer;
  final Color riskMedium;
  final Color riskMediumContainer;
  final Color riskDangerous;
  final Color riskDangerousContainer;
  final Color riskCritical;
  final Color riskCriticalContainer;
  final Color divider;
  final Color border;
  final Color onPrimary;

  const AppPalette({
    required this.primary,
    required this.primaryContainer,
    required this.secondary,
    required this.secondaryContainer,
    required this.background,
    required this.cardBackground,
    required this.surfaceVariant,
    required this.textDark,
    required this.textMedium,
    required this.textLight,
    required this.riskSafe,
    required this.riskSafeContainer,
    required this.riskMedium,
    required this.riskMediumContainer,
    required this.riskDangerous,
    required this.riskDangerousContainer,
    required this.riskCritical,
    required this.riskCriticalContainer,
    required this.divider,
    required this.border,
    required this.onPrimary,
  });
}

class AppColors {
  // Primary palette - green and white
  static const Color primary = Color(0xFF0E7B72);
  static const Color primaryContainer = Color(0xFFDCFCE7);
  static const Color secondary = Color(0xFF95CBC5);
  static const Color secondaryContainer = Color(0xFFF0FDF4);

  // Surfaces
  static const Color background = Color(0xFFFFFFFF);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFFFFFFF);

  // Text
  static const Color textDark = Color(0xFF111827);
  static const Color textMedium = Color(0xFF4B5563);
  static const Color textLight = Color(0xFF6B7280);

  // Semantic risk colors
  static const Color riskSafe = Color(0xFF16A34A);
  static const Color riskSafeContainer = Color(0xFFDCFCE7);
  static const Color riskMedium = Color(0xFFF59E0B);
  static const Color riskMediumContainer = Color(0xFFFEF3C7);
  static const Color riskDangerous = Color(0xFFDC2626);
  static const Color riskDangerousContainer = Color(0xFFFEE2E2);
  static const Color riskCritical = Color(0xFF7F1D1D);
  static const Color riskCriticalContainer = Color(0xFFFECACA);

  // Dividers & borders
  static const Color divider = Color(0xFFE5E7EB);
  static const Color border = Color(0xFFD1D5DB);

  // Gradients
  static const List<Color> primaryGradient = [
    Color(0xFF0A5D56),
    Color(0xFF0E7B72),
    Color(0xFF95CBC5),
  ];
  static const List<Color> dashboardGradient = [
    Color(0xFF0A5D56),
    Color(0xFF0E7B72),
  ];

  static const AppPalette light = AppPalette(
    primary: primary,
    primaryContainer: primaryContainer,
    secondary: secondary,
    secondaryContainer: secondaryContainer,
    background: background,
    cardBackground: cardBackground,
    surfaceVariant: surfaceVariant,
    textDark: textDark,
    textMedium: textMedium,
    textLight: textLight,
    riskSafe: riskSafe,
    riskSafeContainer: riskSafeContainer,
    riskMedium: riskMedium,
    riskMediumContainer: riskMediumContainer,
    riskDangerous: riskDangerous,
    riskDangerousContainer: riskDangerousContainer,
    riskCritical: riskCritical,
    riskCriticalContainer: riskCriticalContainer,
    divider: divider,
    border: border,
    onPrimary: Colors.white,
  );

  static const AppPalette dark = AppPalette(
    primary: Color(0xFF2DD4BF),
    primaryContainer: Color(0xFF134E4A),
    secondary: Color(0xFF95CBC5),
    secondaryContainer: Color(0xFF1A2E2B),
    background: Color(0xFF0F1413),
    cardBackground: Color(0xFF171F1D),
    surfaceVariant: Color(0xFF1E2825),
    textDark: Color(0xFFF3F4F6),
    textMedium: Color(0xFFD1D5DB),
    textLight: Color(0xFF9CA3AF),
    riskSafe: Color(0xFF4ADE80),
    riskSafeContainer: Color(0xFF143322),
    riskMedium: Color(0xFFFBBF24),
    riskMediumContainer: Color(0xFF382810),
    riskDangerous: Color(0xFFF87171),
    riskDangerousContainer: Color(0xFF3B1818),
    riskCritical: Color(0xFFFCA5A5),
    riskCriticalContainer: Color(0xFF4C1414),
    divider: Color(0xFF263330),
    border: Color(0xFF33413D),
    onPrimary: Color(0xFF042F2E),
  );

  static AppPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class AppTheme {
  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        primaryContainer: AppColors.primaryContainer,
        secondary: AppColors.secondary,
        secondaryContainer: AppColors.secondaryContainer,
        surface: AppColors.cardBackground,
        surfaceContainerHighest: AppColors.surfaceVariant,
        onPrimary: Colors.white,
        onSurface: AppColors.textDark,
        outline: AppColors.border,
        outlineVariant: AppColors.divider,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textDark,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: WidgetStateProperty.all(0),
        backgroundColor: WidgetStateProperty.all(AppColors.surfaceVariant),
        side: WidgetStateProperty.all(
          const BorderSide(color: AppColors.divider, width: 1),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 16),
        ),
        textStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 14, color: AppColors.textDark),
        ),
        hintStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 14, color: AppColors.textLight),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: AppColors.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primary, size: 22);
          }
          return const IconThemeData(color: AppColors.textLight, size: 22);
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return AppColors.surfaceVariant;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white;
            }
            return AppColors.textMedium;
          }),
          side: WidgetStateProperty.all(BorderSide.none),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.textDark,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
        headlineMedium: TextStyle(
          color: AppColors.textDark,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        titleLarge: TextStyle(
          color: AppColors.textDark,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: AppColors.textDark,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: AppColors.textDark, fontSize: 15),
        bodyMedium: TextStyle(color: AppColors.textMedium, fontSize: 14),
        bodySmall: TextStyle(color: AppColors.textLight, fontSize: 12),
        labelLarge: TextStyle(
          color: AppColors.textDark,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: TextStyle(
          color: AppColors.textMedium,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: TextStyle(
          color: AppColors.textLight,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  static ThemeData darkTheme() {
    const darkBg = Color(0xFF0F1413);
    const darkSurface = Color(0xFF171F1D);
    const darkSurfaceVariant = Color(0xFF1E2825);
    const darkDivider = Color(0xFF263330);
    const darkText = Color(0xFFF3F4F6);
    const darkTextMedium = Color(0xFFD1D5DB);
    const darkTextLight = Color(0xFF9CA3AF);
    const darkAccent = Color(0xFF2DD4BF);
    const darkOnPrimary = Color(0xFF042F2E);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
      canvasColor: darkSurface,
      colorScheme: const ColorScheme.dark(
        primary: darkAccent,
        primaryContainer: Color(0xFF134E4A),
        secondary: AppColors.secondary,
        secondaryContainer: Color(0xFF1A2E2B),
        surface: darkSurface,
        surfaceContainerHighest: darkSurfaceVariant,
        onPrimary: darkOnPrimary,
        onSurface: darkText,
        outline: Color(0xFF33413D),
        outlineVariant: darkDivider,
      ),
      scaffoldBackgroundColor: darkBg,
      dividerColor: darkDivider,
      dividerTheme: const DividerThemeData(color: darkDivider, thickness: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBg,
        foregroundColor: darkText,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: darkText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkDivider, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: WidgetStateProperty.all(0),
        backgroundColor: WidgetStateProperty.all(darkSurface),
        side: WidgetStateProperty.all(
          const BorderSide(color: darkDivider, width: 1),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 16),
        ),
        textStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 14, color: darkText),
        ),
        hintStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 14, color: darkTextLight),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: const Color(0xFF134E4A),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: darkAccent,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: darkTextLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: darkAccent, size: 22);
          }
          return const IconThemeData(color: darkTextLight, size: 22);
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return darkAccent;
            }
            return darkSurfaceVariant;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return darkOnPrimary;
            }
            return darkTextMedium;
          }),
          side: WidgetStateProperty.all(BorderSide.none),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: darkText,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          color: darkTextMedium,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: darkSurfaceVariant,
        contentTextStyle: TextStyle(color: darkText),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: darkText,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
        headlineMedium: TextStyle(
          color: darkText,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
        titleLarge: TextStyle(
          color: darkText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: darkText,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: darkText, fontSize: 15),
        bodyMedium: TextStyle(color: darkTextMedium, fontSize: 14),
        bodySmall: TextStyle(color: darkTextLight, fontSize: 12),
        labelLarge: TextStyle(
          color: darkText,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: TextStyle(
          color: darkTextMedium,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        labelSmall: TextStyle(
          color: darkTextLight,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
