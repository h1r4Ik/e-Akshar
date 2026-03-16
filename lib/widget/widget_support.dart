import 'package:flutter/material.dart';

class AppWidget {
  // Light theme colors
  static const Color lightPrimaryDark = Color(0xFF1A2D90);
  static const Color lightAccent = Color.fromARGB(255, 141, 198, 251);
  static const Color lightSecondary = Color.fromARGB(255, 126, 128, 138);
  static const Color lightBackground = Color(0xFFf9fdff);
  static const Color lightSurface = Colors.white;
  static const Color lightTextDark = Color.fromARGB(255, 27, 27, 27);

  // Dark theme colors
  static const Color darkPrimaryLight = Color(0xFF1A2D90);
  static const Color darkAccent = Color.fromARGB(255, 141, 198, 251);
  static const Color darkSecondary = Color.fromARGB(255, 200, 200, 200);
  static const Color darkBackground = Color.fromARGB(255, 43, 43, 43);
  static const Color darkSurface = Color.fromARGB(255, 52, 52, 52);
  static const Color darkTextLight = Color(0xFFE0E0E0);

  // Helper method to get text color based on theme
  static Color getTextColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkTextLight
        : lightPrimaryDark;
  }

  // Helper method to get background color based on theme
  static Color getBackgroundColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkBackground
        : lightBackground;
  }

  // Helper method to get surface color based on theme
  static Color getSurfaceColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkSurface
        : lightSurface;
  }

  static TextStyle boldTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 23.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Poppins',
    );
  }

  static TextStyle headerTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 18.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Poppins',
    );
  }

  static TextStyle settingTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 18.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.w400,
    );
  }

  static TextStyle settingsubTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 14.0,
      color: isDark ? darkAccent : lightAccent,
      fontWeight: FontWeight.w400,
    );
  }

  static TextStyle lightTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 15.0,
      color: isDark ? darkSecondary : lightSecondary,
      fontWeight: FontWeight.normal,
    );
  }

  static TextStyle subTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 12.0,
      color: isDark ? darkTextLight : lightTextDark,
      fontWeight: FontWeight.normal,
    );
  }

  static TextStyle hintTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 16.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
    );
  }
} 
