import 'package:material_ui/material_ui.dart';

/// High-contrast dark-first athletic color system for InShape AI.
abstract final class AppColors {
  static const Color obsidian = Color(0xFF090C10);
  static const Color charcoal = Color(0xFF121721);
  static const Color charcoalElevated = Color(0xFF181F2C);
  static const Color glassOverlay = Color(0xCC121721);

  static const Color voltLime = Color(0xFFCCFF00);
  static const Color cyberCyan = Color(0xFF00F0FF);
  static const Color coralRed = Color(0xFFFF4D4D);
  static const Color amber = Color(0xFFFFB020);
  static const Color emerald = Color(0xFF00E59B);

  static const Color borderTranslucent = Color(0x14FFFFFF);
  static const Color borderStrong = Color(0x29FFFFFF);

  static const Color textPrimary = Color(0xFFF4F7FB);
  static const Color textSecondary = Color(0xFF9AA4B2);
  static const Color textMuted = Color(0xFF636E7E);

  static const LinearGradient aiOrbGradient = LinearGradient(
    colors: [cyberCyan, voltLime],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient obsidianCardGradient = LinearGradient(
    colors: [Color(0xFF161D29), Color(0xFF0E131B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
