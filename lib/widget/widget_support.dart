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
      fontSize: 22.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Roboto',
    );
  }

  static TextStyle headerTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 18.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Roboto',
    );
  }

  static TextStyle settingTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 18.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.w400,
      fontFamily: 'Roboto'
    );
  }

  static TextStyle settingsubTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 14.0,
      color: isDark ? darkAccent : lightAccent,
      fontWeight: FontWeight.w400,
      fontFamily: 'Roboto'
    );
  }

  static TextStyle lightTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 15.0,
      color: isDark ? darkSecondary : lightSecondary,
      fontWeight: FontWeight.normal,
      fontFamily: 'Roboto'
    );
  }

  static TextStyle subTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 12.0,
      color: isDark ? darkTextLight : lightTextDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Roboto'
    );
  }

  static TextStyle hintTextFieldStyle({BuildContext? context}) {
    final isDark = context != null && Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 16.0,
      color: isDark ? darkTextLight : lightPrimaryDark,
      fontWeight: FontWeight.normal,
      fontFamily: 'Roboto'
    );
  }
} 

class FontWidget{
   static double getNameSize(String text, double maxFont, double minFont) {
  if (text.length <= 60) return maxFont;
  if (text.length <= 65) return maxFont - 1;
  if (text.length <= 70) return maxFont - 2;
  if (text.length <= 75) return maxFont - 3;
  return minFont;
}

  static double getAddressSize(String text, double maxFont, double minFont) {
  if (text.length <= 55) return maxFont;
  if (text.length <= 65) return maxFont - 1;
  if (text.length <= 75) return maxFont - 2;
  if (text.length <= 85) return maxFont - 3;
  if (text.length <= 90) return maxFont - 4;
  return minFont;
}

  static double getCitySize(String text, double maxFont, double minFont) {
  if (text.length <= 60) return maxFont;
  if (text.length <= 70) return maxFont - 1;
  if (text.length <= 80) return maxFont - 2;
  return minFont;
}




  static double getLRSize(String text, double maxFont, double minFont) {
  if (text.length <= 15) return maxFont;
  if (text.length <= 20) return maxFont - 1;
  if (text.length <= 25) return maxFont - 2;
  return minFont;
}

  static double getPartyNameSize(String text, double maxFont, double minFont) {
  if (text.length <= 7) return maxFont;
  if (text.length <= 12) return maxFont - 1;
  if (text.length <= 17) return maxFont - 2;
  if (text.length <= 22) return maxFont - 3;
  return minFont;
}
  static double getProductDescriptSize(String text, double maxFont, double minFont) {
  if (text.length <= 40) return maxFont;
  if (text.length <= 45) return maxFont - 1;
  if (text.length <= 50) return maxFont - 2;
  if (text.length <= 55) return maxFont - 2;
  if (text.length <= 60) return maxFont - 2;
  return minFont;
}

  static double getHSNSize(String text, double maxFont, double minFont) {
  if (text.length <= 6) return maxFont;
  if (text.length <= 8) return maxFont - 1;
  if (text.length <= 10) return maxFont - 2;
  if (text.length <= 12) return maxFont - 3;
  if (text.length <= 14) return maxFont - 4;
  if (text.length > 14) return maxFont - 5;
  return minFont;
}

  static double getQtySize(String text, double maxFont, double minFont) {
  if (text.length <= 2) return maxFont;
  if (text.length <= 3) return maxFont - 1;
  if (text.length <= 4) return maxFont - 2;
  if (text.length <= 5) return maxFont - 3;
  return minFont;
}
  static double getRateSize(String text, double maxFont, double minFont) {
  if (text.length <= 6) return maxFont;
  if (text.length <= 7) return maxFont - 1;
  if (text.length <= 8) return maxFont - 2;
  if (text.length <= 9) return maxFont - 3;
  if (text.length <= 10) return maxFont - 4;
  return minFont;
}

  static double getAmountSize(String text, double maxFont, double minFont) {
  if (text.length <= 8) return maxFont;
  if (text.length <= 9) return maxFont - 1;
  if (text.length <= 10) return maxFont - 2;
  if (text.length <= 11) return maxFont - 3;
  if (text.length <= 12) return maxFont - 4;
  return minFont;
}

  static double getFooterSize(String text, double maxFont, double minFont) {
  if (text.length <= 9) return maxFont;
  if (text.length <= 10) return maxFont - 1;
  if (text.length <= 11) return maxFont - 2;
  if (text.length <= 12) return maxFont - 3;
  if (text.length <= 13) return maxFont - 4;
  return minFont;
}
}