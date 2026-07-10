import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/project_users.dart';

/// Toolbox Talk wizard form — mirrors MobileWeb create-toolboxtalk.
class ToolboxTalkFormState {
  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  int talkType = 0;
  int projectId = 0;
  int assignUserRoleId = 0;
  int assignToId = 0;
  String workPermitNo = '';
  String company = '';
  int contractorId = 0;
  int supervisorId = 0;
  DateTime workDate = DateTime.now();
  String workTime = FormDateTime.formatTime(DateTime.now());
  String issuedSignature = '';
  int issuedBy = 0;

  String get checklistLabel =>
      ChecklistConstants.labelForValue(
        ChecklistConstants.toolboxTalkChecklists,
        talkType,
      );

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    talkType = ProjectUsers.asInt(item['talkType']);
    projectId = ProjectUsers.asInt(item['projectId']);
    assignUserRoleId = ProjectUsers.asInt(item['assignUserRoleId']);
    assignToId = ProjectUsers.asInt(item['assignToId']);
    workPermitNo = item['workPermitNo']?.toString() ?? '';
    company = item['company']?.toString() ?? '';
    contractorId = ProjectUsers.asInt(item['contractorId']);
    supervisorId = ProjectUsers.asInt(item['supervisorId']);
    issuedBy = ProjectUsers.asInt(item['issuedBy'] ?? item['issuedId']);
    issuedSignature = item['issuedSignature']?.toString() ?? '';

    final parsedWorkDate = DateTime.tryParse(item['workDate']?.toString() ?? '');
    if (parsedWorkDate != null) {
      workDate = parsedWorkDate;
    }
    final rawWorkTime = item['workTime']?.toString();
    if (rawWorkTime != null && rawWorkTime.isNotEmpty) {
      workTime = rawWorkTime;
    }
  }

  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (talkType <= 0) return 'Checklist is required';
      case 2:
        if (projectId <= 0) return 'Project scope is required';
        if (assignUserRoleId <= 0) return 'User Type is required';
        if (assignToId <= 0) return 'Assign To is required';
        if (workPermitNo.trim().isEmpty) return 'Work Permit Number is required';
        if (company.trim().isEmpty) return 'Name of Company is required';
        if (contractorId <= 0) return 'Contractor is required';
        if (supervisorId <= 0) return 'Supervisor is required';
        if (FormDateTime.isFuture(workDate, workTime)) {
          return 'Date and time cannot be in the future';
        }
      case 3:
        if (issuedSignature.trim().isEmpty || issuedSignature == 'abcd') {
          return 'Initial signature is required';
        }
    }
    return null;
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    Map<String, dynamic>? existing,
  }) {
    final now = DateTime.now();
    final workDateOnly =
        '${workDate.year.toString().padLeft(4, '0')}-${workDate.month.toString().padLeft(2, '0')}-${workDate.day.toString().padLeft(2, '0')}';

    final merged = existing != null && id > 0
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{
            'id': 0,
            'isDraft': false,
            'isDelete': false,
            'isRead': false,
            'description': '',
            'topic': '',
            'remarks': '',
            'location': '',
          };

    merged
      ..['id'] = id
      ..['activityGroupId'] = activityGroupId
      ..['activityId'] = activityId
      ..['talkType'] = talkType
      ..['projectId'] = projectId
      ..['assignUserRoleId'] = assignUserRoleId
      ..['assignToId'] = assignToId
      ..['workPermitNo'] = workPermitNo.trim()
      ..['company'] = company.trim()
      ..['contractorId'] = contractorId
      ..['supervisorId'] = supervisorId
      ..['workDate'] = workDateOnly
      ..['workTime'] = workTime
      ..['date'] = workDateOnly
      ..['time'] = workTime
      ..['issuedBy'] = issuedBy > 0 ? issuedBy : userId
      ..['issuedId'] = issuedBy > 0 ? issuedBy : userId
      ..['issuedSignature'] = issuedSignature
      ..['issuedDate'] = id > 0
          ? (merged['issuedDate'] ?? now.toIso8601String())
          : now.toIso8601String()
      ..['isRead'] = false;

    return merged;
  }
}
