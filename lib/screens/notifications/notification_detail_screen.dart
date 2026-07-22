import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/utils/notification_text.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Full notification message — mirrors MobileWeb notification detail.
class NotificationDetailScreen extends StatefulWidget {
  const NotificationDetailScreen({
    super.key,
    required this.item,
  });

  final Map<String, dynamic> item;

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  final _dateFormat = DateFormat('MM/dd/yyyy hh:mm:ss a');
  late Map<String, dynamic> _item;

  @override
  void initState() {
    super.initState();
    _item = NotificationText.normalize(widget.item);
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  Future<void> _markRead() async {
    await context.read<NotificationProvider>().markAsRead(_item);
    if (!mounted) return;
    setState(() {
      _item = Map<String, dynamic>.from(_item)..['isActive'] = false;
    });
  }

  String _dateLabel() {
    final raw = _item['date'] ?? _item['readDate'] ?? _item['start'];
    if (raw == null) return '';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFormat.format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final title = NotificationText.titleOf(_item);
    final sms = NotificationText.smsTextOf(_item);
    final detail = NotificationText.detailTextOf(_item);
    final icon = NotificationText.iconOf(_item);
    final hasSms = sms != null && sms.trim().isNotEmpty;
    final showBody = detail != 'No content available' &&
        (!hasSms || detail.trim() != sms.trim());

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: 'Notification Detail',
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home/notifications');
              }
            },
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.brandBlue.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.softYellow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.brandBlack),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.labelStyle(
                          color: AppColors.brandBlack,
                          weight: FontWeight.w800,
                        ).copyWith(fontSize: AppTypography.bodySmall),
                      ),
                      if (_dateLabel().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          _dateLabel(),
                          style: AppTypography.captionStyle(
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (hasSms)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.brandBlue.withValues(alpha: 0.08),
                ),
              ),
              child: Text(
                sms,
                style: AppTypography.bodyStyle(
                  color: AppColors.brandBlack,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          if (showBody) ...[
            if (hasSms) const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.brandBlue.withValues(alpha: 0.08),
                ),
              ),
              child: Text(
                detail,
                style: AppTypography.bodyStyle(
                  color: AppColors.brandBlack.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
          if (!hasSms && !showBody) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.softYellow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'No content available',
                style: AppTypography.bodyStyle(
                  color: AppColors.brandBlue,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
