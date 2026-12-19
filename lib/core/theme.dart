import 'package:flutter/material.dart';

/// App colours, so screens don't repeat raw `Color.fromARGB(...)` values.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF810000); // dark red
  static const Color primaryBright = Color(0xFFDA0B03); // focused borders
  static const Color authBackground = Color(0xFF261B1B);
  static const Color fieldText = Color(0xFF939393);
  static const Color mutedText = Color(0xFF989898);
  static const Color buttonText = Color(0xFFAFAEAE);
  static const Color star = Color(0xFFFBC02D);
  static const Color card = Color(0xFF212121);
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark();
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: border(AppColors.primary),
        enabledBorder: border(AppColors.primary),
        focusedBorder: border(AppColors.primaryBright),
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.buttonText,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
