import 'package:flutter/material.dart';

class AppTheme {
  static const Color headerBlue = Color(0xFF1E3A5F);
  static const Color accentOrange = Color(0xFFFF6B35);
  static const Color headerCardBlue = Color(0xFF2A4A6F);

  static Color headerBackground(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF121212)
        : headerBlue;
  }

  static Color headerCardBackground(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF1E1E1E)
        : headerCardBlue;
  }

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6750A4),
      brightness: brightness,
      surface: isDark ? const Color(0xFF121212) : Colors.white,
      onSurface: isDark ? Colors.white : const Color(0xFF1E3A5F),
    
    
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF121212) : Colors.white,
      cardColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      dividerColor: isDark ? Colors.grey[700] : Colors.grey[200],
      iconTheme: IconThemeData(
        color: isDark ? Colors.white : const Color(0xFF1E3A5F),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(
          color: isDark ? Colors.white : const Color(0xFF1E3A5F),
        ),
        bodyMedium: TextStyle(
          color: isDark ? Colors.grey[300] : Colors.grey[600],
        ),
        titleLarge: TextStyle(
          color: isDark ? Colors.white : const Color(0xFF1E3A5F),
          fontWeight: FontWeight.bold,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Colors.grey[600]! : Colors.grey[300]!,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? Colors.white : AppTheme.headerBlue,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentOrange
              : Colors.grey,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accentOrange.withValues(alpha: 0.5)
              : Colors.grey[400],
        ),
      ),
    );
  }
}
