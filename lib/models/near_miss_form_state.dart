import 'package:insafehands/utils/project_users.dart';

/// Near Miss create/edit state — mirrors MobileWeb `edit-incident`.
class NearMissFormState {
  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  String incidentAction = 'Near Miss';

  bool isApplicableSubContractor = false;
  int subContractorId = 0;
  String subContractorReason = '';
  String subContractorAttachment = '';

  bool isApplicableWorker = false;
  int workerId = 0;
  String workerReason = '';
  String workerAttachment = '';

  int projectId = 0;
  /// Issued To — stores the **role id** (MobileWeb `selectedUserId`).
  int selectedUserId = 0;
  int assignToId = 0;
  String location = '';
  DateTime date = DateTime.now();
  String time = _formatTime(DateTime.now());
  String issue = '';
  String concern = '';
  String improvement = '';

  String images = '';
  String signature = '';

  static const incidentOptions = ['Near Miss'];

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    incidentAction = item['incidentAction']?.toString().trim().isNotEmpty == true
        ? item['incidentAction'].toString()
        : 'Near Miss';

    isApplicableSubContractor = item['isApplicableSubContractor'] == true ||
        item['isApplicableSubContractor']?.toString().toLowerCase() == 'true';
    subContractorId = ProjectUsers.asInt(item['subContractorId']);
    subContractorReason = item['subContractorReason']?.toString() ?? '';
    subContractorAttachment =
        item['subContractorAttachment']?.toString() ?? '';

    isApplicableWorker = item['isApplicableWorker'] == true ||
        item['isApplicableWorker']?.toString().toLowerCase() == 'true';
    workerId = ProjectUsers.asInt(item['workerId']);
    workerReason = item['workerReason']?.toString() ?? '';
    workerAttachment = item['workerAttachment']?.toString() ?? '';

    projectId = ProjectUsers.asInt(item['projectId']);
    selectedUserId = ProjectUsers.asInt(item['selectedUserId']);
    assignToId = ProjectUsers.asInt(item['assignToId']);
    location = item['location']?.toString() ?? '';

    final parsedDate = _parseDate(item['date']);
    if (parsedDate != null) date = parsedDate;
    final rawTime = item['time']?.toString();
    if (rawTime != null && rawTime.isNotEmpty) time = rawTime;

    issue = item['issue']?.toString() ??
        item['description']?.toString() ??
        '';
    concern = item['concern']?.toString() ?? '';
    improvement = item['improvement']?.toString() ??
        item['action']?.toString() ??
        '';

    images = item['images']?.toString() ?? '';
    signature = item['signature']?.toString() ?? '';
  }

  /// Returns null when valid, otherwise an error message.
  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (incidentAction.trim().isEmpty) return 'Select Incident is required';
      case 2:
        if (isApplicableSubContractor && subContractorId <= 0) {
          return 'Subcontractor is required';
        }
        if (isApplicableWorker && workerId <= 0) {
          return 'Workmen is required';
        }
      case 3:
        if (projectId <= 0) return 'Project Name is required';
        if (selectedUserId <= 0) return 'Issued To is required';
        if (assignToId <= 0) return 'Choose User is required';
        if (location.trim().isEmpty) return 'Location is required';
        if (issue.trim().isEmpty) return 'What Happened is required';
        if (concern.trim().isEmpty) return 'What I have done is required';
        if (improvement.trim().isEmpty) {
          return 'Suggestion for improvement is required';
        }
        final today = DateTime.now();
        final minDate = DateTime(today.year, today.month, today.day)
            .subtract(const Duration(days: 3));
        final maxDate = DateTime(today.year, today.month, today.day);
        final d = DateTime(date.year, date.month, date.day);
        if (d.isBefore(minDate) || d.isAfter(maxDate)) {
          return 'Date must be within the last 3 days';
        }
      case 4:
        if (images.trim().isEmpty) return 'Attachment is required';
        if (signature.trim().isEmpty || signature == 'abcd') {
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
            'status': 0,
            'actionUserId': 0,
            'actionUserSignature': '',
            'actionUserComment': '',
          };

    final now = DateTime.now().toIso8601String();
    final existingIssuedId = ProjectUsers.asInt(merged['issuedId']);
    final existingSignDate = merged['signDate']?.toString();
    final existingCreatedBy = merged['createdBy']?.toString();

    merged
      ..['id'] = id
      ..['projectId'] = projectId
      ..['activityGroupId'] = activityGroupId
      ..['activityId'] = activityId
      ..['incidentAction'] = incidentAction
      ..['selectedUserId'] = selectedUserId
      ..['assignToId'] = assignToId
      ..['issuedId'] =
          isNew ? userId : (existingIssuedId > 0 ? existingIssuedId : userId)
      ..['date'] = _dateOnly(date)
      ..['time'] = time
      ..['location'] = location.trim()
      ..['issue'] = issue.trim()
      ..['concern'] = concern.trim()
      ..['improvement'] = improvement.trim()
      ..['description'] = issue.trim()
      ..['action'] = improvement.trim()
      ..['isApplicableSubContractor'] = isApplicableSubContractor
      ..['subContractorId'] =
          isApplicableSubContractor ? subContractorId : 0
      ..['subContractorReason'] = subContractorReason.trim()
      ..['subContractorAttachment'] = subContractorAttachment
      ..['isApplicableWorker'] = isApplicableWorker
      ..['workerId'] = isApplicableWorker ? workerId : 0
      ..['workerReason'] = workerReason.trim()
      ..['workerAttachment'] = workerAttachment
      ..['images'] = images
      ..['signature'] = signature.isEmpty ? 'abcd' : signature
      ..['signDate'] = isNew ||
              existingSignDate == null ||
              existingSignDate.isEmpty
          ? now
          : existingSignDate
      ..['isDraft'] = false
      ..['isDelete'] = false
      ..['status'] = ProjectUsers.asInt(merged['status'])
      ..['createdBy'] = isNew ||
              existingCreatedBy == null ||
              existingCreatedBy.isEmpty
          ? userId.toString()
          : existingCreatedBy
      ..['updatedBy'] = userId.toString();

    return merged;
  }
}
