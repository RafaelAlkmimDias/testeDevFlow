import 'package:flutter/material.dart';

/// Paleta de cores do app Arrow Finder
abstract class AppColors {
  // Primary colors
  static const Color primary = Color(0xFFFF9800); // Orange 500
  static const Color primaryLight = Color(0xFFFFB74D); // Orange 300
  static const Color primaryDark = Color(0xFFF57C00); // Orange 700

  // Accent colors
  static const Color accent = Color(0xFF4CAF50); // Green for detection

  // Onboarding slide colors
  static const Color slideCapture = Color(0xFFFF9800); // Orange
  static const Color slideDetection = Color(0xFF9C27B0); // Purple
  static const Color slideSearch = Color(0xFF4CAF50); // Green

  // Neutral colors
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);

  // Dark mode
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFB3B3B3);
}
