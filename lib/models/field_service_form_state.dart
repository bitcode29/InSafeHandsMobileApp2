import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/project_users.dart';

/// Field Service Employee checkpoint row — mirrors MobileWeb `checkListMaps`.
class FieldServiceCheckItem {
  FieldServiceCheckItem({
    this.id = 0,
    required this.checkListId,
    required this.checkPoint,
    this.serviceId = 0,
    this.status = 0,
    this.remark = '',
    bool? showRemark,
  }) : showRemark = showRemark ?? remark.trim().isNotEmpty;

  int id;
  int checkListId;
  String checkPoint;
  int serviceId;

  /// Yes=1, No=2, N/A=0 (MobileWeb default).
  int status;
  String remark;

  /// UI-only: whether the optional remark textarea is expanded.
  bool showRemark;

  Map<String, dynamic> toJson() => {
        'id': id,
        'checkListId': checkListId,
        'checkPoint': checkPoint,
        'serviceId': serviceId,
        'status': status,
        'remark': remark,
      };

  static FieldServiceCheckItem fromMaster(Map<String, dynamic> item) {
    return FieldServiceCheckItem(
      checkListId: ProjectUsers.asInt(item['id'] ?? item['checkListId']),
      checkPoint: item['checkPoint']?.toString() ?? '',
      remark: item['remark']?.toString() ?? '',
    );
  }

  static FieldServiceCheckItem fromExisting(Map<String, dynamic> item) {
    final remark = item['remark']?.toString() ?? '';
    return FieldServiceCheckItem(
      id: ProjectUsers.asInt(item['id']),
      checkListId: ProjectUsers.asInt(item['checkListId']),
      checkPoint: item['checkPoint']?.toString() ?? '',
      serviceId: ProjectUsers.asInt(item['serviceId']),
      status: ProjectUsers.asInt(item['status']),
      remark: remark,
      showRemark: remark.trim().isNotEmpty,
    );
  }
}

/// Form state for Field Service Employee create/edit wizard.
class FieldServiceFormState {
  static const checklistName = 'Field Service Employee';

  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  String observationAction = checklistName;

  int projectId = 0;
  String siteName = '';
  DateTime date = FormDateTime.dateOnly(DateTime.now());
  String time = FormDateTime.formatTime(DateTime.now());
  int assignUserRoleId = 0;
  int assignToId = 0;
  int lineManagerId = 0;

  List<FieldServiceCheckItem> checkListMaps = [];

  String issuedImage = '';
  String issuedSignature = '';

  int status = 0;
  int issuedBy = 0;
  String? issuedDate;
  String? createdBy;
  String? assignUserRole;
  String? activityGroupName;
  String? activityName;
  String? projectName;
  String? assignToName;
  String? lineManagerName;

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    observationAction = item['observationAction']?.toString().trim().isNotEmpty == true
        ? item['observationAction'].toString()
        : checklistName;
    projectId = ProjectUsers.asInt(item['projectId']);
    siteName = item['siteName']?.toString() ?? '';
    final rawDate = item['date']?.toString();
    if (rawDate != null && rawDate.isNotEmpty) {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) date = FormDateTime.dateOnly(parsed);
    }
    final rawTime = item['time']?.toString().trim() ?? '';
    if (rawTime.isNotEmpty) time = rawTime;
    assignUserRoleId = ProjectUsers.asInt(item['assignUserRoleId']);
    assignToId = ProjectUsers.asInt(item['assignToId']);
    lineManagerId = ProjectUsers.asInt(item['lineManagerId']);
    issuedImage = AttachmentMedia.resolveValue(item['issuedImage']) ?? '';
    issuedSignature =
        AttachmentMedia.resolveValue(item['issuedSignature']) ?? '';
    if (issuedSignature == 'abcd') issuedSignature = '';
    status = ProjectUsers.asInt(item['status']);
    issuedBy = ProjectUsers.asInt(item['issuedBy']);
    issuedDate = item['issuedDate']?.toString();
    createdBy = item['createdBy']?.toString();
    assignUserRole = item['assignUserRole']?.toString();
    activityGroupName = item['activityGroupName']?.toString();
    activityName = item['activityName']?.toString();
    projectName = item['projectName']?.toString();
    assignToName = item['assignToName']?.toString();
    lineManagerName = item['lineManagerName']?.toString();

    final maps = item['checkListMaps'];
    if (maps is List && maps.isNotEmpty) {
      checkListMaps = maps
          .whereType<Map>()
          .map((e) => FieldServiceCheckItem.fromExisting(
                Map<String, dynamic>.from(e),
              ))
          .toList();
    }
  }

  /// Merge master checkpoints with existing statuses (by checkListId).
  void applyMasterCheckpoints(List<Map<String, dynamic>> master) {
    final existingById = {
      for (final row in checkListMaps) row.checkListId: row,
    };
    checkListMaps = master.map((row) {
      final item = FieldServiceCheckItem.fromMaster(row);
      final existing = existingById[item.checkListId];
      if (existing != null) {
        item.id = existing.id;
        item.serviceId = existing.serviceId;
        item.status = existing.status;
        item.remark = existing.remark;
        item.showRemark = existing.showRemark || existing.remark.trim().isNotEmpty;
        if (item.checkPoint.isEmpty) item.checkPoint = existing.checkPoint;
      }
      return item;
    }).toList();
  }

  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (observationAction.trim().isEmpty) return 'Checklist is required';
      case 2:
        if (projectId <= 0) return 'Project Name is required';
        if (siteName.trim().isEmpty) return 'Site Name is required';
        if (!_dateWithinLast3Days(date)) {
          return 'Date must be within the last 3 days';
        }
        if (time.trim().isEmpty) return 'Date & Time is required';
        if (lineManagerId <= 0) return 'Line Manager is required';
      case 3:
        if (issuedImage.trim().isEmpty) return 'Attachment is required';
        if (issuedSignature.trim().isEmpty || issuedSignature == 'abcd') {
          return 'Initial is required';
        }
    }
    return null;
  }

  static bool _dateWithinLast3Days(DateTime selected) {
    final today = FormDateTime.dateOnly(DateTime.now());
    final min = today.subtract(const Duration(days: 3));
    final day = FormDateTime.dateOnly(selected);
    return !day.isBefore(min) && !day.isAfter(today);
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    required List<Map<String, dynamic>> projects,
    Map<String, dynamic>? existing,
  }) {
    final merged = existing != null && id > 0
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{
            'id': 0,
            'isDelete': false,
            'isDraft': false,
          };

    final projectUsers = ProjectUsers.usersOf(projects, projectId);
    final roleUsers = ProjectUsers.usersForRole(projectUsers, assignUserRoleId);
    final lineUsers = ProjectUsers.usersForRole(projectUsers, 22);
    final roles = ProjectUsers.rolesFromUsers(projectUsers);
    String? roleLabel;
    for (final r in roles) {
      if (ProjectUsers.asInt(r['role']) == assignUserRoleId) {
        roleLabel = r['designation']?.toString();
        break;
      }
    }

    final nextStatus = id > 0 ? (status == 3 ? 1 : status) : 0;
    final dateIso =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    String projectLabel = projectName ?? '';
    for (final project in projects) {
      if (ProjectUsers.asInt(project['id']) == projectId) {
        projectLabel = project['name']?.toString() ?? projectLabel;
        break;
      }
    }

    return merged
      ..['id'] = id
      ..['projectId'] = projectId
      ..['projectName'] = projectLabel
      ..['activityGroupId'] = activityGroupId
      ..['activityGroupName'] = activityGroupName ?? ''
      ..['activityId'] = activityId
      ..['activityName'] = activityName ?? ''
      ..['observationAction'] = observationAction
      ..['siteName'] = siteName.trim()
      ..['date'] = dateIso
      ..['time'] = time
      ..['assignUserRoleId'] = assignUserRoleId
      ..['assignUserRole'] = (roleLabel?.isNotEmpty == true)
          ? roleLabel
          : (assignUserRole ?? '')
      ..['assignToId'] = assignToId
      ..['assignToName'] =
          ProjectUsers.nameForId(roleUsers, assignToId) ?? assignToName ?? ''
      ..['lineManagerId'] = lineManagerId
      ..['lineManagerName'] =
          ProjectUsers.nameForId(lineUsers, lineManagerId) ??
              lineManagerName ??
              ''
      ..['issuedBy'] = id > 0 && issuedBy > 0 ? issuedBy : userId
      ..['issuedDate'] = id > 0 && (issuedDate?.isNotEmpty == true)
          ? issuedDate
          : DateTime.now().toIso8601String()
      ..['issuedImage'] = issuedImage
      ..['issuedSignature'] =
          issuedSignature.trim().isEmpty ? 'abcd' : issuedSignature
      ..['status'] = nextStatus
      ..['isDraft'] = false
      ..['isDelete'] = false
      ..['checkListMaps'] = checkListMaps.map((e) => e.toJson()).toList()
      ..['createdBy'] = nextStatus == 0
          ? userId.toString()
          : (createdBy?.isNotEmpty == true
              ? createdBy
              : assignToId.toString())
      ..['updatedBy'] = userId.toString()
      ..['readDate'] = existing?['readDate'] ?? DateTime.now().toIso8601String()
      ..['readId'] = ProjectUsers.asInt(existing?['readId'])
      ..['readComment'] = existing?['readComment']?.toString() ?? ''
      ..['readImage'] = existing?['readImage']?.toString() ?? ''
      ..['readSignature'] = existing?['readSignature']?.toString() ?? '';
  }
}
