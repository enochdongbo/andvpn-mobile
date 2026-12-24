import 'package:flutter/material.dart';

/// AndVPN mobile theme — aligned with desktop `styles.css` tokens.
class AndVpnTheme {
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryTint = Color(0xFFDBEAFE);
  static const Color bg = Color(0xFFEEF2F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFE2E8F0);
  static const Color border = Color(0xFF94A3B8);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF475569);
  static const Color success = Color(0xFF16A34A);
  static const Color destructive = Color(0xFFDC2626);
  static const Color warning = Color(0xFFD97706);

  static const Color bgDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color cardDark = Color(0xFF334155);
  static const Color borderDark = Color(0xFF475569);
  static const Color inkDark = Color(0xFFF8FAFC);
  static const Color mutedDark = Color(0xFFB8C5D6);
  static const Color primaryTintDark = Color(0xFFEFF6FF);

  /// @deprecated Use [primary] — kept for any lingering green references.
  static const Color brand = primary;
  static const Color brandDark = primaryDark;

  static const double radius = 16;

  static ThemeData light() {
    final scheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryTint,
      secondary: primaryDark,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: border,
      error: destructive,
    );
    return _polish(
      ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: scheme,
        scaffoldBackgroundColor: bg,
        fontFamily: 'Segoe UI',
      ),
      ink,
      bg,
      primary,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.dark(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF1E3A8A),
      secondary: primaryTintDark,
      surface: surfaceDark,
      onSurface: inkDark,
      onSurfaceVariant: mutedDark,
      outline: borderDark,
      error: destructive,
    );
    return _polish(
      ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: bgDark,
        fontFamily: 'Segoe UI',
      ),
      inkDark,
      bgDark,
      primary,
    );
  }

  static ThemeData _polish(
    ThemeData base,
    Color fg,
    Color bgColor,
    Color accent,
  ) {
    return base.copyWith(
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: bgColor,
        foregroundColor: fg,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: base.colorScheme.surface,
        indicatorColor: accent.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: base.colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: base.colorScheme.outline.withValues(alpha: 0.35),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        titleTextStyle: TextStyle(
          color: fg,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: base.colorScheme.outline.withValues(alpha: 0.35),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
