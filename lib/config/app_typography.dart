import 'package:flutter/material.dart';

/// Screen-aware typography. Base design width is 390 (common phone).
class AppTypography {
  AppTypography._();

  static const double _designWidth = 390;

  /// Scale factor from screen width (clamped for tablets/small phones).
  static double scaleOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return (width / _designWidth).clamp(0.92, 1.18);
  }

  static TextScaler scalerOf(BuildContext context) {
    return TextScaler.linear(scaleOf(context));
  }

  /// Scaled font size in logical pixels.
  static double sp(BuildContext context, double size) {
    return size * scaleOf(context);
  }

  // —— Semantic sizes (unscaled; TextScaler applies globally) ——

  static const double display = 26;
  static const double pageTitle = 22;
  static const double subHeader = 15;
  static const double sectionTitle = 18;
  static const double cardTitle = 17;
  static const double body = 15;
  static const double bodySmall = 14;
  static const double label = 13;
  static const double caption = 12;
  static const double tab = 15;
  static const double button = 16;
  static const double navLabel = 12;
  static const double iconLabel = 12;
  static const double status = 14;
  static const double badge = 12;

  static TextStyle pageTitleStyle({Color? color}) => TextStyle(
        fontSize: pageTitle,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.2,
        letterSpacing: -0.2,
      );

  /// Secondary header under the shell title (create / edit / detail).
  static TextStyle subHeaderStyle({Color? color}) => TextStyle(
        fontSize: subHeader,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.25,
      );

  static TextStyle sectionTitleStyle({Color? color}) => TextStyle(
        fontSize: sectionTitle,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.25,
      );

  static TextStyle cardTitleStyle({Color? color}) => TextStyle(
        fontSize: cardTitle,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.25,
      );

  static TextStyle bodyStyle({Color? color, FontWeight? weight}) => TextStyle(
        fontSize: body,
        fontWeight: weight ?? FontWeight.w500,
        color: color,
        height: 1.35,
      );

  static TextStyle labelStyle({Color? color, FontWeight? weight}) => TextStyle(
        fontSize: label,
        fontWeight: weight ?? FontWeight.w600,
        color: color,
        height: 1.3,
      );

  static TextStyle captionStyle({Color? color}) => TextStyle(
        fontSize: caption,
        fontWeight: FontWeight.w600,
        color: color,
        height: 1.25,
      );

  static TextStyle tabStyle({Color? color, bool selected = false}) => TextStyle(
        fontSize: tab,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: color,
        height: 1.2,
      );

  static TextStyle buttonStyle({Color? color}) => TextStyle(
        fontSize: button,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.2,
      );

  static TextStyle iconLabelStyle({Color? color, bool selected = false}) =>
      TextStyle(
        fontSize: iconLabel,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
        color: color,
        height: 1.15,
        decoration: TextDecoration.none,
      );
}
