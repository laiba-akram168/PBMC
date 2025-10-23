import 'package:flutter/material.dart';

class ResponsiveSize {
  static double baseWidth = 375.0; // Base width (iPhone 13 mini)
  static double baseHeight = 812.0; // Base height (iPhone 13 mini)

  /// Returns a width that scales with the screen size
  static double getWidth(BuildContext context, double size) {
    final screenWidth = MediaQuery.of(context).size.width;
    return size * (screenWidth / baseWidth);
  }

  /// Returns a height that scales with the screen size
  static double getHeight(BuildContext context, double size) {
    final screenHeight = MediaQuery.of(context).size.height;
    return size * (screenHeight / baseHeight);
  }

  /// Returns a size for text that scales with the screen size, with minimum and maximum constraints
  static double getFontSize(BuildContext context, double size) {
    final screenWidth = MediaQuery.of(context).size.width;
    final calculated = size * (screenWidth / baseWidth);
    // Constraining font size to avoid too small or too large text
    return calculated.clamp(size * 0.8, size * 1.5);
  }

  /// Returns a padding that scales with the screen size but has a minimum value
  static double getPadding(BuildContext context, double size) {
    final calculated = getWidth(context, size);
    // Ensuring minimum padding for small screens
    return calculated < 8.0 ? 8.0 : calculated;
  }

  /// Returns an icon size that scales appropriately across devices
  static double getIconSize(BuildContext context, double size) {
    final screenWidth = MediaQuery.of(context).size.width;
    final calculated = size * (screenWidth / baseWidth);
    // Constraining icon size for better visual consistency
    return calculated.clamp(size * 0.8, size * 1.3);
  }

  /// Returns a boolean indicating if the current device is a tablet
  static bool isTablet(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final diagonal =
        (size.width * size.width + size.height * size.height) * 0.5;
    return diagonal > 1100; // Common threshold for tablet detection
  }
}
