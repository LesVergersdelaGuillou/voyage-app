import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const sunsetTop = Color(0xFFFF8A5C);
  static const sunsetBottom = Color(0xFFFFC371);
  static const seaTop = Color(0xFF2193B0);
  static const seaBottom = Color(0xFF6DD5ED);
  static const nightTop = Color(0xFF232526);
  static const nightBottom = Color(0xFF414345);
  static const coral = Color(0xFFFF6B6B);
  static const sand = Color(0xFFFFF6E9);
  static const palm = Color(0xFF2E8B57);

  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: coral,
        secondary: seaTop,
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
        backgroundColor: coral,
        foregroundColor: Colors.white,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? palm : Colors.grey),
      ),
    );
  }
}

/// Dégradé "coucher de soleil sur la mer" utilisé sur tous les écrans.
class SunsetBackground extends StatelessWidget {
  final Widget child;
  const SunsetBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.sunsetTop, AppTheme.sunsetBottom, AppTheme.seaBottom],
        ),
      ),
      child: child,
    );
  }
}
