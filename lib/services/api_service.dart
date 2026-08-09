import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:insafehands/config/api_environment.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/models/user.dart';

class ReportSearchResult {
  const ReportSearchResult({
    required this.records,
    required this.totalRecords,
  });

  final List<Map<String, dynamic>> records;
  final int totalRecords;
}

class ApiResponse<T> {
  const ApiResponse({
    required this.status,
    this.message,
    this.data,
  });

  final int status;
  final String? message;
  final T? data;

  bool get isSuccess => status == 200;
}

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path) => Uri.parse('${ApiEnvironment.instance.apiUrl}$path');

  Future<ApiResponse<User>> login(
    String userName, {
    String ssdToken = '',
    String deviceIp = '',
  }) async {
    final response = await _client.post(
      _uri(AppConfig.userLoginUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userName': userName.toLowerCase().trim(),
        'password': '',
        'ssdToken': ssdToken,
        'deviceIp': deviceIp,
      }),
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;
    final message = body['message']?.toString();

    if (status == 200 && body['data'] is Map<String, dynamic>) {
      return ApiResponse(
        status: status,
        message: message,
        data: User.fromJson(body['data'] as Map<String, dynamic>),
      );
    }

    return ApiResponse(status: status, message: message ?? 'Login failed');
  }

  Future<ApiResponse<User>> getUserById(int id) async {
    final response = await _client.get(
      _uri(AppConfig.userGetById(id)),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    Map<String, dynamic>? userMap;
    if (body['data'] is Map<String, dynamic>) {
      userMap = body['data'] as Map<String, dynamic>;
    } else if (body.isNotEmpty && body['id'] != null) {
      userMap = body;
    }

    if (userMap != null && (status == 200 || response.statusCode == 200)) {
      return ApiResponse(
        status: 200,
        data: User.fromJson(userMap),
      );
    }

    return ApiResponse(
      status: status,
      message: body['message']?.toString() ?? 'Unable to load profile',
    );
  }

  Future<ApiResponse<User>> saveProfile(User user) async {
    final response = await _client.put(
      _uri(AppConfig.userProfileUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(user.toJson()),
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;
    final message = body['message']?.toString();

    if (status == 200) {
      final data = body['data'];
      if (data is Map<String, dynamic>) {
        return ApiResponse(
          status: status,
          message: message,
          data: User.fromJson(data),
        );
      }
      return ApiResponse(status: status, message: message, data: user);
    }

    return ApiResponse(status: status, message: message ?? 'Save failed');
  }

  Future<ApiResponse<List<dynamic>>> getDashboardCounts({
    required int userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final now = DateTime.now();
    final response = await _client.post(
      _uri(AppConfig.dashboardUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'userId': userId,
        'startDate': (startDate ?? now).toIso8601String(),
        'endDate': (endDate ?? now).toIso8601String(),
      }),
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    if (status == 200 && body['data'] is List) {
      return ApiResponse(
        status: status,
        data: List<dynamic>.from(body['data'] as List),
      );
    }

    return ApiResponse(
      status: status,
      message: body['message']?.toString(),
      data: const [],
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getReportingUsers(
    int userId,
  ) async {
    final response = await _client.get(
      _uri(AppConfig.reportingUsersByUserId(userId)),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );

    final decoded = jsonDecode(response.body);
    if (decoded is List) {
      return ApiResponse(
        status: 200,
        data: decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    }

    final body = _decode(response.body);
    if (body['data'] is List) {
      return ApiResponse(
        status: 200,
        data: (body['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    }

    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;
    return ApiResponse(
      status: status,
      message: body['message']?.toString(),
      data: const [],
    );
  }

  Future<ApiResponse<ReportSearchResult>> searchReports(
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.post(
      _uri(AppConfig.reportsGetUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    if (status == 200 && body['data'] is Map) {
      final data = Map<String, dynamic>.from(body['data'] as Map);
      final records = data['records'] is List
          ? (data['records'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];
      return ApiResponse(
        status: status,
        message: body['message']?.toString(),
        data: ReportSearchResult(
          records: records,
          totalRecords: _asInt(data['totalRecords']),
        ),
      );
    }

    return ApiResponse(
      status: status,
      message: body['message']?.toString() ?? 'Unable to load reports',
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getProjectsByUser(
    int userId,
  ) async {
    final response = await _client.get(
      _uri('${AppConfig.projectMappingByUserUrl}$userId'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    if (status == 200 && body['data'] is List) {
      final list = (body['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      return ApiResponse(status: status, data: list);
    }

    return ApiResponse(
      status: status,
      message: body['message']?.toString(),
      data: const [],
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getPrecautions() async {
    final response = await _client.get(
      _uri(AppConfig.precautionsUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getToolboxTalkTypes() async {
    final response = await _client.get(
      _uri(AppConfig.toolboxTalkTypeUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getActivityGroups() async {
    final response = await _client.get(
      _uri(AppConfig.activityGroupUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getObservationAreas() async {
    final response = await _client.get(
      _uri(AppConfig.observationAreaUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getHazards() async {
    final response = await _client.get(
      _uri(AppConfig.riskLevelHazardsUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getHazardsTypeInspection() async {
    final response = await _client.get(
      _uri(AppConfig.riskLevelHazardsTypeUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getRiskLevels() async {
    final response = await _client.get(
      _uri(AppConfig.riskLevelUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getUsersByRole(
    int roleId,
  ) async {
    final response = await _client.get(
      _uri('${AppConfig.usersByRoleUrl}$roleId'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// Role matrix for APK — MobileWeb `UserRoleAccess/getApkRolesByUser/{userId}`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getApkRolesByUser(
    int userId,
  ) async {
    final response = await _client.get(
      _uri(AppConfig.apkRolesByUser(userId)),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// Field Service checkpoints master — MobileWeb `CheckList`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getCheckLists() async {
    final response = await _client.get(
      _uri(AppConfig.checkListUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// SIS hazard conditions master — MobileWeb `SafetyCondition`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getSafetyConditions() async {
    final response = await _client.get(
      _uri(AppConfig.safetyConditionUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// LOTO isolation parent tree — MobileWeb `IsolationsChecklist`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getIsolationsChecklists() async {
    final response = await _client.get(
      _uri(AppConfig.isolationsChecklistUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// LOTO isolation details fallback — MobileWeb `IsolationsChecklistDetail`.
  Future<ApiResponse<List<Map<String, dynamic>>>>
      getIsolationsChecklistDetails() async {
    final response = await _client.get(
      _uri(AppConfig.isolationsChecklistDetailUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  Future<ApiResponse<dynamic>> createModule({
    required String apiBase,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      _uri('$apiBase${AppConfig.createPath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );

    return _mutationResponse(response);
  }

  Future<ApiResponse<dynamic>> updateModule({
    required String apiBase,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.put(
      _uri('$apiBase${AppConfig.updatePath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );

    return _mutationResponse(response);
  }

  /// Delete a module record — MobileWeb `DELETE {apiBase}/{id}`.
  Future<ApiResponse<dynamic>> deleteModule({
    required String apiBase,
    required int id,
  }) async {
    final response = await _client.delete(
      _uri('$apiBase/$id'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _mutationResponse(response);
  }

  /// Work Permit approve / reject — mirrors MobileWeb `ChangeWokPermit`.
  Future<ApiResponse<dynamic>> changeWorkPermitStatus({
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      _uri('${AppConfig.permitUrl}${AppConfig.changeStatusPath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );

    return _mutationResponse(response);
  }

  /// Inspection action / approve / reject — mirrors MobileWeb `Inspection/ChangeStatus`.
  Future<ApiResponse<dynamic>> changeInspectionStatus({
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      _uri('${AppConfig.inspectionUrl}${AppConfig.changeStatusPath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );

    return _mutationResponse(response);
  }

  /// SIS approve / reject — MobileWeb `SafetyImprovment/ChangeStatus`.
  Future<ApiResponse<dynamic>> changeSafetyImprovementStatus({
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      _uri('${AppConfig.safetyImprovementUrl}${AppConfig.changeStatusPath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );

    return _mutationResponse(response);
  }

  /// Fetch a single module record, e.g. `WalkTalkArea/GetById/12`.
  Future<ApiResponse<Map<String, dynamic>>> getModuleById(String path) async {
    final response = await _client.get(
      _uri(path),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );

    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    Map<String, dynamic>? record;
    final data = body['data'];
    if (data is Map) {
      record = Map<String, dynamic>.from(data);
    } else if (body.containsKey('id')) {
      record = Map<String, dynamic>.from(body);
    } else if (data is List && data.isNotEmpty && data.first is Map) {
      record = Map<String, dynamic>.from(data.first as Map);
    }

    // Prefer HTTP 200 when body omits status (common for GetById).
    final ok = status == 200 || response.statusCode == 200;
    return ApiResponse(
      status: ok && record != null ? 200 : status,
      message: body['message']?.toString(),
      data: record,
    );
  }

  ApiResponse<dynamic> _mutationResponse(http.Response response) {
    final body = _decode(response.body);
    final status = body['status'] is int
        ? body['status'] as int
        : response.statusCode;

    String? message = body['message']?.toString();
    if ((message == null || message.isEmpty) && body['errors'] is Map) {
      final errors = body['errors'] as Map;
      message = errors.values
          .map((e) => e is List ? e.join(', ') : e.toString())
          .join('\n');
    }
    if ((message == null || message.isEmpty) && body['title'] != null) {
      message = body['title'].toString();
    }

    return ApiResponse(
      status: status,
      message: message,
      data: body['data'],
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> getNotifications(
    int userId,
  ) async {
    final response = await _client.get(
      _uri('${AppConfig.notificationsByUserUrl}$userId'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// Mark notification read — MobileWeb PUT `Notification/Update`.
  Future<ApiResponse<dynamic>> updateNotification(
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.put(
      _uri('${AppConfig.notificationUrl}${AppConfig.updatePath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode(payload),
    );
    return _mutationResponse(response);
  }

  /// Bulk delete — MobileWeb POST `Notification/DeleteByIds`.
  Future<ApiResponse<dynamic>> deleteNotifications(List<int> requestIds) async {
    final response = await _client.post(
      _uri(AppConfig.notificationDeleteByIdsUrl),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'RequestIds': requestIds}),
    );
    return _mutationResponse(response);
  }

  /// Module submission history by user.
  /// [path] is the full path after api base, e.g. `Suggestion/GetByUser/12/0`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getModuleSubmissions(
    String path,
  ) async {
    final response = await _client.get(
      _uri(path),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    );
    return _listResponse(response);
  }

  /// Paginated module history — mirrors MobileWeb `getDataByUserAndPage`.
  Future<ApiResponse<List<Map<String, dynamic>>>> getModuleSubmissionsPage({
    required String apiBase,
    required int userId,
    int page = 1,
    int pageSize = 10,
    String searchTerm = '',
  }) async {
    final response = await _client.post(
      _uri('$apiBase${AppConfig.getByPagePath}'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'isDraft': 0,
        'userId': userId,
        'users': <int>[],
        'offset': page,
        'pageSize': pageSize,
        'searchTerm': searchTerm,
      }),
    );
    return _listResponse(response);
  }

  ApiResponse<List<Map<String, dynamic>>> _listResponse(http.Response response) {
    final status = response.statusCode;
    if (response.body.isEmpty) {
      return ApiResponse(status: status, data: const []);
    }

    final decoded = jsonDecode(response.body);
    List<dynamic> list = const [];

    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is List) {
        list = data;
      } else if (decoded['status'] is int && decoded['status'] != 200) {
        return ApiResponse(
          status: decoded['status'] as int,
          message: decoded['message']?.toString(),
          data: const [],
        );
      }
    }

    return ApiResponse(
      status: status,
      data: list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  Map<String, dynamic> _decode(String body) {
    if (body.isEmpty) return {};
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }
}
