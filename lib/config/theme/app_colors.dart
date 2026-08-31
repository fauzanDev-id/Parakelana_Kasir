import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Background
  static const Color background = Color(0xFF050505); // Very dark almost black
  static const Color scaffoldBg = Color(0xFF0A0A0A); 

  // Surface
  static const Color surface = Color(0xFF141414);
  static const Color surfaceVariant = Color(0xFF1F1F1F);
  static const Color surfaceLight = Color(0xFF2E2E2E);

  // Accent
  static const Color primary = Color(0xFFFFFFFF); // Clean white
  static const Color primaryLight = Color(0xFFE0E0E0);
  static const Color secondary = Color(0xFF8A8A8A); // Charcoal gray
  static const Color secondaryLight = Color(0xFFB3B3B3);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);
  static const Color textHint = Color(0xFF666666);

  // Status (slightly muted to fit dark theme)
  static const Color success = Color(0xFF388E3C);
  static const Color warning = Color(0xFFF57F17);
  static const Color error = Color(0xFFD32F2F);
  static const Color info = Color(0xFF1976D2);

  // Border & Divider
  static const Color border = Color(0xFF292929);
  static const Color divider = Color(0xFF1A1A1A);

  // Card gradients - updated to sleek monochrome
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [surface, surfaceVariant],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A2A2A), Color(0xFF141414)],
  );

  static const LinearGradient balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1F1F1F), Color(0xFF0A0A0A)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF333333), Color(0xFF141414)],
  );
}
