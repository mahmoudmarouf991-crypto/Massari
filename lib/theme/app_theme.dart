import 'package:flutter/material.dart';

/// ألوان التطبيق (ديناميكية: فاتح/داكن). متستخدمش const مع الألوان دي.
class AppColors {
  static bool dark = false;

  static Color get navy => const Color(0xFF101C3D);
  static Color get primary => dark ? const Color(0xFF2B4A9B) : const Color(0xFF101C3D);
  static Color get bg => dark ? const Color(0xFF0B1226) : const Color(0xFFEEF1F7);
  static Color get surface => dark ? const Color(0xFF121B39) : const Color(0xFFFFFFFF);
  static Color get surface2 => dark ? const Color(0xFF0F1730) : const Color(0xFFF5F7FB);
  static Color get ink => dark ? const Color(0xFFEEF1FB) : const Color(0xFF101C3D);
  static Color get inkSoft => dark ? const Color(0xFFAAB3D0) : const Color(0xFF5B6684);
  static Color get muted => dark ? const Color(0xFF6F7AA0) : const Color(0xFF93A0BD);
  static Color get line => dark ? const Color(0xFF22304F) : const Color(0xFFE4E8F2);
  static Color get green => const Color(0xFF1FA971);
  static Color get greenSoft => dark ? const Color(0xFF12301F) : const Color(0xFFE3F7EE);
  static Color get amber => const Color(0xFFE2933B);
  static Color get red => const Color(0xFFDF5A5A);
  static Color get blue => const Color(0xFF3F7DE0);
  static Color get gold => const Color(0xFFC9A24A);
  static Color get purple => const Color(0xFF8B6FD8);
}

class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1226) : const Color(0xFFEEF1F7);
    final surface = isDark ? const Color(0xFF121B39) : const Color(0xFFFFFFFF);
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1FA971),
        brightness: b,
      ).copyWith(surface: surface),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
      ),
    );
  }
}
