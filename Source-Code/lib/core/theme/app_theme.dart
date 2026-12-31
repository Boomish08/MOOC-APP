import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTheme {
  static const navy = Color(0xFF0B1B3F);
  static const purple = Color(0xFF6247F5);
  static const pink = Color(0xFF9C8CFF);
  static const background = Color(0xFFF6F6FB);
  static const muted = Color(0xFF737B92);
  static const line = Color(0xFFE8EAF2);
  static const softShadow = [
    BoxShadow(color: Color(0x100B1B3F), blurRadius: 18, offset: Offset(0, 7)),
  ];

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.light,
        ).copyWith(
          primary: purple,
          onPrimary: Colors.white,
          secondary: pink,
          onSecondary: navy,
          surface: Colors.white,
          onSurface: navy,
          onSurfaceVariant: muted,
        );
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData(brightness: Brightness.light).textTheme,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: navy,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: purple, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: purple,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: purple,
        foregroundColor: Colors.white,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: purple.withValues(alpha: .10),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected) ? purple : muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF77C9B7),
          onPrimary: const Color(0xFF073B34),
          secondary: const Color(0xFFFFB48C),
          onSecondary: const Color(0xFF45220F),
          surface: const Color(0xFF172625),
          onSurface: const Color(0xFFF1F3EE),
          onSurfaceVariant: const Color(0xFFA9B5AF),
        ),
    scaffoldBackgroundColor: const Color(0xFF101B1A),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      ThemeData(brightness: Brightness.dark).textTheme,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF101B1A),
      foregroundColor: Color(0xFFF1F3EE),
      centerTitle: false,
    ),
  );
}
