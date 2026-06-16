// lib/core/constants/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand greens — matched to the PDF
  static const Color primary      = Color(0xFF1A6B3C); // dark forest green (headers, buttons)
  static const Color primaryDark  = Color(0xFF124D2B); // pressed state
  static const Color primaryLight = Color(0xFFE8F5EE); // card backgrounds, chips
  static const Color primaryMid   = Color(0xFF2D9B5F); // progress bars, accents

  // Surface & background
  static const Color white      = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF6F8F7);
  static const Color surface    = Color(0xFFFFFFFF);
  static const Color divider    = Color(0xFFE5E9E7);

  // Text
  static const Color textPrimary   = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF6B7C74);
  static const Color textHint      = Color(0xFF9EAAA5);

  // Semantic
  static const Color error   = Color(0xFFDC3545);
  static const Color success = Color(0xFF28A745);
  static const Color warning = Color(0xFFFFC107);

  // Payment method brand colors
  static const Color orangeMoney   = Color(0xFFFF6D00);
  static const Color africellMoney = Color(0xFF6A1B9A);
  static const Color otherMoney    = Color(0xFF546E7A);

  // Queue status
  static const Color statusLow      = Color(0xFF4CAF50);
  static const Color statusModerate = Color(0xFFFFC107);
  static const Color statusHigh     = Color(0xFFF44336);
}
