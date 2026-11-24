import 'package:flutter/material.dart';

class AppTheme {
  // Daylight Enterprise Palette (Cool Slate 50 / Pure White / Slate 900 / Indigo 600)
  static const Color daylightCanvas = Color(0xFFF8FAFC); // Cool Slate 50
  static const Color cardWhite = Color(0xFFFFFFFF);     // Pure Crisp White
  static const Color surfaceBorder = Color(0xFFE2E8F0); // Subtle Border Slate 200
  static const Color textPrimary = Color(0xFF0F172A);   // Primary Ink Slate 900
  static const Color textSecondary = Color(0xFF64748B); // Secondary Slate 500
  static const Color textMuted = Color(0xFF94A3B8);     // Muted Slate 400

  // Semantic Indicators
  static const Color success = Color(0xFF16A34A);       // Green 600
  static const Color successBg = Color(0xFFF0FDF4);     // Green 50
  static const Color successBorder = Color(0xFFBBF7D0); // Green 200

  static const Color warning = Color(0xFFD97706);       // Amber 600
  static const Color warningBg = Color(0xFFFFFBEB);     // Amber 50
  static const Color warningBorder = Color(0xFFFDE68A); // Amber 200

  static const Color danger = Color(0xFFDC2626);        // Red 600
  static const Color dangerBg = Color(0xFFFEF2F2);      // Red 50
  static const Color dangerBorder = Color(0xFFFECACA);  // Red 200

  static const Color info = Color(0xFF0284C7);          // Sky 600
  static const Color infoBg = Color(0xFFF0F9FF);        // Sky 50
  static const Color infoBorder = Color(0xFFBAE6FD);    // Sky 200

  // Backward compatibility aliases
  static const Color stoneCanvas = daylightCanvas;
  static const Color obsidian = Color(0xFF0F172A);
  static const Color obsidianElevated = Color(0xFF1E293B);
  static const Color warmBorder = surfaceBorder;
  static const Color ink = textPrimary;
  static const Color muted = textSecondary;
  static const Color navy = obsidian;
  static const Color surface = daylightCanvas;
  static const Color cardBorder = surfaceBorder;

  static const List<Map<String, dynamic>> whiteLabelPresets = [
    {'name': 'Hyper Indigo', 'hex': '#4F46E5', 'color': Color(0xFF4F46E5)},
    {'name': 'Signal Orange', 'hex': '#F97316', 'color': Color(0xFFF97316)},
    {'name': 'Electric Emerald', 'hex': '#10B981', 'color': Color(0xFF10B981)},
    {'name': 'Deep Teal', 'hex': '#0F766E', 'color': Color(0xFF0F766E)},
    {'name': 'Crimson Pulse', 'hex': '#E11D48', 'color': Color(0xFFE11D48)},
  ];

  static BoxDecoration obsidianMetalCard(Color accentColor) {
    return BoxDecoration(
      color: cardWhite,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: surfaceBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x060F172A),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    );
  }

  static ThemeData build(Color primary, Color accent) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      surface: cardWhite,
      surfaceContainerHighest: daylightCanvas,
      onSurface: textPrimary,
      outline: surfaceBorder,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: daylightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: daylightCanvas,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: surfaceBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardWhite,
        indicatorColor: primary.withValues(alpha: 0.12),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: textSecondary, size: 24);
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: surfaceBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: surfaceBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          elevation: 0,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          elevation: 0,
        ),
      ),
    );
  }
}
