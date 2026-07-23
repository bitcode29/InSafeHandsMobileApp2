import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_layout.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/utils/notification_text.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'All';
  bool _selectionMode = false;
  final Set<int> _selectedIds = {};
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

  void _enterSelection([int? id]) {
    setState(() {
      _selectionMode = true;
      if (id != null && id > 0) _selectedIds.add(id);
    });
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  List<int> _visibleIds(List<Map<String, dynamic>> items) {
    return items
        .map((e) => ProjectUsers.asInt(e['id']))
        .where((id) => id > 0)
        .toList();
  }

  void _selectAllVisible(List<Map<String, dynamic>> items) {
    setState(() {
      _selectionMode = true;
      _selectedIds
        ..clear()
        ..addAll(_visibleIds(items));
    });
  }

  void _deselectAll() {
    setState(_selectedIds.clear);
  }

  Future<void> _confirmDelete(List<int> ids, {String? title}) async {
    if (ids.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title ?? 'Are you sure?'),
        content: Text(
          ids.length == 1
              ? 'This notification will be permanently deleted.'
              : '${ids.length} notifications will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Yes, delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final error =
        await context.read<NotificationProvider>().deleteByIds(ids);
    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.danger),
      );
      return;
    }

    _exitSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ids.length == 1
              ? 'Notification deleted'
              : '${ids.length} notifications deleted',
        ),
        backgroundColor: AppColors.brandBlue,
      ),
    );
  }

  Future<void> _deleteAllVisible(List<Map<String, dynamic>> items) async {
    final ids = _visibleIds(items);
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No notifications to delete')),
      );
      return;
    }
    await _confirmDelete(ids, title: 'Delete all notifications?');
  }

  void _openDetail(Map<String, dynamic> item) {
    context.push('/home/notifications/detail', extra: item);
  }

  Widget _menuRow({
    required String label,
    required bool selected,
    IconData? icon,
    Color? iconColor,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          child: icon != null
              ? Icon(icon, size: 18, color: iconColor ?? AppColors.brandBlue)
              : selected
                  ? const Icon(Icons.check, size: 18, color: AppColors.brandBlue)
                  : null,
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: iconColor ?? AppColors.brandBlack,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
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
                if (_selectionMode) ...[
                  FilledButton.icon(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => _confirmDelete(_selectedIds.toList()),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColors.danger.withValues(alpha: 0.4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 36),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text('(${_selectedIds.length})'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Cancel selection',
                    onPressed: _exitSelection,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade600,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(36, 36),
                    ),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      final ids = _visibleIds(items);
                      final allSelected = ids.isNotEmpty &&
                          ids.every(_selectedIds.contains);
                      if (allSelected) {
                        _deselectAll();
                      } else {
                        _selectAllVisible(items);
                      }
                    },
                    child: Text(
                      items.isNotEmpty &&
                              _visibleIds(items)
                                  .every(_selectedIds.contains)
                          ? 'Deselect all'
                          : 'Select all',
                    ),
                  ),
                  const Spacer(),
                ] else ...[
                  const Spacer(),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'Delete') {
                        _enterSelection();
                        return;
                      }
                      if (value == 'DeleteAll') {
                        _deleteAllVisible(items);
                        return;
                      }
                      setState(() => _filter = value);
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'All',
                        child: _menuRow(
                          label: 'All',
                          selected: _filter == 'All',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'Unread',
                        child: _menuRow(
                          label: 'Unread',
                          selected: _filter == 'Unread',
                        ),
                      ),
                      PopupMenuItem(
                        value: 'Read',
                        child: _menuRow(
                          label: 'Read',
                          selected: _filter == 'Read',
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'Delete',
                        child: _menuRow(
                          label: 'Delete',
                          selected: false,
                          icon: Icons.checklist_outlined,
                          iconColor: AppColors.brandBlue,
                        ),
                      ),
                      PopupMenuItem(
                        value: 'DeleteAll',
                        child: _menuRow(
                          label: 'Delete All',
                          selected: false,
                          icon: Icons.delete_forever_outlined,
                          iconColor: AppColors.danger,
                        ),
                      ),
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
                                final id = ProjectUsers.asInt(item['id']);
                                final unread = _isUnread(item);
                                final title = NotificationText.titleOf(item);
                                final preview =
                                    NotificationText.previewOf(item);
                                final icon = NotificationText.iconOf(item);
                                final selected = _selectedIds.contains(id);

                                return Dismissible(
                                  key: ValueKey('notification_$id'),
                                  direction: _selectionMode
                                      ? DismissDirection.none
                                      : DismissDirection.endToStart,
                                  confirmDismiss: (_) async {
                                    await _confirmDelete([id]);
                                    return false;
                                  },
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.only(right: 20),
                                    decoration: BoxDecoration(
                                      color: AppColors.danger,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.white,
                                    ),
                                  ),
                                  child: InkWell(
                                    onTap: () {
                                      if (_selectionMode) {
                                        if (id > 0) _toggleSelected(id);
                                        return;
                                      }
                                      _openDetail(item);
                                    },
                                    onLongPress: () {
                                      if (id > 0) _enterSelection(id);
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: unread
                                            ? Colors.white
                                            : const Color(0xFFF3F3F3),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.brandBlue
                                              : AppColors.brandBlue
                                                  .withValues(alpha: 0.08),
                                          width: selected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (_selectionMode) ...[
                                            Checkbox(
                                              value: selected,
                                              onChanged: id <= 0
                                                  ? null
                                                  : (_) => _toggleSelected(id),
                                            ),
                                            const SizedBox(width: 4),
                                          ],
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
                                                  style:
                                                      AppTypography.labelStyle(
                                                    color:
                                                        AppColors.brandBlack,
                                                    weight: FontWeight.w800,
                                                  ).copyWith(
                                                    fontSize: AppTypography
                                                        .bodySmall,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  preview,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      AppTypography.bodyStyle(
                                                    color: AppColors.brandBlack
                                                        .withValues(
                                                            alpha: 0.8),
                                                    weight: unread
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  _date(item),
                                                  style: AppTypography
                                                      .captionStyle(
                                                    color:
                                                        Colors.grey.shade600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!_selectionMode)
                                            IconButton(
                                              tooltip: 'Delete',
                                              onPressed: id <= 0
                                                  ? null
                                                  : () => _confirmDelete([id]),
                                              icon: Icon(
                                                Icons.delete_outline,
                                                color: Colors.grey.shade700,
                                              ),
                                            )
                                          else if (unread)
                                            Container(
                                              width: 10,
                                              height: 10,
                                              margin: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          if (!_selectionMode && unread)
                                            Container(
                                              width: 10,
                                              height: 10,
                                              margin: const EdgeInsets.only(
                                                top: 8,
                                                left: 2,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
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
