import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Material 3 theme built from the MarginMate tokens.
abstract final class AppTheme {
  static const _fontFamily = 'NotoSans';
  static const _fallback = ['NotoSansEthiopic'];

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      onPrimary: AppColors.surface,
      secondary: AppColors.emerald,
      onSecondary: AppColors.surface,
      error: AppColors.red700,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _fontFamily,
      fontFamilyFallback: _fallback,
      scaffoldBackgroundColor: AppColors.background,
    );

    final text = base.textTheme.apply(bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary, fontFamily: _fontFamily, fontFamilyFallback: _fallback);
    final radius10 = BorderRadius.circular(10);

    return base.copyWith(
      textTheme: text.copyWith(
        displaySmall: text.displaySmall?.copyWith(fontSize: 32, fontWeight: FontWeight.w700),
        headlineSmall: text.headlineSmall?.copyWith(fontSize: 24, fontWeight: FontWeight.w600),
        titleLarge: text.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
        bodyLarge: text.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.45, color: AppColors.textSecondary),
        labelLarge: text.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius10, borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: radius10, borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: radius10, borderSide: const BorderSide(color: AppColors.navy, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: radius10, borderSide: const BorderSide(color: AppColors.red700)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: radius10, borderSide: const BorderSide(color: AppColors.red700, width: 1.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.surface,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: radius10),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: _fontFamily, fontFamilyFallback: _fallback),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: AppColors.navy),
          shape: RoundedRectangleBorder(borderRadius: radius10),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: _fontFamily, fontFamilyFallback: _fallback),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColors.navy, minimumSize: const Size(48, 48))),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.navy50,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.navy50,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? AppColors.navy : AppColors.textSecondary,
            fontFamily: _fontFamily,
            fontFamilyFallback: _fallback,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: AppColors.navy),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    );
  }
}
