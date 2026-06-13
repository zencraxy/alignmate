import 'package:flutter/material.dart';

class AppColors {
  // Common Colors
  static const Color primary = Color(0xFF8B5CF6); // Vibrant Royal Violet
  static const Color primaryLight = Color(0xFFA78BFA);
  static const Color primaryDark = Color(0xFF6D28D9);
  
  static const Color secondary = Color(0xFF10B981); // Emerald Green (Good Posture)
  static const Color error = Color(0xFFF43F5E); // Rose Red (Vibrant and crisp)
  static const Color warning = Color(0xFFF59E0B); // Amber (Warning Posture)
  static const Color info = Color(0xFF06B6D4); // Cyan
  static const Color gold = Color(0xFFFBBF24); // Gold (Streak Counter)

  // Dark Theme Palette - Upgraded to Royal Midnight Indigo Space
  static const Color bgDark = Color(0xFF0B0D19); // Royal Midnight
  static const Color surfaceDark = Color(0xFF15192E); // Deep Indigo Surface
  static const Color surfaceLightDark = Color(0xFF242B4A); // Muted Indigo Slate
  static const Color textPrimaryDark = Color(0xFFF8FAFC); // Off-White
  static const Color textSecondaryDark = Color(0xFF94A3B8); // Slate Gray
  static const Color textMutedDark = Color(0xFF64748B); // Cool Gray
  
  // Light Theme Palette
  static const Color bgLight = Color(0xFFF8FAFC); // Very Light Gray/Blue
  static const Color surfaceLight = Colors.white;
  static const Color surfaceDarkLight = Color(0xFFE2E8F0); // Border Gray
  static const Color textPrimaryLight = Color(0xFF0F172A); // Deep Slate
  static const Color textSecondaryLight = Color(0xFF475569); // Cool Slate
  static const Color textMutedLight = Color(0xFF94A3B8); // Gray

  // Gradients
  static const Gradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient goodPostureGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient badPostureGradient = LinearGradient(
    colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient glassGradient = LinearGradient(
    colors: [
      Color(0x1AFFFFFF),
      Color(0x0DFFFFFF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
