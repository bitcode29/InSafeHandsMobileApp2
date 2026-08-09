/// Central app + API configuration.
///
/// Change the API host only here ([apiBaseUrl]). Relative endpoint paths below
/// are appended by [ApiService] — do not hardcode the full host elsewhere.
class AppConfig {
  AppConfig._();

  static const String appName = 'InSafeHands';
  static const String welcomeTitle = 'IN Safe Hands';

  /// Keep in sync with `pubspec.yaml` `version` (use dots for display).
  static const String appVersion = '1.0.2.4';
  static String get versionLabel => 'Version $appVersion';

  // ---------------------------------------------------------------------------
  // Base URL — single source of truth for the API host
  // ---------------------------------------------------------------------------

  /// EHS Test Site API root (must end with `/api/`).
  static const String apiBaseUrl =
      'https://unmgk76c52gzabgnonvcfufaim0tsxfq.lambda-url.us-east-1.on.aws/api/';

  /// Alias used throughout the app — always prefer this over a raw URL string.
  static const String apiUrl = apiBaseUrl;

  static const bool isOnMfa = false;

  // ---------------------------------------------------------------------------
  // Relative endpoint paths (joined onto [apiUrl] by ApiService)
  // ---------------------------------------------------------------------------

  static const String userLoginUrl = 'User/WebLogin';
  static const String dashboardUrl = 'Dashboard/apkdashboard';
  static const String notificationUrl = 'Notification';
  static const String reportsUrl = 'Reports';
  static const String reportsGetUrl = 'Reports/getReport';
  static String reportingUsersByUserId(int userId) =>
      'User/getReportsingUsersByUserId/$userId';
  static const String userUrl = 'User';
  static const String userProfileUrl = 'User/Profile';
  static String userGetById(int id) => 'User/GetById/$id';
  /// APK role matrix — MobileWeb `UserRoleAccess/getApkRolesByUser/{userId}`.
  static const String roleAccessUrl = 'UserRoleAccess';
  static String apkRolesByUser(int userId) =>
      '$roleAccessUrl/getApkRolesByUser/$userId';
  static const String inspectionUrl = 'Inspection';
  static const String suggestionUrl = 'Suggestion';
  static const String nearMissUrl = 'NearMiss';
  static const String permitUrl = 'Permit';
  static const String toolboxTalkUrl = 'ToolboxTalk';
  static const String safetyImprovementUrl = 'SafetyImprovment';
  /// Hazard master for SIS — MobileWeb `SafetyCondition`.
  static const String safetyConditionUrl = 'SafetyCondition';
  static const String checkListServiceUrl = 'CheckListService';
  /// Master checkpoint list for Field Service Employee (MobileWeb `CheckList`).
  static const String checkListUrl = 'CheckList';
  /// LOTO Permits-CS-FS — MobileWeb `LotoPermit`.
  static const String lotoPermitUrl = 'LotoPermit';
  /// Isolation checklist tree — MobileWeb `IsolationsChecklist`.
  static const String isolationsChecklistUrl = 'IsolationsChecklist';
  /// Isolation checklist details fallback — MobileWeb `IsolationsChecklistDetail`.
  static const String isolationsChecklistDetailUrl = 'IsolationsChecklistDetail';
  static const String walkTalkAreaUrl = 'WalkTalkArea';
  static const String observationAreaUrl = 'ObservationArea';
  static const String projectMappingUrl = 'ProjectMapping';
  static const String projectMappingByUserUrl = 'ProjectMapping/getByUserId/';
  static const String activityGroupUrl = 'ActivityGroup';
  static const String usersByRoleUrl = 'User/GetByRoleId/';
  static const String createPath = '/Create';
  static const String updatePath = '/Update';
  static const String getByIdPath = '/GetById/';
  /// Work Permit uses MobileWeb `Permit/byId/{id}` (not `/GetById/`).
  static const String permitByIdPath = '/byId/';
  static const String changeStatusPath = '/ChangeStatus';
  static const String getByPagePath = '/GetByPage';
  static const String notificationsByUserUrl = 'Notification/GetByUserId/';
  static const String notificationDeleteByIdsUrl = 'Notification/DeleteByIds';
  static const String precautionsUrl = 'Precautions';
  static const String toolboxTalkTypeUrl = 'ToolboxTalkType';
  static const String riskLevelUrl = 'RiskLevel';
  static const String riskLevelHazardsUrl = 'RiskLevel/Hazards';
  static const String riskLevelHazardsTypeUrl = 'RiskLevel/HazardsTypeInspection';
}
