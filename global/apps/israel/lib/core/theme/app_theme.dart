import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';

class AppTheme {
  /// Фирменный шрифт приложения (см. секцию fonts в pubspec.yaml).
  static const String fontFamily = 'Onest';
  // Standalone component styles do not inherit ThemeData's font fallback.
  static const _fontFallback = ['NotoSansHebrew'];

  static ThemeData get lightTheme => _buildTheme(AppThemeColors.light);

  static ThemeData get darkTheme => _buildTheme(AppThemeColors.dark);

  static ThemeData _buildTheme(AppThemeColors c) {
    final isDark = c.isDark;
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final overlayStyle = isDark
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          );

    Color navigationColor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? c.white
        : Color.lerp(c.secondaryText, c.primaryText, isDark ? .18 : .28)!;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      fontFamilyFallback: _fontFallback,
      scaffoldBackgroundColor: c.background,
      primaryColor: c.accent,
      extensions: [c],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.accent,
        onPrimary: isDark ? c.background : c.white,
        secondary: c.accent,
        onSecondary: isDark ? c.background : c.white,
        error: c.red,
        onError: isDark ? c.background : c.white,
        surface: c.cardBackground,
        onSurface: c.primaryText,
        outline: c.secondaryText,
        outlineVariant: c.divider,
        primaryContainer: c.lightAccent,
        onPrimaryContainer: c.accent,
        secondaryContainer: c.lightAccent,
        onSecondaryContainer: c.accent,
        errorContainer: c.redLight,
        onErrorContainer: c.red,
        surfaceContainerHighest: c.searchFieldFill,
        onSurfaceVariant: c.secondaryText,
      ),
      // Keep mouse hover and accessibility labels without touch popups.
      tooltipTheme: const TooltipThemeData(
        triggerMode: TooltipTriggerMode.manual,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        systemOverlayStyle: overlayStyle,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: _fontFallback,
          color: c.primaryText,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: c.accent),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: c.primaryText,
        ),
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w400,
          color: c.primaryText,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: c.accent,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: c.primaryText,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: c.primaryText,
        ),
        bodySmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: c.secondaryText,
        ),
        labelLarge: TextStyle(
          fontFamily: fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: c.accent,
        ),
        labelSmall: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.primaryText,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.cardBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accentFill,
          foregroundColor: c.white,
          disabledBackgroundColor: c.gray,
          disabledForegroundColor: c.secondaryText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accentFill,
          foregroundColor: c.white,
          disabledBackgroundColor: c.gray,
          disabledForegroundColor: c.secondaryText,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: _fontFallback,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.accent,
          side: BorderSide(color: c.accent),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: _fontFallback,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.cardBackground,
        selectedItemColor: c.accent,
        unselectedItemColor: c.secondaryText,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontFamily: fontFamily,
            fontFamilyFallback: _fontFallback,
            fontSize: 12,
            height: 1.15,
            letterSpacing: -.18,
            fontWeight: FontWeight.w600,
            color: navigationColor(states),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(color: navigationColor(states));
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.searchFieldFill,
        hintStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: _fontFallback,
          fontSize: 14,
          color: c.secondaryText,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.smallRadius),
          borderSide: BorderSide(color: c.accent, width: 1.2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? c.cardBackground : c.primaryText,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: _fontFallback,
          fontSize: 14,
          color: isDark ? c.primaryText : c.white,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardBackground,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.cardBackground,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.cardBackground,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.gray,
      ),
      dividerTheme: DividerThemeData(
        color: c.divider,
        thickness: AppDimensions.dividerHeight,
      ),
    );
  }
}
