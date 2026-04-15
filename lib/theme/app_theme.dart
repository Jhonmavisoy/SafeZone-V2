import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Neo-Brutalist Color Palette
  static const Color primary = Color(0xFF1A1A1A);
  static const Color accentYellow = Color(0xFFFFCC00);
  static const Color accentRed = Color(0xFFE63B2E);
  static const Color accentBlue = Color(0xFF0055FF);
  static const Color background = Color(0xFFF5F0E8);
  static const Color darkBackground = Color(0xFF1E1E1E);
  static const Color darkPrimary = Color(0xFFF5F0E8);

  // Border & Shadows
  static const double borderWidth = 3.0;
  static const Offset shadowOffset = Offset(4, 4);

  static ThemeData get themeData {
    return ThemeData(
      scaffoldBackgroundColor: background,
      primaryColor: primary, // Border/Shadow color
      cardColor: Colors.white,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accentYellow,
        error: accentRed,
        surface: background,
        onSurface: primary,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.w900,
        ),
        displayMedium: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.w900,
        ),
        displaySmall: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.w900,
        ),
        headlineMedium: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.w900,
        ),
        headlineSmall: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: GoogleFonts.inter(color: primary),
        bodyMedium: GoogleFonts.inter(color: primary),
        labelLarge: GoogleFonts.spaceGrotesk(
          color: primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: primary,
          shape: const ContinuousRectangleBorder(),
          side: const BorderSide(color: primary, width: borderWidth),
        ),
      ),
    );
  }

  static ThemeData get darkThemeData {
    return ThemeData(
      scaffoldBackgroundColor: darkBackground,
      primaryColor: darkPrimary, // Border/Shadow color
      cardColor: const Color(0xFF2D2D2D),
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        secondary: accentYellow,
        error: accentRed,
        surface: darkBackground,
        onSurface: darkPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.w900,
        ),
        displayMedium: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.w900,
        ),
        displaySmall: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.w900,
        ),
        headlineMedium: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.w900,
        ),
        headlineSmall: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: GoogleFonts.inter(color: darkPrimary),
        bodyMedium: GoogleFonts.inter(color: darkPrimary),
        labelLarge: GoogleFonts.spaceGrotesk(
          color: darkPrimary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: darkPrimary,
          shape: const ContinuousRectangleBorder(),
          side: const BorderSide(color: darkPrimary, width: borderWidth),
        ),
      ),
    );
  }
}
