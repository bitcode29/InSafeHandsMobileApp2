import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';

/// Branded confirm dialog — matches logout / delete confirmation style.
class AppConfirmDialog {
  AppConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    IconData icon = Icons.help_outline_rounded,
    Color accent = AppColors.brandBlue,
    bool danger = false,
    /// Optional rich body; when set, used instead of [message].
    InlineSpan? messageSpan,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.brandBlue.withValues(alpha: 0.45),
      builder: (ctx) {
        final tone = danger ? AppColors.danger : accent;
        final bodyStyle = TextStyle(
          color: AppColors.brandBlack.withValues(alpha: 0.72),
          height: 1.4,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        );
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: danger
                    ? const [
                        Color(0xFFFFE8E8),
                        Color(0xFFFFF8F8),
                        Colors.white,
                      ]
                    : const [
                        AppColors.brandYellow,
                        Color(0xFFFFF8E8),
                        Colors.white,
                      ],
                stops: const [0, 0.32, 1],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandBlue.withValues(alpha: 0.22),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.95),
                      border: Border.all(
                        color: tone.withValues(alpha: 0.18),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: tone.withValues(alpha: 0.14),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(icon, size: 34, color: tone),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.sectionTitleStyle(
                      color: AppColors.brandBlack,
                    ).copyWith(fontWeight: FontWeight.w800, fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  if (messageSpan != null)
                    Text.rich(
                      messageSpan,
                      textAlign: TextAlign.center,
                      style: bodyStyle,
                    )
                  else
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: bodyStyle,
                    ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.brandBlue,
                            side: BorderSide(
                              color:
                                  AppColors.brandBlue.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            cancelLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tone,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            confirmLabel,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return result == true;
  }
}
