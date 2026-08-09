import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/models/user.dart';
import 'package:insafehands/providers/notification_provider.dart';
import 'package:insafehands/providers/role_access_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/services/microsoft_auth_service.dart';
import 'package:insafehands/services/storage_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    ApiService? apiService,
    StorageService? storageService,
    NotificationProvider? notificationProvider,
    RoleAccessProvider? roleAccessProvider,
    MicrosoftAuthService? microsoftAuthService,
  })  : _api = apiService ?? ApiService(),
        _storage = storageService ?? StorageService(),
        _notifications = notificationProvider,
        _roleAccess = roleAccessProvider,
        _microsoftAuth = microsoftAuthService;

  final ApiService _api;
  final StorageService _storage;
  NotificationProvider? _notifications;
  RoleAccessProvider? _roleAccess;
  MicrosoftAuthService? _microsoftAuth;

  void attachNotifications(NotificationProvider notifications) {
    _notifications = notifications;
  }

  void attachRoleAccess(RoleAccessProvider roleAccess) {
    _roleAccess = roleAccess;
  }

  void attachMicrosoftAuth(MicrosoftAuthService service) {
    _microsoftAuth = service;
  }

  User? _user;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  /// Microsoft OAuth completed; waiting for "Enter To System" (Auth0App pattern).
  bool _oauthSignedIn = false;
  String? _oauthEmail;
  String? _oauthDisplayName;
  String? _oauthAccessToken;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;

  bool get useMicrosoftOAuth => AppConfig.useMicrosoftOAuth;
  bool get oauthSignedIn => _oauthSignedIn;
  String? get oauthEmail => _oauthEmail;
  String? get oauthDisplayName => _oauthDisplayName;

  Future<void> bootstrap() async {
    _user = await _storage.getUser();
    _initialized = true;
    notifyListeners();
    final userId = _user?.id ?? 0;
    if (userId > 0) {
      await _roleAccess?.loadForUser(userId);
    }
  }

  /// Step 1 — Microsoft OAuth (Auth0App "LogIn" UX).
  Future<bool> signInWithMicrosoft(BuildContext context) async {
    if (_microsoftAuth == null) {
      _error = 'Microsoft sign-in is not configured.';
      notifyListeners();
      return false;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _microsoftAuth!.login(context);
      _oauthSignedIn = true;
      _oauthEmail = result.email;
      _oauthDisplayName = result.displayName;
      _oauthAccessToken = result.accessToken;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      if (kDebugMode) {
        debugPrint('Microsoft sign-in error: $e');
      }
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Step 2 — EHS WebLogin with OAuth email (Auth0App "Enter To System").
  Future<bool> enterToSystem() async {
    final email = _oauthEmail?.trim() ?? '';
    if (email.isEmpty) {
      _error = 'Please sign in with Microsoft first.';
      notifyListeners();
      return false;
    }
    return login(
      email,
      ssdToken: _oauthAccessToken ?? '',
    );
  }

  /// Clear Microsoft session without leaving the app user (if any).
  Future<void> clearMicrosoftSession() async {
    await _microsoftAuth?.logout();
    _oauthSignedIn = false;
    _oauthEmail = null;
    _oauthDisplayName = null;
    _oauthAccessToken = null;
    _error = null;
    notifyListeners();
  }

  Future<bool> login(
    String userName, {
    String ssdToken = '',
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _api.login(
        userName,
        ssdToken: ssdToken,
        deviceIp: '0.0.0.0',
      );
      if (result.isSuccess && result.data != null) {
        _user = result.data;
        await _storage.saveUser(result.data!);
        await _notifications?.load(result.data!.id);
        await _roleAccess?.loadForUser(result.data!.id, force: true);
        _loading = false;
        notifyListeners();
        return true;
      }
      _error = result.message ?? 'User Not Found';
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
    await clearMicrosoftSession();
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
