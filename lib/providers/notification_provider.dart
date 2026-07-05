import 'package:flutter/foundation.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/notification_text.dart';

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

  int get unreadCount => _items.where((item) {
        final active = item['isActive'];
        return active == true || active?.toString().toLowerCase() == 'true';
      }).length;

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

  void clear() {
    _items = [];
    _error = null;
    notifyListeners();
  }
}
