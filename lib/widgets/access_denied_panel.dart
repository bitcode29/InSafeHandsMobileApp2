import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';

/// Inline Access Denied card — matches MobileWeb unauthorized placeholder.
class AccessDeniedPanel extends StatelessWidget {
  const AccessDeniedPanel({
    super.key,
    required this.accessTitle,
    this.categoryHint,
    this.showBack = true,
    this.onBack,
  });

  /// e.g. `Suggestion View`
  final String accessTitle;
  final String? categoryHint;
  final bool showBack;
  final VoidCallback? onBack;

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/home/checklist');
  }

  @override
  Widget build(BuildContext context) {
    final under = (categoryHint == null || categoryHint!.trim().isEmpty)
        ? 'your role'
        : '${categoryHint!.trim()} for your role';

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showBack)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _handleBack(context),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brandBlue,
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                ),
              ),
            ),
          Expanded(
            child: Align(
              alignment: Alignment.center,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 420),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.brandBlue.withValues(alpha: 0.08),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandBlue.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.softYellow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          size: 36,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'You are not authorized to view $accessTitle',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppColors.brandBlack,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: AppColors.brandBlue.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w500,
                          ),
                          children: [
                            const TextSpan(text: 'Ask your admin to enable '),
                            TextSpan(
                              text: accessTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandBlack,
                              ),
                            ),
                            const TextSpan(text: ' (or Create/Edit) under '),
                            TextSpan(text: under),
                            const TextSpan(text: '.'),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
