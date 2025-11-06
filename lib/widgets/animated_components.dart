import 'package:flutter/material.dart';
import 'package:pbmc/constants/pbmc_theme.dart';
import 'dart:ui';

/// Collection of reusable animated UI components
class AnimatedComponents {
  // Animated Stat Card
  static Widget statCard({
    required String title,
    required String value,
    required IconData icon,
    Color? color,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return PBMCTheme.fadeIn(
      child: PBMCTheme.modernCard(
        onTap: onTap,
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    (color ?? PBMCTheme.primaryColor).withOpacity(0.8),
                    (color ?? PBMCTheme.primaryColor).withOpacity(0.6),
                  ],
                ),
                borderRadius: PBMCTheme.smallRadius,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: PBMCTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: PBMCTheme.titleLarge.copyWith(
                      color: color ?? PBMCTheme.primaryLight,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: PBMCTheme.bodyMedium.copyWith(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: PBMCTheme.textSecondary,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // Animated Feature Card
  static Widget featureCard({
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
    bool isActive = false,
  }) {
    return PBMCTheme.fadeIn(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: PBMCTheme.mediumRadius,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: isActive
                  ? PBMCTheme.primaryGradient
                  : PBMCTheme.cardGradient,
              borderRadius: PBMCTheme.mediumRadius,
              border: Border.all(
                color: isActive
                    ? PBMCTheme.primaryLight
                    : PBMCTheme.primaryLight.withOpacity(0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: (color ?? PBMCTheme.primaryDark).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (color ?? PBMCTheme.primaryColor).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 32,
                    color: color ?? PBMCTheme.primaryLight,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: PBMCTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: PBMCTheme.bodyMedium,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Glassmorphic Input Field
  static Widget glassInputField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? prefixIcon,
    IconData? suffixIcon,
    VoidCallback? onSuffixTap,
    bool obscureText = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return PBMCTheme.glassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: maxLines,
        style: PBMCTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: PBMCTheme.bodyMedium,
          hintStyle: PBMCTheme.bodyMedium.copyWith(
            color: PBMCTheme.textDisabled,
          ),
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, color: PBMCTheme.primaryLight)
              : null,
          suffixIcon: suffixIcon != null
              ? IconButton(
                  icon: Icon(suffixIcon, color: PBMCTheme.primaryLight),
                  onPressed: onSuffixTap,
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        ),
      ),
    );
  }

  // Modern Action Button with Icon
  static Widget actionButton({
    required String text,
    required IconData icon,
    required VoidCallback onPressed,
    Color? color,
    bool isOutlined = false,
    bool isLoading = false,
  }) {
    return AnimatedContainer(
      duration: PBMCTheme.normalAnimation,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: PBMCTheme.mediumRadius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              gradient: isOutlined
                  ? null
                  : LinearGradient(
                      colors: [
                        color ?? PBMCTheme.primaryColor,
                        (color ?? PBMCTheme.primaryColor).withOpacity(0.8),
                      ],
                    ),
              borderRadius: PBMCTheme.mediumRadius,
              border: isOutlined
                  ? Border.all(
                      color: color ?? PBMCTheme.primaryColor,
                      width: 2,
                    )
                  : null,
              boxShadow: isOutlined
                  ? null
                  : [
                      BoxShadow(
                        color: (color ?? PBMCTheme.primaryColor).withOpacity(0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isLoading)
                  const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else ...[
                  Icon(
                    icon,
                    color: isOutlined
                        ? (color ?? PBMCTheme.primaryColor)
                        : Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    text,
                    style: TextStyle(
                      color: isOutlined
                          ? (color ?? PBMCTheme.primaryColor)
                          : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Animated List Tile
  static Widget animatedListTile({
    required String title,
    String? subtitle,
    required IconData leadingIcon,
    IconData? trailingIcon,
    required VoidCallback onTap,
    Color? iconColor,
    bool showBadge = false,
    String? badgeText,
  }) {
    return PBMCTheme.fadeIn(
      child: PBMCTheme.modernCard(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    (iconColor ?? PBMCTheme.primaryColor).withOpacity(0.8),
                    (iconColor ?? PBMCTheme.primaryColor).withOpacity(0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(leadingIcon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: PBMCTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: PBMCTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            if (showBadge && badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: PBMCTheme.errorColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Icon(
              trailingIcon ?? Icons.arrow_forward_ios,
              color: PBMCTheme.textSecondary,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // Modern Tab Button
  static Widget tabButton({
    required String text,
    required bool isActive,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return AnimatedContainer(
      duration: PBMCTheme.normalAnimation,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: PBMCTheme.mediumRadius,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: isActive ? PBMCTheme.primaryGradient : null,
              color: isActive ? null : PBMCTheme.cardColor.withOpacity(0.5),
              borderRadius: PBMCTheme.mediumRadius,
              border: Border.all(
                color: isActive
                    ? PBMCTheme.primaryLight
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: isActive
                        ? Colors.white
                        : PBMCTheme.textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  text,
                  style: TextStyle(
                    color: isActive
                        ? Colors.white
                        : PBMCTheme.textSecondary,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Progress Card
  static Widget progressCard({
    required String title,
    required double progress,
    String? subtitle,
    Color? progressColor,
  }) {
    return PBMCTheme.fadeIn(
      child: PBMCTheme.modernCard(
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: PBMCTheme.bodyLarge),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: PBMCTheme.titleLarge.copyWith(
                    color: progressColor ?? PBMCTheme.primaryLight,
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle, style: PBMCTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: PBMCTheme.cardColor,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progressColor ?? PBMCTheme.primaryColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Info Banner
  static Widget infoBanner({
    required String message,
    IconData? icon,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) {
    return PBMCTheme.glassCard(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              color: backgroundColor ?? PBMCTheme.infoColor,
              size: 24,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              message,
              style: PBMCTheme.bodyMedium.copyWith(
                color: PBMCTheme.textPrimary,
              ),
            ),
          ),
          if (onTap != null)
            IconButton(
              icon: const Icon(Icons.arrow_forward, size: 20),
              color: backgroundColor ?? PBMCTheme.infoColor,
              onPressed: onTap,
            ),
        ],
      ),
    );
  }

  // Skeleton Loading Card
  static Widget skeletonCard({
    double height = 100,
    EdgeInsetsGeometry? margin,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 0.7),
      duration: const Duration(milliseconds: 1000),
      builder: (context, value, child) {
        return Container(
          height: height,
          margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                PBMCTheme.cardColor.withOpacity(value),
                PBMCTheme.cardColor.withOpacity(1 - value),
                PBMCTheme.cardColor.withOpacity(value),
              ],
            ),
            borderRadius: PBMCTheme.mediumRadius,
          ),
        );
      },
    );
  }

  // Empty State Widget
  static Widget emptyState({
    required String title,
    required String message,
    IconData? icon,
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null)
              Icon(
                icon,
                size: 80,
                color: PBMCTheme.textSecondary.withOpacity(0.5),
              ),
            const SizedBox(height: 24),
            Text(
              title,
              style: PBMCTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: PBMCTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              PBMCTheme.animatedButton(
                text: actionText,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
