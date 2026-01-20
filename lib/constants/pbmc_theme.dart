import 'dart:ui';
import 'package:flutter/material.dart';

class PBMCTheme {
  static const LinearGradient secondaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [secondaryColor, secondaryDark],
  );

  // Primary Colors - Sage Green & Mint Theme
  static const Color primaryColor = Color(0xFF7CB8A5); // Sage green
  static const Color primaryLight = Color(0xFFA8D5C3); // Light mint
  static const Color primaryDark = Color(0xFF5A9B88); // Deep sage

  // Secondary Colors - Mint tones
  static const Color secondaryColor = Color(0xFF9DD4BE); // Mint
  static const Color secondaryLight = Color(0xFFD4EEDF); // Pale mint
  static const Color secondaryDark = Color(0xFF6FA889); // Dark mint

  // Status Colors
  static const Color successColor = Color(0xFF34C759);
  static const Color errorColor = Color(0xFFFF3B30);
  static const Color warningColor = Color(0xFFFF9500);
  static const Color infoColor = Color(0xFF007AFF);
  static const Color onlineColor = Color(0xFF4CD964);

  // Neutral Colors - Mint-inspired neutrals
  static const Color accentColor = Color(0xFFF8FCFA);
  static const Color cardColor = Color(0xFF3D5A4F);
  static const Color scaffoldBackground = Color(0xFF2C4A3E);
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFFBFDED0);
  static const Color textDisabled = Color(0xFF8FA89C);
  static const Color dividerColor = Color(0xFF567266);

  // Glassmorphism Colors
  static const Color glassColor = Color(0x33FFFFFF);
  static const Color glassBorder = Color(0x44FFFFFF);

  // Gradients - Sage & Mint themed
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryColor, primaryDark],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.7],
    colors: [scaffoldBackground, Color(0xFF3D5A4F)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3D5A4F), Color(0xFF4A6B5C)],
  );

  static const LinearGradient shineGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x44FFFFFF), Color(0x00FFFFFF)],
  );

  // Mother Side Theme - Mint & Sage Green 🌿
  // Fresh, calming, healing energy

  // Primary gradient - Mint cream background
  static const LinearGradient motherSideGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF0F9F4), Color(0xFFE1F5E8)],
  );

  // Alternative gradient for cards/sections
  static const LinearGradient motherCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF8FDF9), Color(0xFFF0F9F4)],
  );

  // Mother Side Color Palette
  static const Color motherPrimary = Color(0xFF7CB8A5); // Sage green
  static const Color motherSecondary = Color(0xFF5A9B88); // Deep sage
  static const Color motherAccent = Color(0xFFA8D5C3); // Light mint
  static const Color motherLight = Color(0xFFF0F9F4); // Mint cream
  static const Color motherDark = Color(0xFF2C4A3E); // Forest green

  // Text colors for Mother side
  static const Color motherTextPrimary = Color(0xFF2C4A3E); // Forest green
  static const Color motherTextSecondary = Color(0xFF5A9B88); // Deep sage
  static const Color motherTextLight = Color(0xFF7CB8A5); // Sage green light

  // Card colors for Mother side
  static const Color motherCardLight = Color.fromARGB(
    255,
    255,
    255,
    255,
  ); // White cards
  static const Color motherCardSoft = Color(0xFFF8FDF9); // Soft mint cards

  // Caretaker Side Theme - Soft Mint & Seafoam 💚
  // Professional, caring, supportive energy

  // Primary gradient - Soft mint cream background
  static const LinearGradient caretakerSideGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE8F5F1), Color(0xFFD1EDE5)],
  );

  // Alternative gradient for cards/sections
  static const LinearGradient caretakerCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF5FBFA), Color(0xFFE8F5F1)],
  );

  // Caretaker Side Color Palette
  static const Color caretakerPrimary = Color(0xFF6BB8A0); // Soft seafoam
  static const Color caretakerSecondary = Color(0xFF4A9B82); // Gentle sage
  static const Color caretakerAccent = Color(0xFF9CD4C3); // Light aqua mint
  static const Color caretakerLight = Color(0xFFE8F5F1); // Pale mint cream
  static const Color caretakerDark = Color(0xFF2D5A4A); // Deep sage

  // Text colors for Caretaker side
  static const Color caretakerTextPrimary = Color(0xFF2D5A4A); // Deep sage
  static const Color caretakerTextSecondary = Color(0xFF4A9B82); // Gentle sage
  static const Color caretakerTextLight = Color(0xFF6BB8A0); // Soft seafoam

  // Card colors for Caretaker side
  static const Color caretakerCardLight = Color(0xFFFFFFFF); // White cards
  static const Color caretakerCardSoft = Color(0xFFF5FBFA); // Soft mint cards
  static const Color caretakerCardDark = Color(0xFF4A9B82); // Gentle sage cards

  // Doctor Side Theme - Professional Forest & Sage 🩺
  // Medical, trustworthy, expert energy

  // Primary gradient - Light sage cream background
  static const LinearGradient doctorSideGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEDF7F3), Color(0xFFDBEFE5)],
  );

  // Alternative gradient for cards/sections
  static const LinearGradient doctorCardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF8FCF9), Color(0xFFEDF7F3)],
  );

  // Doctor Side Color Palette
  static const Color doctorPrimary = Color(
    0xFF5B9E83,
  ); // Professional forest sage
  static const Color doctorSecondary = Color(0xFF3F7A5F); // Deep forest
  static const Color doctorAccent = Color(0xFF8DC4AC); // Light sage mint
  static const Color doctorLight = Color(0xFFEDF7F3); // Pale sage cream
  static const Color doctorDark = Color(0xFF2A5744); // Rich forest

  // Text colors for Doctor side
  static const Color doctorTextPrimary = Color(0xFF2A5744); // Rich forest
  static const Color doctorTextSecondary = Color(0xFF3F7A5F); // Deep forest
  static const Color doctorTextLight = Color(
    0xFF5B9E83,
  ); // Professional forest sage

  // Card colors for Doctor side
  static const Color doctorCardLight = Color(0xFFFFFFFF); // White cards
  static const Color doctorCardSoft = Color(0xFFF8FCF9); // Soft sage cards
  static const Color doctorCardDark = Color(0xFF3F7A5F); // Deep forest cards

  // Text Styles
  static const TextStyle displayLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textPrimary,
    letterSpacing: -0.5,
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

  // Animation Durations
  static const Duration fastAnimation = Duration(milliseconds: 200);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 500);

  // Border Radius
  static BorderRadius smallRadius = BorderRadius.circular(12);
  static BorderRadius mediumRadius = BorderRadius.circular(16);
  static BorderRadius largeRadius = BorderRadius.circular(24);
  static BorderRadius xlRadius = BorderRadius.circular(32);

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

  // Dark Theme
  static ThemeData get darkThemeData {
    return ThemeData(
      brightness: Brightness.dark,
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

  // Light Theme
  static ThemeData get lightThemeData {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: Color(0xFFFFFFFF),
        background: Color(0xFFF5F5F5),
        error: errorColor,
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F5F5),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2A1E33),
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2A1E33),
          letterSpacing: -0.5,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Color(0xFF2A1E33),
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2A1E33),
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2A1E33),
        ),
        bodyLarge: TextStyle(fontSize: 16, color: Color(0xFF2A1E33)),
        bodyMedium: TextStyle(fontSize: 14, color: Color(0xFF666666)),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE0E0E0),
        thickness: 1,
        space: 1,
      ),
    );
  }

  // Enhanced Background with Image Support
  static Widget buildBackground({
    required Widget child,
    bool withDecorations = true,
    bool withSafeArea = true,
    bool useBackgroundImage = true,
    BuildContext? context,
  }) {
    // Determine if we're in dark mode
    final isDark = context != null
        ? Theme.of(context).brightness == Brightness.dark
        : true;

    final bgGradient = isDark
        ? backgroundGradient
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5F5F5), Color(0xFFFFFFFF)],
          );

    final overlayColor = isDark
        ? scaffoldBackground.withOpacity(0.7)
        : const Color(0xFFF5F5F5).withOpacity(0.5);

    return Stack(
      children: [
        // Background Image Layer (if enabled)
        if (useBackgroundImage && isDark)
          Positioned.fill(
            child: Image.asset(
              'android/app/src/main/res/drawable/background.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                // Fallback to gradient if image not found
                return Container(
                  decoration: BoxDecoration(gradient: bgGradient),
                );
              },
            ),
          )
        else
          // Fallback gradient background
          Positioned.fill(
            child: Container(decoration: BoxDecoration(gradient: bgGradient)),
          ),

        // Overlay for better readability
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [overlayColor, scaffoldBackground.withOpacity(0.85)],
              ),
            ),
          ),
        ),

        // Decorative Elements
        if (withDecorations) ...[
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    primaryColor.withOpacity(0.15),
                    primaryColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    secondaryColor.withOpacity(0.15),
                    secondaryColor.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ],

        // Content with optional SafeArea
        if (withSafeArea) SafeArea(child: child) else child,
      ],
    );
  }

  // Glassmorphism Card
  static Widget glassCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    BorderRadius? borderRadius,
    Color? backgroundColor,
    double blur = 10,
    BuildContext? context,
  }) {
    // Determine if we're in dark mode
    final isDark = context != null
        ? Theme.of(context).brightness == Brightness.dark
        : true;

    final cardBgColor =
        backgroundColor ?? (isDark ? glassColor : const Color(0x11000000));

    final borderColor = isDark ? glassBorder : const Color(0x22000000);

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: borderRadius ?? mediumRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding ?? const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: borderRadius ?? mediumRadius,
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : Colors.grey).withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  // Modern Card with Gradient
  static Widget modernCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    BorderRadius? borderRadius,
    Gradient? gradient,
    VoidCallback? onTap,
  }) {
    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: gradient ?? cardGradient,
        borderRadius: borderRadius ?? mediumRadius,
        border: Border.all(color: primaryLight.withOpacity(0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: primaryDark.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: primaryLight.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius ?? mediumRadius,
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: borderRadius ?? mediumRadius,
        child: card,
      );
    }
    return card;
  }

  // Animated Button
  static Widget animatedButton({
    required String text,
    required VoidCallback onPressed,
    bool isLoading = false,
    IconData? icon,
    Color? backgroundColor,
    Color? textColor,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
  }) {
    return AnimatedContainer(
      duration: normalAnimation,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: borderRadius ?? mediumRadius,
          child: Container(
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              gradient: backgroundColor != null
                  ? LinearGradient(colors: [backgroundColor, backgroundColor])
                  : primaryGradient,
              borderRadius: borderRadius ?? mediumRadius,
              boxShadow: [
                BoxShadow(
                  color: (backgroundColor ?? primaryColor).withOpacity(0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: textColor ?? Colors.white, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        text,
                        style: TextStyle(
                          color: textColor ?? Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // Shimmer Loading Effect
  static Widget shimmerLoading({required Widget child, bool isLoading = true}) {
    if (!isLoading) return child;

    return AnimatedContainer(duration: slowAnimation, child: child);
  }

  // Fade In Animation
  static Widget fadeIn({
    required Widget child,
    Duration? duration,
    Duration? delay,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration ?? normalAnimation,
      builder: (context, value, child) {
        return Opacity(opacity: value, child: child);
      },
      child: child,
    );
  }

  // Slide In Animation
  static Widget slideIn({
    required Widget child,
    Duration? duration,
    Offset begin = const Offset(0, 0.1),
  }) {
    return TweenAnimationBuilder<Offset>(
      tween: Tween(begin: begin, end: Offset.zero),
      duration: duration ?? normalAnimation,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(value.dx * 100, value.dy * 100),
          child: child,
        );
      },
      child: child,
    );
  }
}
