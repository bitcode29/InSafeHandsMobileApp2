import 'package:flutter/material.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/utils/notification_text.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'All';
  final _dateFormat = DateFormat('MM/dd/yy hh:mm a');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    await context.read<NotificationProvider>().load(user.id);
  }

  bool _isUnread(Map<String, dynamic> item) {
    final active = item['isActive'];
    return active == true || active?.toString().toLowerCase() == 'true';
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> items) {
    return switch (_filter) {
      'Read' => items.where((e) => !_isUnread(e)).toList(),
      'Unread' => items.where(_isUnread).toList(),
      _ => items,
    };
  }

  String _date(Map<String, dynamic> item) {
    final raw = item['date'] ?? item['readDate'] ?? item['start'];
    if (raw == null) return '';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFormat.format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationProvider>();
    final items = _filtered(notifications.items);

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(
              AppLayout.horizontalLeft,
              8,
              AppLayout.horizontalRight,
              8,
            ),
            child: Row(
              children: [
                const Spacer(),
                PopupMenuButton<String>(
                  initialValue: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'All', child: Text('All')),
                    PopupMenuItem(value: 'Unread', child: Text('Unread')),
                    PopupMenuItem(value: 'Read', child: Text('Read')),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brandBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _filter,
                          style: AppTypography.labelStyle(
                            color: Colors.white,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: notifications.loading
                ? const Center(child: CircularProgressIndicator())
                : notifications.error != null && items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                notifications.error!,
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyStyle(
                                  color: AppColors.brandBlue,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _load,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Text(
                              'No notifications',
                              style: AppTypography.bodyStyle(
                                color: AppColors.brandBlue,
                                weight: FontWeight.w600,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: AppColors.brandBlue,
                            onRefresh: _load,
                            child: ListView.builder(
                              padding: AppLayout.list,
                              itemCount: items.length,
                              itemBuilder: (context, index) {
                                final item = items[index];
                                final unread = _isUnread(item);
                                final title = NotificationText.titleOf(item);
                                final preview =
                                    NotificationText.previewOf(item);
                                final icon = NotificationText.iconOf(item);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: unread
                                        ? Colors.white
                                        : const Color(0xFFF3F3F3),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.brandBlue
                                          .withValues(alpha: 0.08),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: AppColors.softYellow,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          icon,
                                          color: AppColors.brandBlack,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              style: AppTypography.labelStyle(
                                                color: AppColors.brandBlack,
                                                weight: FontWeight.w800,
                                              ).copyWith(
                                                fontSize:
                                                    AppTypography.bodySmall,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              preview,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.bodyStyle(
                                                color: AppColors.brandBlack
                                                    .withValues(alpha: 0.8),
                                                weight: unread
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              _date(item),
                                              style: AppTypography.captionStyle(
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (unread)
                                        Container(
                                          width: 10,
                                          height: 10,
                                          margin: const EdgeInsets.only(top: 4),
                                          decoration: const BoxDecoration(
                                            color: Colors.red,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
