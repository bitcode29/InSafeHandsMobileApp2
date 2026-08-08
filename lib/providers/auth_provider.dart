import 'package:flutter/foundation.dart';
import 'package:insafehands/models/user.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    ApiService? apiService,
    StorageService? storageService,
    NotificationProvider? notificationProvider,
    RoleAccessProvider? roleAccessProvider,
  })  : _api = apiService ?? ApiService(),
        _storage = storageService ?? StorageService(),
        _notifications = notificationProvider,
        _roleAccess = roleAccessProvider;

  final ApiService _api;
  final StorageService _storage;
  NotificationProvider? _notifications;
  RoleAccessProvider? _roleAccess;

  void attachNotifications(NotificationProvider notifications) {
    _notifications = notifications;
  }

  void attachRoleAccess(RoleAccessProvider roleAccess) {
    _roleAccess = roleAccess;
  }

  User? _user;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> bootstrap() async {
    _user = await _storage.getUser();
    _initialized = true;
    notifyListeners();
    final userId = _user?.id ?? 0;
    if (userId > 0) {
      await _roleAccess?.loadForUser(userId);
    }
  }

  Future<bool> login(String userName) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.login(userName);
      if (result.isSuccess && result.data != null) {
        _user = result.data;
        await _storage.saveUser(result.data!);
        await _notifications?.load(result.data!.id);
        await _roleAccess?.loadForUser(result.data!.id, force: true);
        _loading = false;
        notifyListeners();
        return true;
      }
      _error = result.message ?? 'Login failed';
    } catch (e) {
      _error = 'Unable to reach server. Please try again.';
      if (kDebugMode) {
        debugPrint('Login error: $e');
      }
    }

    _loading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _user = null;
    _notifications?.clear();
    _roleAccess?.clear();
    await _storage.clear();
    notifyListeners();
  }

  Future<bool> updateProfile(User updated) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.saveProfile(updated);
      if (result.isSuccess) {
        _user = result.data ?? updated;
        await _storage.saveUser(_user!);
        _loading = false;
        notifyListeners();
        return true;
      }
      _error = result.message ?? 'Unable to save profile';
    } catch (e) {
      _error = 'Unable to save profile. Please try again.';
      if (kDebugMode) {
        debugPrint('Profile save error: $e');
      }
    }

    _loading = false;
    notifyListeners();
    return false;
  }

  void setUser(User user) {
    _user = user;
    notifyListeners();
  }
}
