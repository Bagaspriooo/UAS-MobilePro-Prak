import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color red = Color(0xFFE31212);
}

/// Gaya judul besar yang bulat dan playful (Fredoka).
TextStyle headingStyle({double size = 28, Color? color}) {
  return GoogleFonts.fredoka(
    fontSize: size,
    fontWeight: FontWeight.w600,
    height: 1.15,
    color: color,
  );
}

/// Memakai font DM Sans pada setiap gaya teks tema. Ditulis per gaya (bukan
/// lewat GoogleFonts.dmSansTextTheme) supaya tipe TextTheme tetap sama dengan
/// milik ThemeData di versi Flutter ini.
TextTheme _withDmSans(TextTheme t) {
  TextStyle? f(TextStyle? s) =>
      s == null ? null : GoogleFonts.dmSans(textStyle: s);
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: AppColors.red,
    brightness: brightness,
  );

  final scheme = isDark
      ? base.copyWith(
          primary: const Color(0xFFFF5B5B),
          onPrimary: Colors.black,
        )
      : base.copyWith(
          primary: AppColors.red,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFFFE3E3),
          onPrimaryContainer: const Color(0xFF7A0A0A),
          surface: Colors.white,
          surfaceContainerLow: const Color(0xFFF6F6F8),
          surfaceContainer: const Color(0xFFF1F1F4),
          surfaceContainerHigh: const Color(0xFFEFEFF2),
          surfaceContainerHighest: const Color(0xFFE8E8EC),
        );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: _withDmSans(ThemeData(brightness: brightness).textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: scheme.primary.withValues(alpha: 0.14),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: ZoomPageTransitionsBuilder(),
        TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
      },
    ),
  );
}
