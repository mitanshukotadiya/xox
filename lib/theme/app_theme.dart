import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/constants.dart';

class AppTheme {
  static ThemeData get darkNeonTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.neonCyan,
      textTheme: GoogleFonts.orbitronTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        bodyLarge: GoogleFonts.exo2(color: Colors.white70),
        bodyMedium: GoogleFonts.exo2(color: Colors.white70),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.orbitron(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(color: AppColors.neonCyan, blurRadius: 10),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
    );
  }
}
