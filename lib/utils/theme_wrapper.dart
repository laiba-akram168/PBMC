import 'package:flutter/material.dart';
import '../constants/pbmc_theme.dart';

class PBMCThemeWrapper {
  final Color primary;
  final Color primaryDark;
  final Color accent;
  final Color pageBg;
  final Color bgTop;
  final Color bgBottom;

  PBMCThemeWrapper({
    required this.primary,
    required this.primaryDark,
    required this.accent,
    required this.pageBg,
    required this.bgTop,
    required this.bgBottom,
  });

  static PBMCThemeWrapper of(BuildContext context) {
    return PBMCThemeWrapper(
      primary: PBMCTheme.primaryColor,
      primaryDark: PBMCTheme.primaryDark,
      accent: PBMCTheme.accentColor,
      pageBg: PBMCTheme.scaffoldBackground,
      bgTop: PBMCTheme.scaffoldBackground,
      bgBottom: PBMCTheme.cardColor,
    );
  }
}
