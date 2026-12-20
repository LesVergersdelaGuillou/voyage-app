import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette « Cyclades » : ciel égéen, eau turquoise, maisons blanches.
class AppTheme {
  static const skyTop = Color(0xFF6FD3E7);
  static const sea = Color(0xFF3BBFCC);
  static const deepBlue = Color(0xFF155E8F);
  static const santorini = Color(0xFF2D6CDF);
  static const white = Color(0xFFFFFFFF);
  static const foam = Color(0xFFF2FAFC);

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: santorini,
        secondary: sea,
        surface: Colors.white,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.92),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: santorini,
        foregroundColor: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? deepBlue : Colors.grey),
      ),
    );
  }
}

/// Dégradé « mer Égée » : turquoise en haut, bleu profond en bas.
class AegeanBackground extends StatelessWidget {
  final Widget child;
  const AegeanBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.skyTop, AppTheme.sea, AppTheme.deepBlue],
        ),
      ),
      child: child,
    );
  }
}
