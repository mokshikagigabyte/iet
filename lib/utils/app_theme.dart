import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      scaffoldBackgroundColor: AppColors.bgCream,
      primaryColor: AppColors.primaryGreen,
      fontFamily: 'Serif', // Apni font family yahan add karo

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgCream,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.primaryGreen),
        titleTextStyle: TextStyle(
          color: AppColors.primaryGreen,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),

      colorScheme: ColorScheme.fromSwatch().copyWith(
        secondary: AppColors.primaryGold,
      ),
    );
  }
}