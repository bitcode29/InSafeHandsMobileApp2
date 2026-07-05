import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';

/// Dashboard / grid stat card.
class AppMetricCard extends StatelessWidget {
  const AppMetricCard({
    super.key,
    required this.icon,
    required this.label,
    this.count,
    this.onTap,
    this.iconStyle = AppMetricIconStyle.softSquare,
    this.layout = AppMetricCardLayout.stacked,
  });

  final IconData icon;
  final String label;
  final dynamic count;
  final VoidCallback? onTap;
  final AppMetricIconStyle iconStyle;
  final AppMetricCardLayout layout;

  @override
  Widget build(BuildContext context) {
    final card = SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.brandBlue.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: layout == AppMetricCardLayout.horizontal
            ? _HorizontalBody(
                icon: icon,
                label: label,
                count: count,
                iconStyle: iconStyle,
              )
            : _StackedBody(
                icon: icon,
                label: label,
                count: count,
                iconStyle: iconStyle,
              ),
      ),
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: card,
      ),
    );
  }
}

enum AppMetricCardLayout { stacked, horizontal }

enum AppMetricIconStyle { softSquare, yellowCircle }

class _StackedBody extends StatelessWidget {
  const _StackedBody({
    required this.icon,
    required this.label,
    required this.count,
    required this.iconStyle,
  });

  final IconData icon;
  final String label;
  final dynamic count;
  final AppMetricIconStyle iconStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: _IconBadge(icon: icon, style: iconStyle)),
        if (count != null) ...[
          const SizedBox(height: 10),
          Text(
            '$count',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlue,
              height: 1,
              letterSpacing: -0.5,
            ),
          ),
        ] else
          const Spacer(),
        const SizedBox(height: 8),
        _LabelBar(label: label),
      ],
    );
  }
}

class _HorizontalBody extends StatelessWidget {
  const _HorizontalBody({
    required this.icon,
    required this.label,
    required this.count,
    required this.iconStyle,
  });

  final IconData icon;
  final String label;
  final dynamic count;
  final AppMetricIconStyle iconStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _IconBadge(icon: icon, style: iconStyle),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                count == null ? '' : '$count',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brandBlue,
                  height: 1,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        _LabelBar(label: label),
      ],
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.style});

  final IconData icon;
  final AppMetricIconStyle style;

  @override
  Widget build(BuildContext context) {
    return switch (style) {
      AppMetricIconStyle.softSquare => Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.softYellow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.brandBlue, size: 24),
        ),
      AppMetricIconStyle.yellowCircle => Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: AppColors.brandYellow,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.brandBlack, size: 26),
        ),
    };
  }
}

class _LabelBar extends StatelessWidget {
  const _LabelBar({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.brandBlue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.captionStyle(color: AppColors.brandBlue).copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 11,
          height: 1.15,
        ),
      ),
    );
  }
}
