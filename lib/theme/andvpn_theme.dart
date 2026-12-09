import 'package:flutter/material.dart';

/// Compact AndVPN look — mirror desktop IA without heavy decoration.
class AndVpnTheme {
  static const Color brand = Color(0xFF0B6E4F);
  static const Color brandDark = Color(0xFF084C37);
  static const Color surface = Color(0xFFF5F7F6);
  static const Color ink = Color(0xFF12231C);
  static const Color surfaceDark = Color(0xFF0E1612);
  static const Color inkDark = Color(0xFFE6EEE9);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand,
        brightness: Brightness.light,
        primary: brand,
        surface: surface,
      ),
      scaffoldBackgroundColor: surface,
    );
    return _polish(base, ink, surface);
  }

  /// Stub dark theme — brand tokens only; polish later.
  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand,
        brightness: Brightness.dark,
        primary: brand,
        surface: surfaceDark,
      ),
      scaffoldBackgroundColor: surfaceDark,
    );
    return _polish(base, inkDark, surfaceDark);
  }

  static ThemeData _polish(ThemeData base, Color fg, Color bg) {
    return base.copyWith(
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: bg,
        foregroundColor: fg,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        indicatorColor: brand.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
