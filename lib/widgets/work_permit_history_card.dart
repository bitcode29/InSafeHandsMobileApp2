import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/work_permit_phase_progress.dart';

/// Work-permit submission history card — layout aligned with MobileWeb list.
class WorkPermitHistoryCard extends StatelessWidget {
  const WorkPermitHistoryCard({
    super.key,
    required this.item,
    required this.actionLabel,
    this.onAction,
    this.onDelete,
  });

  final Map<String, dynamic> item;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final id = item['id']?.toString() ?? '-';
    final date = WorkPermitHistory.dateLabel(item);
    final phase = WorkPermitHistory.phaseNo(item);
    final location = WorkPermitHistory.displayName(item['location']);
    final areaIncharge = WorkPermitHistory.displayName(item['siName']);
    final ehsIncharge = WorkPermitHistory.displayName(item['ehsInchargeName']);
    final initiatedBy = WorkPermitHistory.displayName(item['seName']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  WorkPermitHistory.permitTitle(item),
                  style: AppTypography.cardTitleStyle(
                    color: AppColors.brandBlue,
                  ),
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                    size: 22,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '#$id',
                style: AppTypography.labelStyle(
                  color: Colors.grey.shade600,
                  weight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brandBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.brandBlue.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      date,
                      style: AppTypography.captionStyle(
                        color: AppColors.brandBlue,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _detailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Location',
                      value: location,
                    ),
                    _detailRow(
                      icon: Icons.person_outline,
                      label: 'Initiated for Area Incharge',
                      value: areaIncharge,
                    ),
                    _detailRow(
                      icon: Icons.person_outline,
                      label: 'Initiated for Ehs Incharge',
                      value: ehsIncharge,
                    ),
                    _detailRow(
                      icon: Icons.verified_user_outlined,
                      label: 'Initiated By',
                      value: initiatedBy,
                      isLast: true,
                    ),
                  ],
                ),
              ),
              if (phase > 0) ...[
                const SizedBox(width: 8),
                WorkPermitPhaseProgress(item: item),
              ],
            ],
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            Material(
              color: _actionColor(actionLabel!),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  child: _actionLabel(actionLabel!),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _actionColor(String label) {
    switch (label) {
      case 'Pending For Approval':
      case 'Pending For Closure':
      case 'Closure Submitted for Approval':
        return const Color(0xFFFFC107); // web btn-warning
      case 'Rejected':
        return AppColors.danger;
      case 'Closure is approved':
        return const Color(0xFF2E7D32);
      case 'Edit':
        return AppColors.brandBlue;
      case 'View':
        return const Color(0xFF2E7D32);
      default:
        return AppColors.brandBlue;
    }
  }

  Color _actionForeground(String label) {
    switch (label) {
      case 'Pending For Approval':
      case 'Pending For Closure':
      case 'Closure Submitted for Approval':
        return AppColors.brandBlack;
      default:
        return Colors.white;
    }
  }

  IconData _actionIcon(String label) {
    switch (label) {
      case 'Edit':
        return Icons.edit_outlined;
      case 'Pending For Approval':
      case 'Pending For Closure':
      case 'Closure Submitted for Approval':
        return Icons.hourglass_top_rounded;
      case 'Rejected':
        return Icons.cancel_outlined;
      case 'Closure is approved':
        return Icons.check_circle_outline;
      default:
        return Icons.visibility_outlined;
    }
  }

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.captionStyle(
                    color: Colors.grey.shade600,
                  ),
                ),
                Text(
                  value,
                  style: AppTypography.labelStyle(
                    color: AppColors.brandBlack,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionLabel(String label) {
    final fg = _actionForeground(label);
    return Row(
      children: [
        const SizedBox(
          width: 20,
          child: Icon(Icons.chevron_right, size: 20, color: Colors.transparent),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_actionIcon(label), size: 18, color: fg),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelStyle(
                    color: fg,
                    weight: FontWeight.w800,
                  ).copyWith(fontSize: AppTypography.status),
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right, size: 20, color: fg),
      ],
    );
  }
}
