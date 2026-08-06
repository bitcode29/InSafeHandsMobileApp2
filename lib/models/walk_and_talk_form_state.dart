import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/project_users.dart';

/// One Observation Area row — mirrors MobileWeb `ObservationItem`.
class WalkTalkObservationItem {
  WalkTalkObservationItem({
    required this.id,
    required this.typeId,
    required this.name,
    this.status = 0,
    this.remark = '',
    bool? showRemark,
  }) : showRemark = showRemark ?? remark.trim().isNotEmpty;

  final int id;
  final int typeId;
  final String name;
  int status;
  String remark;

  /// UI-only: whether the optional remark textarea is shown.
  bool showRemark;

  factory WalkTalkObservationItem.fromApi(Map<String, dynamic> raw) {
    return WalkTalkObservationItem(
      id: ProjectUsers.asInt(raw['id']),
      typeId: ProjectUsers.asInt(raw['typeId']),
      name: raw['name']?.toString() ?? 'Area',
      status: 0,
      remark: '',
    );
  }

  WalkTalkObservationItem copy() => WalkTalkObservationItem(
        id: id,
        typeId: typeId,
        name: name,
        status: status,
        remark: remark,
        showRemark: showRemark,
      );
}

/// Walk & Talk create/edit state — mirrors MobileWeb `walkandtalk`.
class WalkAndTalkFormState {
  static const statusOptions = [
    (label: 'NA', value: 0, score: 0),
    (label: 'Below', value: 1, score: 1),
    (label: 'Avg', value: 2, score: 2),
    (label: 'Acceptable', value: 3, score: 3),
  ];

  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  /// Checklist value — `'1'` Walk & talk, `'0'` Areas (`areaType` / `observationAction`).
  String observationAction = '';

  int projectId = 0;
  int selectedUserId = 0;
  int assignTo = 0;

  DateTime issuedDate = FormDateTime.dateOnly(DateTime.now());
  DateTime assignDate =
      FormDateTime.dateOnly(DateTime.now()).add(const Duration(days: 1));
  DateTime? targetStartDate;
  DateTime? targetEndDate;
  DateTime? expectedClosureDate;

  int siemensNoOfPersons = 0;
  int siemensPersonHours = 0;
  int thirdPartyNoOfPersons = 0;
  int thirdPartyPersonHours = 0;
  int contractorNoOfPersons = 0;
  int contractorPersonHours = 0;
  String summary = '';

  List<WalkTalkObservationItem> observationItems = [];

  String issuedImage = '';
  String signature = '';

  String get checklistLabel {
    final label = ChecklistConstants.labelForValue(
      ChecklistConstants.walkAndTalkChecklists,
      observationAction,
    );
    if (label.isEmpty) return 'Walk & Talk Checklist';
    return '$label Checklist';
  }

  int get totalObservationScore {
    var total = 0;
    for (final item in observationItems) {
      for (final opt in statusOptions) {
        if (opt.value == item.status) {
          total += opt.score;
          break;
        }
      }
    }
    return total;
  }

  static String _isoDate(DateTime? dt) {
    if (dt == null) return '';
    return DateTime(dt.year, dt.month, dt.day).toUtc().toIso8601String();
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return FormDateTime.dateOnly(value);
    final parsed = DateTime.tryParse(value.toString());
    return parsed == null ? null : FormDateTime.dateOnly(parsed);
  }

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    observationAction = _normalizeChecklistValue(
      item['areaType'] ?? item['observationAction'],
    );

    projectId = ProjectUsers.asInt(item['projectId']);
    selectedUserId = ProjectUsers.asInt(item['selectedUserId']);
    assignTo = ProjectUsers.asInt(item['assignTo'] ?? item['assignToId']);

    issuedDate = _parseDate(item['issuedDate']) ?? issuedDate;
    assignDate = _parseDate(item['assignDate']) ?? assignDate;
    targetStartDate = _parseDate(item['targetStartDate']);
    targetEndDate = _parseDate(item['targetEndDate']);
    expectedClosureDate = _parseDate(item['expectedClosureDate']);

    siemensNoOfPersons = ProjectUsers.asInt(item['siemensNoOfPersons']);
    siemensPersonHours = ProjectUsers.asInt(item['siemensPersonHours']);
    thirdPartyNoOfPersons = ProjectUsers.asInt(item['thirdPartyNoOfPersons']);
    thirdPartyPersonHours = ProjectUsers.asInt(item['thirdPartyPersonHours']);
    contractorNoOfPersons = ProjectUsers.asInt(item['contractorNoOfPersons']);
    contractorPersonHours = ProjectUsers.asInt(item['contractorPersonHours']);
    summary = item['summary']?.toString() ?? '';

    issuedImage = item['issuedImage']?.toString() ?? '';
    signature = (item['signature'] ?? item['issuedSignature'])?.toString() ?? '';
  }

  static String _normalizeChecklistValue(dynamic raw) {
    if (raw == true || raw?.toString().toLowerCase() == 'true') return '1';
    if (raw == false || raw?.toString().toLowerCase() == 'false') return '0';
    final s = raw?.toString().trim() ?? '';
    return s;
  }

  void applyObservationMap(List? observationMap) {
    if (observationMap == null || observationMap.isEmpty) return;
    for (final item in observationItems) {
      for (final raw in observationMap) {
        if (raw is! Map) continue;
        if (ProjectUsers.asInt(raw['observationAreaId']) == item.id) {
          item.status = ProjectUsers.asInt(raw['status']);
          item.remark = raw['remark']?.toString() ?? '';
          item.showRemark = item.remark.trim().isNotEmpty;
          break;
        }
      }
    }
  }

  void setObservationAreas(List<Map<String, dynamic>> allAreas) {
    final typeKey = observationAction.trim();
    final filtered = allAreas.where((a) {
      final typeId = ProjectUsers.asInt(a['typeId']);
      return typeId.toString() == typeKey ||
          a['typeId']?.toString() == typeKey;
    }).toList();
    observationItems = filtered
        .map(WalkTalkObservationItem.fromApi)
        .map((e) => e.copy())
        .toList();
  }

  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (observationAction.trim().isEmpty) return 'Checklist is required';
      case 2:
        if (projectId <= 0) return 'Project scope is required';
        if (selectedUserId <= 0) return 'User Type is required';
        if (assignTo <= 0) return 'Assign To is required';
        final today = FormDateTime.dateOnly(DateTime.now());
        final minDate = today.subtract(const Duration(days: 3));
        final start = FormDateTime.dateOnly(issuedDate);
        if (start.isBefore(minDate) || start.isAfter(today)) {
          return 'Start date must be today or within the previous 3 days';
        }
        final end = FormDateTime.dateOnly(assignDate);
        if (!end.isAfter(start)) {
          return 'End date must be after start date';
        }
        if (targetStartDate != null) {
          final targetStart = FormDateTime.dateOnly(targetStartDate!);
          if (!targetStart.isAfter(start)) {
            return 'Target start date must be after start date';
          }
          if (targetEndDate != null) {
            final targetEnd = FormDateTime.dateOnly(targetEndDate!);
            if (!targetEnd.isAfter(targetStart)) {
              return 'Target end date must be after target start date';
            }
            if (expectedClosureDate != null) {
              final closure = FormDateTime.dateOnly(expectedClosureDate!);
              if (!closure.isAfter(targetEnd)) {
                return 'Expected closure date must be after target end date';
              }
            }
          }
        }
        if (targetEndDate != null && targetStartDate == null) {
          return 'Select target start date before target end date';
        }
        if (expectedClosureDate != null && targetEndDate == null) {
          return 'Select target end date before expected closure date';
        }
        if (siemensNoOfPersons < 0) {
          return 'Inomotics person count is required';
        }
        if (siemensPersonHours < 0) {
          return 'Inomotics person hours is required';
        }
      case 3:
        if (signature.trim().isEmpty || signature == 'abcd') {
          return 'Initials are required';
        }
    }
    return null;
  }

  Map<String, dynamic> buildPayload({required int userId}) {
    final totalHours = siemensPersonHours +
        thirdPartyPersonHours +
        contractorPersonHours;

    return {
      'id': id,
      'projectId': projectId,
      'activityId': activityId,
      'activityGroupId': activityGroupId,
      'issuedBy': userId,
      'issuedDate': _isoDate(issuedDate),
      'assignTo': assignTo,
      'selectedUserId': selectedUserId,
      'contractualEndDate': DateTime.now().toUtc().toIso8601String(),
      'expectedClosureDate': _isoDate(expectedClosureDate),
      'signature': signature,
      'issuedImage': issuedImage,
      'assignDate': _isoDate(assignDate),
      'siemensNoOfPersons': siemensNoOfPersons,
      'thirdPartyNoOfPersons': thirdPartyNoOfPersons,
      'contractorNoOfPersons': contractorNoOfPersons,
      'isRead': false,
      'isDraft': false,
      'isDelete': false,
      'siemensPersonHours': siemensPersonHours,
      'thirdPartyPersonHours': thirdPartyPersonHours,
      'contractorPersonHours': contractorPersonHours,
      'targetStartDate': _isoDate(targetStartDate),
      'targetEndDate': _isoDate(targetEndDate),
      'totalNoManHoursWork': totalHours,
      'areaType': observationAction,
      'observationAction': observationAction,
      'totalObservation': totalObservationScore,
      'summary': summary.trim(),
      'observationMap': observationItems
          .map(
            (item) => {
              'walkTalkId': observationAction,
              'observationAreaId': item.id,
              'status': item.status,
              'remark': item.remark,
            },
          )
          .toList(),
    };
  }
}
