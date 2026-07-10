import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/utils/project_users.dart';

/// Extended checklist form values beyond the basic text fields.
class ModuleFormState {
  DateTime date = DateTime.now();
  String time = _formatTime(DateTime.now());
  DateTime endDate = DateTime.now();
  String endTime = _formatTime(DateTime.now());

  int selectedRole = 0;
  int assignToId = 0;

  int activityGroupId = 0;
  int activityId = 0;
  String checklistValue = '';
  int permitId = 0;

  int assignUserRoleId = 0;
  String workPermitNo = '';
  String company = '';
  int contractorId = 0;
  int supervisorId = 0;
  DateTime workDate = DateTime.now();
  String workTime = _formatTime(DateTime.now());

  String summary = '';

  String issuedImage = '';
  String issuedSignature = '';

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  void loadFrom(Map<String, dynamic> item, ModuleKind kind) {
    final parsedDate = _parseDate(item['date'] ?? item['issuedDate'] ?? item['workDate'] ?? item['startDate']);
    if (parsedDate != null) {
      date = parsedDate;
      workDate = parsedDate;
    }

    final parsedEnd = _parseDate(item['endDate']);
    if (parsedEnd != null) {
      endDate = parsedEnd;
    }

    final rawTime = item['time'] ?? item['workTime'] ?? item['startTime'];
    if (rawTime != null && rawTime.toString().isNotEmpty) {
      time = rawTime.toString();
      workTime = rawTime.toString();
    }

    final rawEndTime = item['endTime'];
    if (rawEndTime != null && rawEndTime.toString().isNotEmpty) {
      endTime = rawEndTime.toString();
    }

    selectedRole = ProjectUsers.asInt(item['selectedRole']);
    assignToId = ProjectUsers.asInt(item['assignToId'] ?? item['assignTo']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    assignUserRoleId = ProjectUsers.asInt(item['assignUserRoleId'] ?? item['selectedUserId']);
    permitId = ProjectUsers.asInt(item['permitId']);

    checklistValue = (item['talkType'] ?? item['observationAction'])?.toString() ?? '';

    workPermitNo = item['workPermitNo']?.toString() ?? '';
    company = item['company']?.toString() ?? '';
    contractorId = ProjectUsers.asInt(item['contractorId']);
    supervisorId = ProjectUsers.asInt(item['supervisorId']);
    summary = item['summary']?.toString() ?? '';
    issuedImage = item['issuedImage']?.toString() ?? '';
    issuedSignature = item['issuedSignature']?.toString() ?? '';
  }

  void applyTo(Map<String, dynamic> merged, ModuleKind kind) {
    final isoDate = date.toIso8601String();
    final dateOnly = _dateOnly(date);
    final workDateOnly = _dateOnly(workDate);
    final endDateOnly = _dateOnly(endDate);

    switch (kind) {
      case ModuleKind.suggestion:
        merged['date'] = dateOnly;
        merged['time'] = time;
        merged['selectedRole'] = selectedRole;
        merged['assignToId'] = assignToId;
        merged['issuedImage'] = issuedImage;
        merged['issuedSignature'] = issuedSignature;
        merged['issuedSignDate'] = DateTime.now().toIso8601String();
      case ModuleKind.toolboxTalk:
        merged['activityGroupId'] = activityGroupId;
        merged['activityId'] = activityId;
        merged['talkType'] = int.tryParse(checklistValue) ?? checklistValue;
        merged['assignUserRoleId'] = assignUserRoleId;
        merged['assignToId'] = assignToId;
        merged['workPermitNo'] = workPermitNo;
        merged['company'] = company;
        merged['contractorId'] = contractorId;
        merged['supervisorId'] = supervisorId;
        merged['workDate'] = workDateOnly;
        merged['workTime'] = workTime;
        merged['date'] = dateOnly;
        merged['time'] = time;
        merged['issuedBy'] = merged['issuedBy'] ?? merged['issuedId'];
      case ModuleKind.walkAndTalk:
        merged['activityGroupId'] = activityGroupId;
        merged['activityId'] = activityId;
        merged['observationAction'] = checklistValue;
        merged['selectedUserId'] = assignUserRoleId;
        merged['assignTo'] = assignToId;
        merged['summary'] = summary;
        merged['issuedDate'] = isoDate;
      case ModuleKind.workPermit:
        merged['activityGroupId'] = activityGroupId;
        merged['activityId'] = activityId;
        merged['permitId'] = permitId;
        merged['startDate'] = dateOnly;
        merged['endDate'] = endDateOnly;
        merged['startTime'] = time;
        merged['endTime'] = endTime;
        merged['issuedDate'] = isoDate;
      default:
        break;
    }
  }
}
