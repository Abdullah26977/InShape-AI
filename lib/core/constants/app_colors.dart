import 'package:material_ui/material_ui.dart';

/// Stealth Carbon Black, Dark Forest Green & Championship Gold palette for InShape AI.
abstract final class AppColors {
  // Core Dark Surfaces
  static const Color obsidian = Color(0xFF060908);
  static const Color charcoal = Color(0xFF0B1310);
  static const Color charcoalElevated = Color(0xFF121F1A);
  static const Color deepForest = Color(0xFF0B2B1D);
  static const Color forestGreen = Color(0xFF144D35);
  static const Color forestGlow = Color(0xFF1B6947);
  static const Color glassOverlay = Color(0xDB0A120F);

  // Signature Accents (Gold-Yellow + Tactical Emerald Green)
  static const Color gold = Color(0xFFF5C518);
  static const Color goldBright = Color(0xFFFDE047);
  static const Color goldMuted = Color(0xFFB38B0C);
  static const Color emerald = Color(0xFF22C55E);
  static const Color emeraldSoft = Color(0xFF34D399);
  static const Color amber = Color(0xFFF59E0B);
  static const Color coralRed = Color(0xFFEF4444);

  // Borders
  static const Color borderTranslucent = Color(0x2E245E44);
  static const Color borderStrong = Color(0x5234D399);
  static const Color borderGold = Color(0x66F5C518);

  // Text Hierarchy
  static const Color textPrimary = Color(0xFFF3F7F4);
  static const Color textSecondary = Color(0xFF9FB0A7);
  static const Color textMuted = Color(0xFF63766D);

  static const LinearGradient aiOrbGradient = LinearGradient(
    colors: [Color(0xFF144D35), Color(0xFF08140F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldActionGradient = LinearGradient(
    colors: [goldBright, gold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient forestHeroGradient = LinearGradient(
    colors: [Color(0xFF133D2B), Color(0xFF0A1712), Color(0xFF070B09)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient obsidianCardGradient = LinearGradient(
    colors: [Color(0xFF111D18), Color(0xFF080D0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
