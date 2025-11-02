import 'package:flutter/material.dart';

class PBMCTheme {
  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondaryColor, secondaryDark],
  );
  // Primary Colors
  static const Color primaryColor = Color(0xFF5E3A6E);
  static const Color primaryLight = Color(0xFF8B6B9A);
  static const Color primaryDark = Color(0xFF3A1C4A);

  // Secondary Colors
  static const Color secondaryColor = Color(0xFF9B7AAB);
  static const Color secondaryLight = Color(0xFFCDA8E0);
  static const Color secondaryDark = Color(0xFF6B4D7B);

  // Status Colors
  static const Color successColor = Color(0xFF34C759);
  static const Color errorColor = Color(0xFFFF3B30);
  static const Color warningColor = Color(0xFFFF9500);
  static const Color infoColor = Color(0xFF007AFF);
  static const Color onlineColor = Color(0xFF4CD964);

  // Neutral Colors
  static const Color accentColor = Color(0xFFFFF9F9);
  static const Color cardColor = Color(0xFF2C1B3A);
  static const Color scaffoldBackground = Color(0xFF1E1126);
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFFAEAEB2);
  static const Color textDisabled = Color(0xFF7D7D7D);
  static const Color dividerColor = Color(0xFF3D3D3D);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryColor, primaryDark],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.7],
    colors: [scaffoldBackground, cardColor],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2C1B3A), Color(0xFF3D284D)],
  );

  // Text Styles
  static const TextStyle displayLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    color: textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: textSecondary,
  );

  // Reusable Widgets
  static Widget background({
    required Widget child,
    bool withDecorations = true,
  }) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(gradient: backgroundGradient),
        ),

        if (withDecorations) ...[
          Positioned(
            top: -50,
            right: -50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.1),
              ),
              child: const SizedBox(width: 200, height: 200),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secondaryColor.withOpacity(0.1),
              ),
              child: const SizedBox(width: 300, height: 300),
            ),
          ),
        ],

        // Content
        child,
      ],
    );
  }

  static ThemeData get themeData {
    return ThemeData(
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: cardColor,
        background: scaffoldBackground,
        error: errorColor,
      ),
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: displayLarge,
        displayMedium: displayMedium,
        headlineMedium: headlineMedium,
        titleLarge: titleLarge,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static Widget buildBackground({
    required Widget child,
    bool withDecorations = true,
    bool withSafeArea = true,
  }) {
    return Stack(
      children: [
        // Base Gradient Background
        Container(decoration: BoxDecoration(gradient: backgroundGradient)),

        if (withDecorations) ...[
          Positioned(
            top: -50,
            right: -50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.1),
              ),
              child: const SizedBox(width: 200, height: 200),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secondaryColor.withOpacity(0.1),
              ),
              child: const SizedBox(width: 300, height: 300),
            ),
          ),
        ],

        // Content with optional SafeArea
        if (withSafeArea) SafeArea(child: child) else child,
      ],
    );
  }
}
