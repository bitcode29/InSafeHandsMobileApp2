/// Central app + API + auth configuration.
///
/// API **hosts** live here ([apiBaseUrlDev] / [apiBaseUrlProd]). The active
/// host at runtime is [ApiEnvironment] (hidden sign-in long-press + SharedPreferences);
/// [ApiService] reads that — do not hardcode the full host elsewhere.
///
/// Change Microsoft / Azure AD login settings only here ([useMicrosoftOAuth],
/// client/tenant/redirect/scopes). Do not hardcode those values in
/// `MicrosoftAuthService`, sign-in screens, or `AuthProvider`.
class AppConfig {
  AppConfig._();

  static const String appName = 'InSafeHands';
  static const String welcomeTitle = 'IN Safe Hands';

  /// Keep in sync with `pubspec.yaml` `version` (use dots for display).
  static const String appVersion = '1.0.3.5';
  static String get versionLabel => 'Version $appVersion';

  // ---------------------------------------------------------------------------
  // Base URL — hosts (runtime selection: ApiEnvironment)
  // ---------------------------------------------------------------------------

  /// Initial / fallback when no preference is stored. Production by default.
  static const bool defaultUseProductionApi = true;

  /// EHS Test Site (dev) API root (must end with `/api/`).
  static const String apiBaseUrlDev =
      'https://unmgk76c52gzabgnonvcfufaim0tsxfq.lambda-url.us-east-1.on.aws/api/';

  /// EHS Production API root (must end with `/api/`).
  static const String apiBaseUrlProd =
      'https://6i7lebgnkebjopmhk2ffohosza0vsolq.lambda-url.ap-south-1.on.aws/api/';

  static const bool isOnMfa = false;

  // ---------------------------------------------------------------------------
  // Microsoft / Azure AD — single source of truth for OAuth
  // Matches MobileWeb MSAL (`msal.config.ts`). No Auth0 / custom-scheme
  // redirect — Azure registration is SPA-only for this client.
  // ---------------------------------------------------------------------------

  /// When true, sign-in uses Azure AD (WebView PKCE) then "Enter To System".
  static const bool useMicrosoftOAuth = true;

  /// Azure App Registration application (client) ID.
  static const String microsoftClientId =
      'd54829e1-28aa-4280-b498-031eb68e8bed';

  /// Azure AD tenant ID (directory).
  static const String microsoftTenantId =
      '698c6ffb-74e3-4a84-be68-f22d8d3201a3';

  /// Authority root — authorize / token / logout URLs are derived from this.
  static const String microsoftAuthority =
      'https://login.microsoftonline.com/$microsoftTenantId';

  static const String microsoftAuthorizeUrl =
      '$microsoftAuthority/oauth2/v2.0/authorize';
  static const String microsoftTokenUrl =
      '$microsoftAuthority/oauth2/v2.0/token';
  static const String microsoftLogoutUrl =
      '$microsoftAuthority/oauth2/v2.0/logout';

  /// Exact Azure-registered SPA redirect (MobileWeb). Used by in-app WebView
  /// PKCE flow — must match Azure App Registration character-for-character.
  static const String microsoftRedirectUri =
      'https://ehs.mobile.in.safe.hands.ipm.innomotics.com/sign-in';

  /// Post-logout landing URI (same SPA origin as login redirect).
  static const String microsoftPostLogoutRedirectUri = microsoftRedirectUri;

  /// Scopes: identity for EHS WebLogin + Graph User.Read (MobileWeb).
  static const List<String> microsoftScopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
    'User.Read',
  ];

  // ---------------------------------------------------------------------------
  // Relative endpoint paths (joined onto ApiEnvironment.apiUrl by ApiService)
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
