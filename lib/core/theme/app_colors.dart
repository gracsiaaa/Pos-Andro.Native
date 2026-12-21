import 'package:flutter/material.dart';

/// Centralized immutable color tokens for the POS design system.
abstract final class AppColors {
  // Core brand & surface palette
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF3525CD);
  static const Color background = Color(0xFFFAF8FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputBackground = Color(0xFFF2F3FF);
  static const Color secondarySurface = Color(0xFFEAEDFF);
  static const Color infoBackground = Color(0xFFDEF7F9);
  static const Color turquoiseAccent = Color(0xFF6DF5E1);

  // Semantic & neutral palette
  static const Color textPrimary = Color(0xFF151A30);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color border = Color(0xFFE5E7F2);

  // Derived interactive & accessible contrast tokens
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color secondaryPressed = Color(0xFFDCE1FF);
  static const Color dangerDark = Color(0xFFB91C1C);
  static const Color disabledBackground = Color(0xFFE5E7F2);
  static const Color disabledForeground = Color(0xFF9CA3AF);

  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color errorSoft = Color(0xFFFEF2F2);
  static const Color infoForeground = Color(0xFF0F766E);
  static const Color neutralSoft = Color(0xFFF3F4F6);
  static const Color shadowBase = Color(0xFF151A30);
}
