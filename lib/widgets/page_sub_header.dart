import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';

/// Secondary yellow header under the shell AppBar (create / edit / view / detail).
/// Thin blue line separates main title from this subtitle row.
class PageSubHeader extends StatelessWidget {
  const PageSubHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.detail,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final String? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
      decoration: const BoxDecoration(
        color: AppColors.brandYellow,
        border: Border(
          top: BorderSide(color: AppColors.brandBlue, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.brandBlue,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.subHeaderStyle(
                    color: AppColors.brandBlue,
                  ),
                ),
                if (detail != null && detail!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: AppTypography.captionStyle(
                      color: AppColors.brandBlue.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
