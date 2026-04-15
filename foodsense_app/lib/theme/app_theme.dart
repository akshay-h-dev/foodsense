import 'package:flutter/material.dart';

class AppColors {
  // Primary brand
  static const primary = Color(0xFF1D9E75);
  static const primaryDark = Color(0xFF0f7a5a);
  static const primaryLight = Color(0xFFE8F7F2);
  static const primaryBorder = Color(0xFFC6EEE1);

  // Text
  static const textDark = Color(0xFF1A1A2E);
  static const textMid = Color(0xFF6B7280);
  static const textLight = Color(0xFF9CA3AF);

  // Background
  static const background = Color(0xFFF8F9FA);
  static const surface = Colors.white;
  static const surfaceAlt = Color(0xFFF3F4F6);

  // Borders
  static const border = Color(0xFFE5E7EB);
  static const borderLight = Color(0xFFF3F4F6);

  // Macros
  static const protein = Color(0xFF3B82F6);
  static const proteinBg = Color(0xFFEFF6FF);
  static const carbs = Color(0xFFF59E0B);
  static const carbsBg = Color(0xFFFFFBEB);
  static const fat = Color(0xFFFF7043);
  static const fatBg = Color(0xFFFFF5F3);
  static const fibre = Color(0xFF1D9E75);
  static const fibreBg = Color(0xFFE8F7F2);

  // Others
  static const orange = Color(0xFFFF7043);
  static const orangeBg = Color(0xFFFFF0EB);
  static const blue = Color(0xFF3B82F6);
  static const blueBg = Color(0xFFEFF6FF);
  static const tabBg = Color(0xFFEBEBF0);
}

class AppTextStyles {
  static const heading1 = TextStyle(
    fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textDark,
  );
  static const heading2 = TextStyle(
    fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark,
  );
  static const heading3 = TextStyle(
    fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textDark,
  );
  static const body = TextStyle(
    fontSize: 15, fontWeight: FontWeight.w400, color: AppColors.textDark,
  );
  static const bodyMid = TextStyle(
    fontSize: 14, color: AppColors.textMid,
  );
  static const caption = TextStyle(
    fontSize: 12, color: AppColors.textLight,
  );
  static const label = TextStyle(
    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark,
  );
  static const buttonText = TextStyle(
    fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'sans-serif',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}