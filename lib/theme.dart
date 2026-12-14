import 'package:flutter/material.dart';

import 'data/cafe_themes.dart';
import 'data/menu.dart';

/// Aktif kafe markasının renk ve köşe değerleri.
/// Tema değiştiğinde tüm ekranlar buradan güncel renkleri okur.
class Brand {
  static CafeBrand get current => activeCafeBrand;
  static Color get red => activeCafeBrand.accent;
  static Color get ink => activeCafeBrand.ink;
  static Color get cream => activeCafeBrand.surfaceLight;
  static double get radius => activeCafeBrand.radius;
}

/// Ekran genişliği eşikleri.
class Breakpoints {
  static const tablet = 600.0;
  static const desktop = 1100.0;
  static const contentMax = 1240.0;
}

ThemeData buildTheme(Brightness brightness, [CafeBrand? brand]) {
  final b = brand ?? activeCafeBrand;
  final dark = brightness == Brightness.dark;
  final accent = dark ? b.darkAccent : b.accent;
  final r = b.radius;
  final base = ColorScheme.fromSeed(
    seedColor: b.accent,
    brightness: brightness,
  );
  final scheme = base.copyWith(
    primary: dark ? const Color(0xFFEFE3C2) : b.accent,
    onPrimary: dark ? const Color(0xFF1A1F17) : const Color(0xFFFFFDF9),
    secondary: accent,
    onSecondary: dark ? const Color(0xFF1A1F17) : Colors.white,
    secondaryContainer: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.12)!
        : Color.lerp(b.surfaceLight, b.accent, 0.12)!,
    onSecondaryContainer: dark ? const Color(0xFFF4ECE1) : b.ink,
    surface: dark ? b.surfaceDark : b.surfaceLight,
    onSurface: dark ? const Color(0xFFF4ECE1) : b.ink,
    surfaceContainerLowest: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.05)!
        : Color.lerp(b.surfaceLight, Colors.white, 0.72)!,
    surfaceContainerLow: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.08)!
        : Color.lerp(b.surfaceLight, Colors.white, 0.55)!,
    surfaceContainer: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.11)!
        : Color.lerp(b.surfaceLight, b.ink, 0.05)!,
    surfaceContainerHigh: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.15)!
        : Color.lerp(b.surfaceLight, b.ink, 0.09)!,
    onSurfaceVariant: dark
        ? const Color(0xFFB8B0A2)
        : Color.lerp(b.ink, b.surfaceLight, 0.42)!,
    outlineVariant: dark
        ? Color.lerp(b.surfaceDark, const Color(0xFFEFE3C2), 0.18)!
        : Color.lerp(b.surfaceLight, b.ink, 0.14)!,
  );

  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular((r - 2).clamp(6, 24)),
      ),
      side: BorderSide(color: scheme.outlineVariant),
      showCheckmark: false,
      color: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerLowest,
      ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurface,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(r),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primary,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primary,
      selectedIconTheme: IconThemeData(color: scheme.onPrimary),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: scheme.onSurfaceVariant,
        fontSize: 13,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.primary,
      contentTextStyle: TextStyle(
        color: scheme.onPrimary,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular((r - 2).clamp(8, 20)),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
  final text = theme.textTheme;
  return theme.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}
