import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AhiraColors {
  static const Color primary  = Color(0xFF6C3FCE);
  static const Color primary2 = Color(0xFF9B6EF3);
  static const Color primary3 = Color(0xFFC4A8FF);
  static const Color accent   = Color(0xFFF472B6);
  static const Color green    = Color(0xFF22C55E);
  static const Color red      = Color(0xFFF87171);
  static const Color amber    = Color(0xFFFBBF24);
  static const Color bg       = Color(0xFFF1EEFF);
  static const Color t1       = Color(0xFF1A0A3C);
  static const Color t2       = Color(0xFF4B3A72);
  static const Color t3       = Color(0xFF8B7AAE);
  static const Color t4       = Color(0xFFB8AECE);

  static const List<Color> gradMain = [Color(0xFF6C3FCE), Color(0xFFF472B6)];
  static const List<Color> gradSoft = [Color(0xFFEDE8FF), Color(0xFFF9EEF8), Color(0xFFFFF4EE)];
}

class AhiraTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor:   AhiraColors.primary,
      brightness:  Brightness.light,
      primary:     AhiraColors.primary,
      secondary:   AhiraColors.accent,
      surface:     AhiraColors.bg,
    ),
    scaffoldBackgroundColor: AhiraColors.bg,
    textTheme: GoogleFonts.interTextTheme().apply(
      bodyColor:    AhiraColors.t1,
      displayColor: AhiraColors.t1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AhiraColors.bg,
      elevation:       0,
      centerTitle:     false,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AhiraColors.primary,
        foregroundColor: Colors.white,
        minimumSize:     const Size(double.infinity, 52),
        shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation:       0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled:       true,
      fillColor:    const Color(0xFFF8F6FF),
      border:       OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x40C4A8FF))),
      enabledBorder:OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x30C4A8FF))),
      focusedBorder:OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AhiraColors.primary2, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor:     Colors.white,
      selectedItemColor:   AhiraColors.primary,
      unselectedItemColor: AhiraColors.t4,
      elevation:           8,
      type:                BottomNavigationBarType.fixed,
    ),
  );
}

LinearGradient get ahiraGradient => const LinearGradient(
  colors: AhiraColors.gradMain,
  begin:  Alignment.topLeft,
  end:    Alignment.bottomRight,
);

LinearGradient get ahiraSoftGradient => const LinearGradient(
  colors: AhiraColors.gradSoft,
  begin:  Alignment.topLeft,
  end:    Alignment.bottomRight,
);

TextStyle ahiraHeading(double size, {Color color = AhiraColors.t1, FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);

TextStyle ahiraBody(double size, {Color color = AhiraColors.t2}) =>
    GoogleFonts.inter(fontSize: size, color: color, height: 1.45);
