import 'package:flutter/foundation.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/services/api_service.dart';

/// MobileWeb role actions (`MasterModuleEnum` Create/View/Edit/…).
enum RoleAccessAction {
  create('Create'),
  edit('Edit'),
  delete('Delete'),
  view('View'),
  approveReject('Approve Reject'),
  approveRejectClosure('Approve Reject Closure'),
  approveRejectCompact('ApproveReject');

  const RoleAccessAction(this.label);
  final String label;
}

/// APK role matrix — MobileWeb `getApkRolesByUser` / `checkIsActionAccess`.
class RoleAccessProvider extends ChangeNotifier {
  RoleAccessProvider({ApiService? apiService}) : _api = apiService ?? ApiService();

  final ApiService _api;

  List<Map<String, dynamic>> _rows = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  int? _userId;

  List<Map<String, dynamic>> get rows => _rows;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  Future<void> loadForUser(int userId, {bool force = false}) async {
    if (userId <= 0) {
      clear();
      return;
    }
    if (!force && _loaded && _userId == userId) return;

    _loading = true;
    _error = null;
    _userId = userId;
    notifyListeners();

    try {
      final result = await _api.getApkRolesByUser(userId);
      if (result.isSuccess) {
        _rows = result.data ?? const [];
        _loaded = true;
        _error = null;
      } else {
        _error = result.message ?? 'Unable to load role access';
        // Keep previous rows if refresh fails; first load stays empty (= deny).
        if (!_loaded) _rows = const [];
        _loaded = true;
      }
    } catch (e) {
      _error = 'Unable to load role access';
      if (!_loaded) _rows = const [];
      _loaded = true;
      if (kDebugMode) debugPrint('Role access load error: $e');
    }

    _loading = false;
    notifyListeners();
  }

  void clear() {
    _rows = const [];
    _loading = false;
    _loaded = false;
    _error = null;
    _userId = null;
    notifyListeners();
  }

  /// Any checked row in [category] (footer-style menu availability).
  bool hasCategoryAccess(String category) {
    for (final row in _rows) {
      if (_text(row['category']) == category && _checked(row)) return true;
    }
    return false;
  }

  /// Exact MobileWeb check: `category` + `title` (+ optional action suffix).
  bool hasAccess({
    required String category,
    required String title,
    RoleAccessAction? action,
  }) {
    final titleAction =
        action == null ? title : '$title ${action.label}'.trim();
    for (final row in _rows) {
      if (_text(row['category']) == category &&
          _text(row['title']) == titleAction &&
          _checked(row)) {
        return true;
      }
    }
    return false;
  }

  bool canView(ModuleKind kind) =>
      hasAccess(
        category: kind.accessCategory,
        title: kind.accessModuleTitle,
        action: RoleAccessAction.view,
      );

  bool canCreate(ModuleKind kind) =>
      hasAccess(
        category: kind.accessCategory,
        title: kind.accessModuleTitle,
        action: RoleAccessAction.create,
      );

  bool canEdit(ModuleKind kind) =>
      hasAccess(
        category: kind.accessCategory,
        title: kind.accessModuleTitle,
        action: RoleAccessAction.edit,
      );

  bool canDelete(ModuleKind kind) =>
      hasAccess(
        category: kind.accessCategory,
        title: kind.accessModuleTitle,
        action: RoleAccessAction.delete,
      );

  bool canApprove(ModuleKind kind) {
    final title = kind.accessModuleTitle;
    final category = kind.accessCategory;
    // Web uses slightly different approve-action labels per module.
    return hasAccess(
          category: category,
          title: title,
          action: RoleAccessAction.approveReject,
        ) ||
        hasAccess(
          category: category,
          title: title,
          action: RoleAccessAction.approveRejectCompact,
        ) ||
        hasAccess(
          category: category,
          title: title,
          action: RoleAccessAction.approveRejectClosure,
        );
  }

  /// Display title matching Access Denied card, e.g. `Suggestion View`.
  String deniedTitle({
    required ModuleKind kind,
    required RoleAccessAction action,
  }) =>
      '${kind.accessModuleTitle} ${action.label}'.trim();

  static String _text(dynamic value) => value?.toString().trim() ?? '';

  static bool _checked(Map<String, dynamic> row) {
    final value = row['isCheck'];
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text == 'true' || text == '1' || text == 'yes';
  }
}

extension ModuleKindRoleAccess on ModuleKind {
  /// MobileWeb menu category for APK role rows.
  String get accessCategory => switch (this) {
        ModuleKind.suggestion ||
        ModuleKind.toolboxTalk ||
        ModuleKind.workPermit ||
        ModuleKind.walkAndTalk ||
        ModuleKind.fieldService ||
        ModuleKind.safetyImprovement =>
          'Checklist',
        ModuleKind.nearMiss => 'Incident Report',
        ModuleKind.inspection => 'Observation',
      };

  /// MobileWeb module title prefix (must match API `title` before action).
  String get accessModuleTitle => switch (this) {
        ModuleKind.suggestion => 'Suggestion',
        ModuleKind.toolboxTalk => 'ToolBox Talk',
        ModuleKind.workPermit => 'Work Permit',
        ModuleKind.walkAndTalk => 'WalkTalk',
        ModuleKind.fieldService => 'Field Service Employee',
        ModuleKind.safetyImprovement => 'Safety Improvment Slip',
        ModuleKind.nearMiss => 'NearMiss',
        ModuleKind.inspection => 'Inspection',
      };
}
