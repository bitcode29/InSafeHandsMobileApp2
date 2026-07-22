import 'package:flutter/material.dart';
import 'package:insafehands/config/app_typography.dart';

/// Brand colors from Auth0App (InSafeHands RN app).
class AppColors {
  AppColors._();

  /// Primary yellow — screens, headers, buttons (#fee236)
  static const Color brandYellow = Color(0xFFFEE236);

  /// Hover / pressed yellow (#ffde00)
  static const Color brandYellowHover = Color(0xFFFFDE00);

  /// Soft yellow for metric tiles
  static const Color softYellow = Color(0xFFFFF4B8);

  /// Accent lime text (#E1F000)
  static const Color accentLime = Color(0xFFE1F000);

  /// Brand blue — titles, icons, accents (#18509d)
  static const Color brandBlue = Color(0xFF18509D);

  /// Login card background (#e9e9e9)
  static const Color cardGray = Color(0xFFE9E9E9);

  /// Input field fill (#fef8cc)
  static const Color inputFill = Color(0xFFFEF8CC);

  /// Cream content background
  static const Color cream = Color(0xFFFFF8E8);

  static const Color brandBlack = Color(0xFF000000);
  static const Color surface = Color(0xFFFFF8E8);
  static const Color danger = Color(0xFFFF0000);
  static const Color linkBlue = Color(0xFF2BA1F3);
}

/// Shared borders for dropdowns and bottom-sheet select fields.
class AppFieldDecorations {
  AppFieldDecorations._();

  static const double fieldRadius = 12;

  static OutlineInputBorder outlineBorder({
    Color? color,
    double width = 1.5,
  }) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: BorderSide(
          color: color ?? AppColors.brandBlue,
          width: width,
        ),
      );

  static InputDecoration dropdown({String? hintText}) => InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: AppColors.inputFill,
        border: outlineBorder(),
        enabledBorder: outlineBorder(),
        focusedBorder: outlineBorder(width: 2),
        disabledBorder: outlineBorder(color: Colors.grey.shade400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  static BoxDecoration selectBox({bool enabled = true}) => BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(fieldRadius),
        border: Border.all(
          color: enabled ? AppColors.brandBlue : Colors.grey.shade400,
          width: 1.5,
        ),
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandYellow,
      primary: AppColors.brandBlue,
      secondary: AppColors.brandYellow,
      surface: Colors.white,
      brightness: Brightness.light,
    );

    final textTheme = TextTheme(
      displayLarge: AppTypography.pageTitleStyle(color: AppColors.brandBlack)
          .copyWith(fontSize: AppTypography.display),
      headlineMedium: AppTypography.pageTitleStyle(color: AppColors.brandBlack),
      titleLarge: AppTypography.sectionTitleStyle(color: AppColors.brandBlack),
      titleMedium: AppTypography.cardTitleStyle(color: AppColors.brandBlack),
      bodyLarge: AppTypography.bodyStyle(color: AppColors.brandBlack),
      bodyMedium: AppTypography.bodyStyle(
        color: AppColors.brandBlack,
        weight: FontWeight.w500,
      ).copyWith(fontSize: AppTypography.bodySmall),
      bodySmall: AppTypography.captionStyle(color: AppColors.brandBlack),
      labelLarge: AppTypography.buttonStyle(color: AppColors.brandBlack),
      labelMedium: AppTypography.labelStyle(color: AppColors.brandBlack),
      labelSmall: AppTypography.captionStyle(color: AppColors.brandBlack),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.brandYellow,
        foregroundColor: AppColors.brandBlack,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.brandBlack, size: 26),
        titleTextStyle: AppTypography.pageTitleStyle(
          color: AppColors.brandBlack,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.brandYellow,
        foregroundColor: AppColors.brandBlack,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandYellow,
          foregroundColor: AppColors.brandBlack,
          disabledBackgroundColor: AppColors.brandYellow.withValues(alpha: 0.7),
          minimumSize: const Size(double.infinity, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: AppTypography.buttonStyle(color: AppColors.brandBlack),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputFill,
        hintStyle: AppTypography.bodyStyle(color: Colors.grey.shade600),
        labelStyle: AppTypography.labelStyle(color: AppColors.brandBlack),
        border: AppFieldDecorations.outlineBorder(),
        enabledBorder: AppFieldDecorations.outlineBorder(),
        focusedBorder: AppFieldDecorations.outlineBorder(width: 2),
        disabledBorder: AppFieldDecorations.outlineBorder(
          color: Colors.grey.shade400,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: AppTypography.tabStyle(selected: true),
        unselectedLabelStyle: AppTypography.tabStyle(),
        labelColor: AppColors.brandBlack,
        unselectedLabelColor: Colors.grey.shade600,
        indicatorColor: AppColors.brandYellow,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Colors.white,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: AppTypography.bodyStyle(
          color: AppColors.brandBlue,
          weight: FontWeight.w600,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.brandYellow,
        selectedItemColor: AppColors.brandBlue,
        unselectedItemColor: AppColors.brandBlue,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: const TextStyle(
          color: AppColors.brandBlack,
          fontWeight: FontWeight.w800,
          fontSize: AppTypography.navLabel,
        ),
        unselectedLabelStyle: const TextStyle(
          color: AppColors.brandBlack,
          fontWeight: FontWeight.w700,
          fontSize: AppTypography.navLabel,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brandBlue,
      ),
    );
  }
}

/// Maps module labels to modern outlined icons.
IconData moduleIconFor(String label) {
  final key = label.toLowerCase().replaceAll(RegExp(r'[\s_\-]'), '');
  if (key.contains('safety') || key.contains('improvement')) {
    return Icons.health_and_safety_outlined;
  }
  if (key.contains('inspection') || key.contains('observe')) {
    return Icons.visibility_outlined;
  }
  if (key.contains('workpermit') || key.contains('permit')) {
    return Icons.assignment_outlined;
  }
  if (key.contains('nearmiss') || key.contains('incident')) {
    return Icons.car_crash_outlined;
  }
  if (key.contains('redyellow') || key.contains('card')) {
    return Icons.style_outlined;
  }
  if (key.contains('toolbox') || key.contains('tbt')) {
    return Icons.handyman_outlined;
  }
  if (key.contains('suggestion')) {
    return Icons.lightbulb_outline_rounded;
  }
  if (key.contains('walk') || key.contains('talk')) {
    return Icons.record_voice_over_outlined;
  }
  if (key.contains('field') || key.contains('service') || key.contains('fse')) {
    return Icons.support_agent_outlined;
  }
  if (key.contains('dashboard') || key.contains('home') || key.contains('summary')) {
    return Icons.grid_view_rounded;
  }
  return Icons.insights_outlined;
}
