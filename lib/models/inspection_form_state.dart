import 'package:insafehands/utils/project_users.dart';

/// Inspection create/edit state — mirrors MobileWeb edit-inspection.
class InspectionFormState {
  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  String observationAction = '';

  bool isApplicable = false;
  int subContractorId = 0;
  String subContractorReason = '';
  String subContractorAttach = '';

  int projectId = 0;
  String conditions = '';
  int hazards = 0;
  int hazardType = 0;
  int inspectionType = 0;
  String location = '';
  String observation = '';
  DateTime date = DateTime.now();
  String time = _formatTime(DateTime.now());
  int riskExposure = 0;
  int riskSecurity = 0;
  int likelihood = 0;
  int riskLevel = 0;
  DateTime expectDate = DateTime.now();
  String expectTime = _formatTime(DateTime.now());
  String action = '';
  String assignTo = '';
  int seId = 0;
  int siId = 0;

  String issuedImages = '';
  String issuedSignature = '';

  static const observationOptions = [
    'EHS Inspection',
    'Committee Walkdown',
    'Client Observations',
  ];

  static const conditionOptions = [
    'Unsafe Act',
    'Unsafe Condition',
  ];

  static const assignToOptions = ['SE', 'SI'];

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
    observationAction = item['observationAction']?.toString() ?? '';

    isApplicable = item['isApplicable'] == true ||
        item['isApplicable']?.toString().toLowerCase() == 'true';
    subContractorId = ProjectUsers.asInt(item['subContractorId']);
    subContractorReason = item['subContractorReason']?.toString() ?? '';
    subContractorAttach = item['subContractorAttach']?.toString() ?? '';

    projectId = ProjectUsers.asInt(item['projectId']);
    conditions = item['conditions']?.toString() ?? '';
    hazards = ProjectUsers.asInt(item['hazards']);
    hazardType = ProjectUsers.asInt(item['hazardType']);
    inspectionType = ProjectUsers.asInt(item['inspectionType']);
    location = item['location']?.toString() ?? '';
    observation = item['observation']?.toString() ?? '';

    final parsedDate = _parseDate(item['date']);
    if (parsedDate != null) date = parsedDate;
    final rawTime = item['time']?.toString();
    if (rawTime != null && rawTime.isNotEmpty) time = rawTime;

    riskExposure = ProjectUsers.asInt(item['riskExposure']);
    riskSecurity = ProjectUsers.asInt(item['riskSecurity']);
    likelihood = ProjectUsers.asInt(item['likelihood']);
    riskLevel = ProjectUsers.asInt(item['riskLevel']);

    final parsedExpect = _parseDate(item['expectDate']);
    if (parsedExpect != null) expectDate = parsedExpect;
    final rawExpectTime = item['expectTime']?.toString();
    if (rawExpectTime != null && rawExpectTime.isNotEmpty) {
      expectTime = rawExpectTime;
    }

    action = item['action']?.toString() ?? '';
    assignTo = item['assignTo']?.toString() ?? '';
    seId = ProjectUsers.asInt(item['seId']);
    siId = ProjectUsers.asInt(item['siId']);
    issuedImages = AttachmentMedia.resolveValue(item['issuedImages']) ??
        AttachmentMedia.resolveValue(item['issuedImage']) ??
        AttachmentMedia.resolveValue(item['attach']) ??
        '';
    issuedSignature =
        AttachmentMedia.resolveValue(item['issuedSignature']) ?? '';
  }

  /// Mirrors MobileWeb backup `onRoskChange` (rate product → level min/max).
  void recomputeRiskLevel(List<Map<String, dynamic>> riskLevels) {
    final exposures = riskLevels.where((e) => '${e['type']}' == '1');
    final severities = riskLevels.where((e) => '${e['type']}' == '2');
    final likelihoods = riskLevels.where((e) => '${e['type']}' == '3');
    final levels = riskLevels.where((e) => '${e['type']}' == '4').toList();

    double rateOf(Iterable<Map<String, dynamic>> items, int id) {
      if (id <= 0) return 1;
      for (final item in items) {
        if (ProjectUsers.asInt(item['id']) == id) {
          return double.tryParse(item['rate']?.toString() ?? '') ?? 1;
        }
      }
      return 1;
    }

    if (riskExposure <= 0 || riskSecurity <= 0 || likelihood <= 0) {
      riskLevel = 0;
      return;
    }

    final rate = rateOf(exposures, riskExposure) *
        rateOf(severities, riskSecurity) *
        rateOf(likelihoods, likelihood);

    for (final level in levels) {
      final min = ProjectUsers.asInt(level['min']);
      final max = ProjectUsers.asInt(level['max']);
      if (rate >= min && rate <= max) {
        riskLevel = ProjectUsers.asInt(level['id']);
        return;
      }
    }
    riskLevel = 0;
  }

  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (observationAction.trim().isEmpty) return 'Observation is required';
      case 2:
        // Applicable / Not Applicable always set; if applicable need contractor.
        if (isApplicable && subContractorId <= 0) {
          return 'Subcontractor is required';
        }
      case 3:
        if (projectId <= 0) return 'Project Name is required';
        if (conditions.trim().isEmpty) {
          return 'Unsafe Act / Unsafe Condition is required';
        }
        if (hazards <= 0) return 'Hazards is required';
        if (hazardType <= 0) return 'Hazards Type is required';
        if (inspectionType <= 0) return 'Inspection Type is required';
        if (location.trim().isEmpty) return 'Exact Location of Worksite is required';
        if (observation.trim().isEmpty) return 'Observation is required';
        if (riskExposure <= 0) return 'Risk Exposure is required';
        if (riskSecurity <= 0) return 'Risk Severity is required';
        if (likelihood <= 0) return 'Risk Likelihood is required';
        if (riskLevel <= 0) return 'Risk Level is required';
        if (assignTo.trim().isEmpty) return 'Assign To is required';
        if (assignTo == 'SE' && seId <= 0) return 'Site Engineer is required';
        if (siId <= 0) return 'Area Incharge is required';
      case 4:
        if (issuedImages.trim().isEmpty) return 'Attachment is required';
        if (issuedSignature.trim().isEmpty || issuedSignature == 'abcd') {
          return 'Initials are required';
        }
    }
    return null;
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    Map<String, dynamic>? existing,
  }) {
    final merged = existing != null && id > 0
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{
            'id': 0,
            'isDelete': false,
            'isDraft': false,
          };

    final now = DateTime.now().toIso8601String();
    String textOrEmpty(dynamic value) {
      final text = value?.toString() ?? '';
      return text;
    }

    merged
      ..['id'] = id
      ..['activityGroupId'] = activityGroupId
      ..['activityId'] = activityId
      ..['observationAction'] = observationAction
      ..['isApplicable'] = isApplicable
      ..['subContractorIsApplicable'] = isApplicable
      ..['subContractorId'] = isApplicable ? subContractorId : 0
      ..['subContractorReason'] = isApplicable ? subContractorReason.trim() : ''
      ..['subContractorAttach'] = isApplicable ? subContractorAttach : ''
      ..['projectId'] = projectId
      ..['conditions'] = conditions
      ..['hazards'] = hazards
      ..['hazardType'] = hazardType
      ..['inspectionType'] = inspectionType
      ..['location'] = location.trim()
      ..['observation'] = observation.trim()
      ..['date'] = _dateOnly(date)
      ..['time'] = time
      ..['riskExposure'] = riskExposure
      ..['riskSecurity'] = riskSecurity
      ..['likelihood'] = likelihood
      ..['riskLevel'] = riskLevel
      ..['expectDate'] = _dateOnly(expectDate)
      ..['expectTime'] = expectTime
      ..['action'] = action.trim()
      ..['assignTo'] = assignTo
      ..['seId'] = assignTo == 'SE' ? seId : 0
      ..['siId'] = siId
      ..['issuedImages'] = issuedImages
      // MobileWeb form "attach" is UI-only; API stores the photo in issuedImages.
      // Do not duplicate the base64 payload (causes upload failures).
      ..['attach'] = ''
      ..['issuedSignature'] = issuedSignature
      ..['issuedSignDatetime'] = textOrEmpty(merged['issuedSignDatetime']).isEmpty
          ? now
          : merged['issuedSignDatetime']
      ..['issuedBy'] = ProjectUsers.asInt(merged['issuedBy']) > 0
          ? merged['issuedBy']
          : userId
      ..['status'] = (merged['status']?.toString().trim().isNotEmpty ?? false)
          ? merged['status']
          : 'New'
      ..['approvedDate'] = merged['approvedDate'] ?? now
      ..['approvedBy'] = ProjectUsers.asInt(merged['approvedBy'])
      ..['approveComment'] = textOrEmpty(merged['approveComment'])
      ..['approvedSignature'] = textOrEmpty(merged['approvedSignature'])
      ..['approverdImage'] = textOrEmpty(merged['approverdImage'])
      ..['actionBy'] = ProjectUsers.asInt(merged['actionBy'])
      ..['actionDate'] = textOrEmpty(merged['actionDate'])
      ..['actionSignature'] = textOrEmpty(merged['actionSignature'])
      ..['actionDesciption'] = textOrEmpty(merged['actionDesciption'])
      ..['actionAttach'] = textOrEmpty(merged['actionAttach'])
      ..['isDraft'] = false
      ..['isDelete'] = false;

    return merged;
  }
}
