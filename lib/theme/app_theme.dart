import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ──── Primary Colors (Pink Background) ──────────────────────
  static const Color primaryDark = Color(0xFFF9E5DD); // Blush pink (main bg)
  static const Color secondaryDark = Color(0xFFFCEFE9); // Lighter blush
  static const Color cardDark = Color(0xFFFFFFFF); // White cards
  static const Color surfaceDark = Color(0xFFF3D5C9); // Slightly darker blush

  // ──── Accent Colors (Teal #015054 Dominant) ─────────────────
  static const Color accentPink = Color(
    0xFF015054,
  ); // Dark teal (main accent for bars/buttons)
  static const Color accentTeal = Color(0xFF017A7F); // Medium teal
  static const Color accentBlue = Color(0xFF02999F); // Light teal
  static const Color accentAmber = Color(0xFFFF8A65); // Warm coral
  static const Color accentRed = Color(0xFFEF5350); // Soft red
  static const Color accentGreen = Color(0xFF66BB6A); // Soft green

  // ──── Text Colors (Dark text on light bg) ───────────────────
  static const Color textPrimary = Color(0xFF3E2723); // Dark brown
  static const Color textSecondary = Color(0xFF795548); // Medium brown
  static const Color textMuted = Color(0xFFA1887F); // Light brown

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: primaryDark,
    primaryColor: accentPink,
    colorScheme: const ColorScheme.light(
      primary: accentPink,
      secondary: accentTeal,
      surface: cardDark,
      error: accentRed,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: textPrimary,
    ),
    textTheme: GoogleFonts.notoSerifThaiTextTheme(
      ThemeData.light().textTheme.copyWith(
        headlineLarge: const TextStyle(
          color: textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: const TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: const TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: const TextStyle(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: const TextStyle(color: textPrimary, fontSize: 16),
        bodyMedium: const TextStyle(color: textSecondary, fontSize: 14),
        bodySmall: const TextStyle(color: textMuted, fontSize: 12),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: accentPink,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.notoSerifThai(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: cardDark,
      elevation: 4,
      shadowColor: const Color(0x1A015054),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accentPink,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.notoSerifThai(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: accentPink,
      selectedItemColor: Colors.white,
      unselectedItemColor: Color(0xFF80A8AA),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    iconTheme: const IconThemeData(color: textPrimary),
    dividerColor: surfaceDark,
  );

  // Gradient for cards/backgrounds
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardDark, surfaceDark],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentPink, accentTeal],
  );

  // Box decoration for glassmorphism
  static BoxDecoration glassDecoration = BoxDecoration(
    color: cardDark.withValues(alpha: 0.85),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: accentPink.withValues(alpha: 0.15), width: 1),
    boxShadow: [
      BoxShadow(
        color: accentPink.withValues(alpha: 0.08),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ],
  );
}
