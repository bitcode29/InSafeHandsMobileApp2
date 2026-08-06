import 'package:insafehands/utils/project_users.dart';

/// Safety Improvement Slip create/edit — MobileWeb `edit-safety-improvement-slip`.
class SisFormState {
  static const segments = ['MN', 'IPM', 'Shop Floor Area'];
  static const checklistOptions = ['Safety Improvement Slip'];

  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  String observationAction = checklistOptions.first;

  int projectId = 0;
  String segment = '';
  DateTime date = DateTime.now();
  String time = _formatTime(DateTime.now());
  /// Issued To — role id (`assignUserRoleId`).
  int assignUserRoleId = 0;
  String assignDesignation = '';
  int assignUserId = 0;
  String assignUserName = '';
  String location = '';

  /// Hazard maps — MobileWeb `safetyImprovmentMaps`.
  List<Map<String, dynamic>> safetyImprovmentMaps = [];

  String assuedImages = '';
  String assuedSignature = '';
  String status = 'New';

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }

  static bool _asBool(dynamic value) => ProjectUsers.asBool(value);

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    final checklist = item['observationAction']?.toString().trim() ?? '';
    observationAction =
        checklist.isNotEmpty ? checklist : checklistOptions.first;

    projectId = ProjectUsers.asInt(item['projectId']);
    final rawSegment = (item['segment'] ?? item['Segment'] ?? '').toString().trim();
    // Web form defaulted empty segment to "0".
    segment = (rawSegment.isEmpty || rawSegment == '0') ? '' : rawSegment;
    final parsedDate = _parseDate(item['date']);
    if (parsedDate != null) date = parsedDate;
    final rawTime = item['time']?.toString().trim() ?? '';
    if (rawTime.isNotEmpty) time = rawTime;

    assignUserRoleId = ProjectUsers.asInt(
      item['assignUserRoleId'] ?? item['userRoleId'],
    );
    assignDesignation = (item['assignDesignation'] ?? item['designation'])
            ?.toString()
            .trim() ??
        '';
    assignUserId = ProjectUsers.asInt(
      item['assignUserId'] ?? item['assignToId'],
    );
    assignUserName = (item['assignUserName'] ?? item['assignToName'])
            ?.toString()
            .trim() ??
        '';
    location = item['location']?.toString() ?? '';

    assuedImages = item['assuedImages']?.toString() ??
        item['issuedImages']?.toString() ??
        '';
    assuedSignature = item['assuedSignature']?.toString() ?? '';
    status = item['status']?.toString().trim().isNotEmpty == true
        ? item['status'].toString()
        : 'New';

    final maps = item['safetyImprovmentMaps'] ??
        item['safetyImprovementMaps'] ??
        item['SafetyImprovmentMaps'];
    if (maps is List) {
      safetyImprovmentMaps = maps
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }

  /// Merge master SafetyCondition rows with saved `isCheck` / `userIsCheck`.
  void applyHazardMaster(
    List<Map<String, dynamic>> master, {
    List<Map<String, dynamic>>? saved,
  }) {
    final savedRows = saved ?? safetyImprovmentMaps;
    final byId = <int, Map<String, dynamic>>{};
    for (final row in savedRows) {
      final conditionId =
          ProjectUsers.asInt(row['conditionId'] ?? row['ConditionId']);
      if (conditionId > 0) byId[conditionId] = row;
    }

    final next = <Map<String, dynamic>>[];
    for (final row in master) {
      final conditionId = ProjectUsers.asInt(row['id'] ?? row['conditionId']);
      if (conditionId <= 0) continue;
      final name = (row['condition'] ??
              row['conditionName'] ??
              row['name'] ??
              '')
          .toString()
          .trim();
      if (name.isEmpty) continue;
      final match = byId[conditionId];
      next.add({
        'id': ProjectUsers.asInt(match?['id']),
        'conditionId': conditionId,
        'conditionName': name,
        'improvmentId': ProjectUsers.asInt(
          match?['improvmentId'] ?? match?['improvementId'] ?? id,
        ),
        'isCheck': _asBool(match?['isCheck'] ?? match?['IsCheck']),
        'userIsCheck': _asBool(match?['userIsCheck'] ?? match?['UserIsCheck']),
        'checkDate': match?['checkDate'] ?? '',
        'isDelete': row['isDelete'] ?? false,
      });
    }
    if (next.isNotEmpty) {
      safetyImprovmentMaps = next;
    } else if (savedRows.isNotEmpty) {
      safetyImprovmentMaps = savedRows
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }

  String? validateStep(int step) {
    switch (step) {
      case 1:
        // Legacy Flutter SIS rows may lack activity; only require on create.
        if (id <= 0) {
          if (activityGroupId <= 0) return 'Activity Group is required';
          if (activityId <= 0) return 'Activity is required';
          if (observationAction.trim().isEmpty) return 'Checklist is required';
        }
      case 2:
        if (projectId <= 0) return 'Project Name is required';
        if (segment.trim().isEmpty) return 'Segment is required';
        if (time.trim().isEmpty) return 'Date & Time is required';
        if (id <= 0) {
          final today = DateTime.now();
          final minDate = DateTime(today.year, today.month, today.day)
              .subtract(const Duration(days: 3));
          final maxDate = DateTime(today.year, today.month, today.day);
          final d = DateTime(date.year, date.month, date.day);
          if (d.isBefore(minDate) || d.isAfter(maxDate)) {
            return 'Date must be within the last 3 days';
          }
        }
        if (assignUserRoleId <= 0) return 'Issued To is required';
        if (assignUserId <= 0) return 'Choose User is required';
        if (location.trim().isEmpty) return 'Location is required';
      case 3:
        // Existing slips may have been saved without attachment in the old app.
        if (id <= 0) {
          if (assuedImages.trim().isEmpty) return 'Attachment is required';
          if (assuedSignature.trim().isEmpty || assuedSignature == 'abcd') {
            return 'Initials are required';
          }
        } else if (assuedSignature.trim().isEmpty) {
          return 'Initials are required';
        }
    }
    return null;
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    Map<String, dynamic>? existing,
  }) {
    final isNew = id <= 0;
    final merged = existing != null && id > 0
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{
            'id': 0,
            'isDelete': false,
            'isDraft': false,
            'status': 'New',
            'approveComment': '',
            'approvedSignature': '',
            'approverdImage': '',
            'assignImages': '',
            'assignSignature': 'abcd',
            'assignDescription': '',
            'assuedDescription': '',
            'assignUserLocation': '',
            'assuedUserLocation': '',
            'description': '',
            'improvement': '',
            'issuedId': userId,
          };

    final now = DateTime.now().toIso8601String();
    final existingAssuedUserId = ProjectUsers.asInt(merged['assuedUserId']);
    final existingCreatedBy = merged['createdBy']?.toString();
    final existingStatus = merged['status']?.toString().trim() ?? '';

    merged
      ..['id'] = id
      ..['projectId'] = projectId
      ..['activityGroupId'] = activityGroupId
      ..['activityId'] = activityId
      ..['observationAction'] = observationAction.trim()
      ..['segment'] = segment.trim()
      ..['date'] = _dateOnly(date)
      ..['time'] = time.trim()
      ..['assignUserRoleId'] = assignUserRoleId
      ..['assignDesignation'] = assignDesignation.trim()
      ..['assignUserId'] = assignUserId
      ..['assignUserName'] = assignUserName.trim()
      ..['location'] = location.trim()
      ..['safetyImprovmentMaps'] = safetyImprovmentMaps
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
      ..['assuedImages'] = assuedImages
      ..['assuedSignature'] =
          assuedSignature.isEmpty ? 'abcd' : assuedSignature
      ..['assuedUserId'] = isNew
          ? userId
          : (existingAssuedUserId > 0 ? existingAssuedUserId : userId)
      ..['assuedSignDate'] = isNew
          ? now
          : (merged['assuedSignDate']?.toString().isNotEmpty == true
              ? merged['assuedSignDate']
              : now)
      ..['assignSignDate'] = merged['assignSignDate'] ?? now
      ..['approvedDate'] = merged['approvedDate'] ?? now
      ..['isDraft'] = false
      ..['isDelete'] = false
      ..['status'] =
          existingStatus.isNotEmpty ? existingStatus : (status.isEmpty ? 'New' : status)
      ..['createdBy'] = isNew ||
              existingCreatedBy == null ||
              existingCreatedBy.isEmpty
          ? userId.toString()
          : existingCreatedBy
      ..['updatedBy'] = userId.toString();

    return merged;
  }
}
