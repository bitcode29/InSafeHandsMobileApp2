import 'package:flutter/foundation.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/services/storage_service.dart';

/// Runtime API host selection (prod vs dev).
///
/// Compile-time URL constants live in [AppConfig]. This notifier holds the
/// active choice, persists it, and is what [ApiService] reads for requests.
class ApiEnvironment extends ChangeNotifier {
  ApiEnvironment._({StorageService? storage})
      : _storage = storage ?? StorageService();

  static final ApiEnvironment instance = ApiEnvironment._();

  final StorageService _storage;

  bool _useProduction = AppConfig.defaultUseProductionApi;
  bool _loaded = false;

  bool get useProductionApi => _useProduction;
  bool get isLoaded => _loaded;

  /// Active API root (always ends with `/api/`).
  String get apiUrl =>
      _useProduction ? AppConfig.apiBaseUrlProd : AppConfig.apiBaseUrlDev;

  String get label => _useProduction ? 'Prod' : 'Dev';

  /// Load persisted preference (defaults to production when unset).
  Future<void> load() async {
    _useProduction = await _storage.getUseProductionApi(
      defaultValue: AppConfig.defaultUseProductionApi,
    );
    _loaded = true;
    notifyListeners();
  }

  /// Persist and apply a new environment. Callers on the sign-in screen should
  /// clear any mid-flow OAuth session so WebLogin hits the selected API cleanly.
  Future<void> setUseProductionApi(bool value) async {
    if (_useProduction == value && _loaded) return;
    _useProduction = value;
    await _storage.setUseProductionApi(value);
    notifyListeners();
    if (kDebugMode) {
      debugPrint('ApiEnvironment → $label ($apiUrl)');
    }
  }
}
