import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';

/// Floating branded snackbars (matches sign-in toast style).
class AppSnack {
  AppSnack._();

  /// Root messenger so toasts survive route changes after submit.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static void error(
    BuildContext context,
    String message, {
    String title = 'Something went wrong',
    Duration duration = const Duration(seconds: 3),
  }) {
    _show(
      context,
      title: title,
      message: message,
      duration: duration,
      icon: Icons.error_outline_rounded,
      gradient: const [
        Color(0xFFC62828),
        AppColors.danger,
        Color(0xFF8E0000),
      ],
      shadowColor: AppColors.danger.withValues(alpha: 0.35),
      borderColor: const Color(0xFFFFCDD2),
      iconBackground: Colors.white,
      iconColor: AppColors.danger,
      subtitleColor: const Color(0xFFFFEBEE),
    );
  }

  static void success(
    BuildContext context,
    String message, {
    String title = 'Success',
    Duration duration = const Duration(seconds: 3),
  }) {
    _show(
      context,
      title: title,
      message: message,
      duration: duration,
      icon: Icons.check_circle_outline_rounded,
      gradient: const [
        Color(0xFF1A5BB5),
        AppColors.brandBlue,
        Color(0xFF0F3A73),
      ],
      shadowColor: AppColors.brandBlue.withValues(alpha: 0.35),
      borderColor: AppColors.brandYellow.withValues(alpha: 0.55),
      iconBackground: AppColors.brandYellow.withValues(alpha: 0.95),
      iconColor: AppColors.brandBlue,
      subtitleColor: const Color(0xFFE8F0FF),
    );
  }

  static void _show(
    BuildContext context, {
    required String title,
    required String message,
    required Duration duration,
    required IconData icon,
    required List<Color> gradient,
    required Color shadowColor,
    required Color borderColor,
    required Color iconBackground,
    required Color iconColor,
    required Color subtitleColor,
  }) {
    final messenger =
        messengerKey.currentState ?? ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        duration: duration,
        content: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBackground,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      message,
                      style: TextStyle(
                        color: subtitleColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
