import 'package:flutter/foundation.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/notification_text.dart';
import 'package:insafehands/utils/project_users.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider({ApiService? apiService})
      : _api = apiService ?? ApiService();

  final ApiService _api;

  List<Map<String, dynamic>> _items = [];
  bool _loading = false;
  String? _error;

  List<Map<String, dynamic>> get items => _items;
  bool get loading => _loading;
  String? get error => _error;

  int get unreadCount => _items.where(_isUnread).length;

  static bool _isUnread(Map<String, dynamic> item) {
    final active = item['isActive'];
    return active == true || active?.toString().toLowerCase() == 'true';
  }

  Future<void> load(int userId) async {
    if (userId <= 0) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.getNotifications(userId);
      _items = (result.data ?? [])
          .map(NotificationText.normalize)
          .toList(growable: false);
      if (kDebugMode && _items.isNotEmpty) {
        final sample = _items.first;
        debugPrint(
          'Notification sample keys=${sample.keys.toList()} '
          'smsText=${sample['smsText']?.toString().length} '
          'templateBody=${sample['templateBody']?.toString().length}',
        );
      }
      if (!result.isSuccess && _items.isEmpty) {
        _error = result.message ?? 'Unable to load notifications';
      }
    } catch (e) {
      _error = 'Unable to load notifications';
      if (kDebugMode) debugPrint('Notifications error: $e');
    }

    _loading = false;
    notifyListeners();
  }

  Future<bool> markAsRead(Map<String, dynamic> item) async {
    final id = ProjectUsers.asInt(item['id']);
    if (id <= 0 || !_isUnread(item)) return true;

    final payload = Map<String, dynamic>.from(item)..['isActive'] = false;
    try {
      final result = await _api.updateNotification(payload);
      if (!result.isSuccess) return false;

      _items = _items
          .map((e) {
            if (ProjectUsers.asInt(e['id']) != id) return e;
            return Map<String, dynamic>.from(e)..['isActive'] = false;
          })
          .toList(growable: false);
      notifyListeners();
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('Mark read error: $e');
      return false;
    }
  }

  Future<String?> deleteByIds(List<int> ids) async {
    final requestIds = ids.where((id) => id > 0).toSet().toList();
    if (requestIds.isEmpty) return 'No notifications selected';

    try {
      final result = await _api.deleteNotifications(requestIds);
      if (!result.isSuccess) {
        return result.message ?? 'Unable to delete notifications';
      }

      final remove = requestIds.toSet();
      _items = _items
          .where((e) => !remove.contains(ProjectUsers.asInt(e['id'])))
          .toList(growable: false);
      notifyListeners();
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('Delete notifications error: $e');
      return 'Unable to delete notifications';
    }
  }

  void clear() {
    _items = [];
    _error = null;
    notifyListeners();
  }
}
