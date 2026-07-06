import 'package:flutter/material.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/work_permit_constants.dart';

/// Checklist / incident / inspection modules that support Create New.
enum ModuleKind {
  suggestion,
  toolboxTalk,
  workPermit,
  walkAndTalk,
  fieldService,
  safetyImprovement,
  nearMiss,
  inspection,
}

extension ModuleKindX on ModuleKind {
  String get title => switch (this) {
        ModuleKind.suggestion => 'EHS Suggestion',
        ModuleKind.toolboxTalk => 'Toolbox Talk',
        ModuleKind.workPermit => 'Work Permit',
        ModuleKind.walkAndTalk => 'Walk & Talk',
        ModuleKind.fieldService => 'Field Service Employees',
        ModuleKind.safetyImprovement => 'Safety Improvement Slip',
        ModuleKind.nearMiss => 'Near Miss',
        ModuleKind.inspection => 'EHS Inspection',
      };

  String get subtitle => switch (this) {
        ModuleKind.suggestion => 'Create and track safety suggestions',
        ModuleKind.toolboxTalk => 'Create and review toolbox talks',
        ModuleKind.workPermit => 'Manage permits to work',
        ModuleKind.walkAndTalk => 'Record walk and talk observations',
        ModuleKind.fieldService => 'Field service employee checklists',
        ModuleKind.safetyImprovement => 'Raise and track safety improvements',
        ModuleKind.nearMiss => 'Report near miss incidents',
        ModuleKind.inspection => 'Create EHS inspections',
      };

  IconData get icon => switch (this) {
        ModuleKind.suggestion => Icons.lightbulb_outline_rounded,
        ModuleKind.toolboxTalk => Icons.handyman_outlined,
        ModuleKind.workPermit => Icons.assignment_outlined,
        ModuleKind.walkAndTalk => Icons.record_voice_over_outlined,
        ModuleKind.fieldService => Icons.support_agent_outlined,
        ModuleKind.safetyImprovement => Icons.health_and_safety_outlined,
        ModuleKind.nearMiss => Icons.car_crash_outlined,
        ModuleKind.inspection => Icons.visibility_outlined,
      };

  String get listRoute => switch (this) {
        ModuleKind.suggestion => '/home/suggestion',
        ModuleKind.toolboxTalk => '/home/toolbox-talk',
        ModuleKind.workPermit => '/home/work-permit',
        ModuleKind.walkAndTalk => '/home/walk-and-talk',
        ModuleKind.fieldService => '/home/field-service',
        ModuleKind.safetyImprovement => '/home/safety-improvement',
        ModuleKind.nearMiss => '/home/incident',
        ModuleKind.inspection => '/home/inspections',
      };

  String get createRoute => '$listRoute/create';

  String viewRoute(int id) => '$listRoute/view/$id';

  String getByIdPath(int id) => '$apiBase${AppConfig.getByIdPath}$id';

  /// Walk & Talk and Work Permit re-fetch the full record before edit (MobileWeb).
  bool get fetchRecordOnOpen =>
      this == ModuleKind.walkAndTalk || this == ModuleKind.workPermit;

  /// Compact label under top icons (Auth0App style).
  String get shortName => switch (this) {
        ModuleKind.suggestion => 'Suggestion',
        ModuleKind.toolboxTalk => 'TBT',
        ModuleKind.workPermit => 'PTW',
        ModuleKind.walkAndTalk => 'Walk & Talk',
        ModuleKind.fieldService => 'FSE',
        ModuleKind.safetyImprovement => 'SIS',
        ModuleKind.nearMiss => 'Near Miss',
        ModuleKind.inspection => 'Inspection',
      };

  /// Suggestion, TBT, Walk & Talk, and Work Permit use extended create forms.
  bool get usesExtendedCreateForm => switch (this) {
        ModuleKind.suggestion => true,
        ModuleKind.toolboxTalk => true,
        ModuleKind.walkAndTalk => true,
        _ => false,
      };

  /// Suggestion, TBT, Walk & Talk, and Work Permit use Edit/View on history cards.
  bool get usesEditViewHistoryAction => switch (this) {
        ModuleKind.suggestion => true,
        ModuleKind.toolboxTalk => true,
        ModuleKind.walkAndTalk => true,
        ModuleKind.workPermit => true,
        _ => false,
      };

  /// Creator field used for Edit/View logic in submission history.
  String get historyCreatorField => switch (this) {
        ModuleKind.suggestion => 'issuedId',
        _ => 'issuedBy',
      };

  /// Button label — matches MobileWeb history templates.
  String historyActionLabel(Map<String, dynamic> item, int userId) {
    if (this == ModuleKind.workPermit) {
      return _workPermitOpensEdit(item, userId) ? 'Edit' : 'View';
    }
    if (!usesEditViewHistoryAction) {
      return historyStatusLabel(item);
    }

    final isRead = _historyIsRead(item);
    final creatorId = _historyCreatorId(item);
    return !isRead && creatorId == userId ? 'Edit' : 'View';
  }

  /// Whether tapping the card should open the edit form (MobileWeb [onEdit]).
  bool historyOpensEdit(Map<String, dynamic> item, int userId) {
    if (this == ModuleKind.workPermit) {
      return _workPermitOpensEdit(item, userId);
    }
    if (!usesEditViewHistoryAction) return false;

    final isRead = _historyIsRead(item);
    final creatorId = _historyCreatorId(item);

    return switch (this) {
      ModuleKind.suggestion => isRead || creatorId == userId,
      ModuleKind.toolboxTalk => !isRead && creatorId == userId,
      ModuleKind.walkAndTalk => isRead || creatorId == userId,
      _ => false,
    };
  }

  static bool _workPermitOpensEdit(Map<String, dynamic> item, int userId) {
    final seId = int.tryParse(item['seId']?.toString() ?? '') ?? 0;
    final status = int.tryParse(item['status']?.toString() ?? '') ?? 0;
    return seId == userId && (status <= 2 || status == 4);
  }

  /// Status label for modules that still show approval workflow text.
  String historyStatusLabel(Map<String, dynamic> item) {
    final status = item['status']?.toString();
    if (status != null && status.isNotEmpty && status != 'null') {
      return status;
    }
    if (item['isDraft'] == true) return 'Draft';
    return 'Pending for Approval';
  }

  static bool _historyIsRead(Map<String, dynamic> item) {
    final value = item['isRead'];
    if (value == true) return true;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }

  static int _historyCreatorId(Map<String, dynamic> item) {
    final issuedBy = item['issuedBy'] ?? item['issuedId'];
    if (issuedBy is int) return issuedBy;
    return int.tryParse(issuedBy?.toString() ?? '') ?? 0;
  }

  /// Full history list path for [userId].
  String historyPath(int userId) => switch (this) {
        ModuleKind.suggestion => 'Suggestion/GetByUser/$userId/0',
        ModuleKind.toolboxTalk => 'ToolboxTalk/GetByUser/$userId/0',
        ModuleKind.workPermit => 'Permit/GetByUser/$userId/0',
        ModuleKind.walkAndTalk => 'WalkTalkArea/GetUserById/$userId/0',
        ModuleKind.fieldService => 'CheckListService/GetUserById/$userId/0',
        ModuleKind.safetyImprovement =>
          'SafetyImprovment/GetByUser/$userId/0/0',
        ModuleKind.nearMiss => 'NearMiss/GetByUser/$userId',
        ModuleKind.inspection => 'Inspection/GetByUser/$userId',
      };

  String get apiBase => switch (this) {
        ModuleKind.suggestion => AppConfig.suggestionUrl,
        ModuleKind.toolboxTalk => AppConfig.toolboxTalkUrl,
        ModuleKind.workPermit => AppConfig.permitUrl,
        ModuleKind.walkAndTalk => AppConfig.walkTalkAreaUrl,
        ModuleKind.fieldService => AppConfig.checkListServiceUrl,
        ModuleKind.safetyImprovement => AppConfig.safetyImprovementUrl,
        ModuleKind.nearMiss => AppConfig.nearMissUrl,
        ModuleKind.inspection => AppConfig.inspectionUrl,
      };

  String get primaryFieldLabel => switch (this) {
        ModuleKind.suggestion => 'Concern',
        ModuleKind.toolboxTalk => 'Topic / Description',
        ModuleKind.workPermit => 'Work Description',
        ModuleKind.walkAndTalk => 'Observation',
        ModuleKind.fieldService => 'Description',
        ModuleKind.safetyImprovement => 'Safety Issue',
        ModuleKind.nearMiss => 'Incident Description',
        ModuleKind.inspection => 'Observation',
      };

  String get secondaryFieldLabel => switch (this) {
        ModuleKind.suggestion => 'Improvement',
        ModuleKind.toolboxTalk => 'Key Points',
        ModuleKind.workPermit => 'Company / Notes',
        ModuleKind.walkAndTalk => 'Action Taken',
        ModuleKind.fieldService => 'Remarks',
        ModuleKind.safetyImprovement => 'Recommended Action',
        ModuleKind.nearMiss => 'Immediate Action',
        ModuleKind.inspection => 'Action Required',
      };

  String primaryValueFromItem(Map<String, dynamic> item) => switch (this) {
        ModuleKind.suggestion => item['concern']?.toString() ?? '',
        ModuleKind.toolboxTalk =>
          item['description']?.toString() ?? item['topic']?.toString() ?? '',
        ModuleKind.walkAndTalk => item['observation']?.toString() ?? '',
        ModuleKind.workPermit => item['description']?.toString() ?? '',
        ModuleKind.fieldService => item['description']?.toString() ?? '',
        ModuleKind.safetyImprovement => item['description']?.toString() ?? '',
        ModuleKind.nearMiss => item['description']?.toString() ?? '',
        ModuleKind.inspection => item['observation']?.toString() ?? '',
      };

  String secondaryValueFromItem(Map<String, dynamic> item) => switch (this) {
        ModuleKind.suggestion => item['improvement']?.toString() ?? '',
        ModuleKind.toolboxTalk => item['remarks']?.toString() ?? '',
        ModuleKind.walkAndTalk => item['action']?.toString() ?? '',
        ModuleKind.workPermit => item['company']?.toString() ?? '',
        ModuleKind.fieldService => item['remarks']?.toString() ?? '',
        ModuleKind.safetyImprovement => item['improvement']?.toString() ?? '',
        ModuleKind.nearMiss => item['action']?.toString() ?? '',
        ModuleKind.inspection => item['action']?.toString() ?? '',
      };

  int projectIdFromItem(Map<String, dynamic> item) {
    final value = item['projectId'];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Read-only detail rows for the view screen.
  List<MapEntry<String, String>> viewDetailFields(Map<String, dynamic> item) {
    String read(String key) {
      final value = item[key];
      if (value == null || value.toString().isEmpty) return '-';
      return value.toString();
    }

    final common = <MapEntry<String, String>>[
      MapEntry('ID', read('id')),
      MapEntry('Location', read('location')),
      MapEntry('Project', read('projectName')),
      MapEntry(
        'Initiated for',
        read('assignToName') == '-'
            ? read('assignUserName')
            : read('assignToName'),
      ),
      MapEntry('Initiated by', read('issuedName')),
      MapEntry('Date', read('date')),
    ];

    final specific = switch (this) {
      ModuleKind.suggestion => [
        MapEntry('Time', read('time')),
        MapEntry('Concern', read('concern')),
        MapEntry('Improvement', read('improvement')),
      ],
      ModuleKind.toolboxTalk => [
        MapEntry('Activity group', read('activityGroupName')),
        MapEntry('Activity', read('activityName')),
        MapEntry(
          'Checklist',
          ChecklistConstants.labelForValue(
            ChecklistConstants.toolboxTalkChecklists,
            item['talkType'],
          ),
        ),
        MapEntry('Work permit no.', read('workPermitNo')),
        MapEntry('Company', read('company')),
        MapEntry('Contractor', read('contractorName')),
        MapEntry('Supervisor', read('supervisorName')),
        MapEntry('Work date', read('workDate')),
        MapEntry('Work time', read('workTime')),
        MapEntry('Topic', read('topic')),
        MapEntry('Description', read('description')),
        MapEntry('Key points', read('remarks')),
      ],
      ModuleKind.walkAndTalk => [
        MapEntry('Activity group', read('activityGroupName')),
        MapEntry('Activity', read('activityName')),
        MapEntry(
          'Checklist',
          ChecklistConstants.labelForValue(
            ChecklistConstants.walkAndTalkChecklists,
            item['observationAction'],
          ),
        ),
        MapEntry('Observation', read('observation')),
        MapEntry('Action taken', read('action')),
        MapEntry('Summary', read('summary')),
      ],
      _ => [
        MapEntry(primaryFieldLabel, primaryValueFromItem(item)),
        MapEntry(secondaryFieldLabel, secondaryValueFromItem(item)),
      ],
    };

    return [...common, ...specific];
  }

  /// Builds API create payload from form values.
  Map<String, dynamic> buildPayload({
    required int userId,
    required int projectId,
    required String location,
    required String primary,
    required String secondary,
    required bool isDraft,
  }) {
    final now = DateTime.now();
    final date = now.toIso8601String();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return switch (this) {
      ModuleKind.suggestion => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'concern': primary,
          'improvement': secondary,
          'issuedId': userId,
          'issuedSignDate': date,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
          'jobNo': 0,
          'activityId': 0,
          'selectedRole': 0,
          'assignToId': 0,
          'issuedSignature': '',
          'issuedImage': '',
        },
      ModuleKind.workPermit => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'company': secondary,
          'issuedDate': date,
          'startDate': date,
          'endDate': date,
          'startTime': time,
          'endTime': time,
          'isDraft': isDraft,
          'isDelete': false,
          'activityId': 0,
          'activityGroupId': 0,
          'permitId': 0,
          'seId': userId,
          'closerId': userId,
          'supervisorId': 0,
          'subContractorId': 0,
          'status': isDraft ? 0 : 1,
          'seSignature': 'abcd',
          'seImage': 'abcd',
          'seSiteVerify': false,
          'seDate': date,
          'hazards': '',
          'otherPPE': '',
          'ppeProvided': '{}',
          'precautionsMaps': <Map<String, dynamic>>[],
          'isApplicableContractor': false,
          'noOfWorkers': 0,
          'isPPEs': false,
          'isConfirmed': false,
        },
      ModuleKind.toolboxTalk => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'topic': primary,
          'remarks': secondary,
          'issuedId': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
        },
      ModuleKind.walkAndTalk => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'observation': primary,
          'action': secondary,
          'issuedId': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
        },
      ModuleKind.fieldService => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'remarks': secondary,
          'issuedId': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
        },
      ModuleKind.safetyImprovement => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'improvement': secondary,
          'issuedId': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
        },
      ModuleKind.nearMiss => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'action': secondary,
          'issuedId': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
        },
      ModuleKind.inspection => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'observation': primary,
          'action': secondary,
          'issuedBy': userId,
          'date': date,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
          'activityId': 0,
          'activityGroupId': 0,
        },
    };
  }

  /// Merge form edits into an existing record for PUT /Update.
  Map<String, dynamic> mergePayload({
    Map<String, dynamic>? existing,
    required int userId,
    required int projectId,
    required String location,
    required String primary,
    required String secondary,
    required bool isDraft,
  }) {
    final recordId = existing == null ? 0 : _payloadId(existing['id']);
    if (recordId <= 0 || existing == null) {
      return buildPayload(
        userId: userId,
        projectId: projectId,
        location: location,
        primary: primary,
        secondary: secondary,
        isDraft: isDraft,
      );
    }

    final merged = Map<String, dynamic>.from(existing);
    merged['projectId'] = projectId;
    merged['location'] = location;
    merged['isDraft'] = isDraft;

    switch (this) {
      case ModuleKind.suggestion:
        merged['concern'] = primary;
        merged['improvement'] = secondary;
      case ModuleKind.toolboxTalk:
        merged['description'] = primary;
        merged['topic'] = primary;
        merged['remarks'] = secondary;
      case ModuleKind.walkAndTalk:
        merged['observation'] = primary;
        merged['action'] = secondary;
      case ModuleKind.workPermit:
        merged['description'] = primary;
        merged['company'] = secondary;
        merged['seId'] = merged['seId'] ?? userId;
        merged['closerId'] = merged['closerId'] ?? userId;
        merged['seSignature'] =
            (merged['seSignature']?.toString() ?? '').isEmpty
                ? 'abcd'
                : merged['seSignature'];
        merged['seImage'] = (merged['seImage']?.toString() ?? '').isEmpty
            ? 'abcd'
            : merged['seImage'];
        merged['hazards'] = merged['hazards'] ?? '';
        merged['otherPPE'] = merged['otherPPE'] ?? '';
        merged['ppeProvided'] = merged['ppeProvided'] ?? '{}';
        merged['precautionsMaps'] =
            merged['precautionsMaps'] ?? <Map<String, dynamic>>[];
        merged['status'] = isDraft ? 0 : 1;
      case ModuleKind.fieldService:
        merged['description'] = primary;
        merged['remarks'] = secondary;
      case ModuleKind.safetyImprovement:
        merged['description'] = primary;
        merged['improvement'] = secondary;
      case ModuleKind.nearMiss:
        merged['description'] = primary;
        merged['action'] = secondary;
      case ModuleKind.inspection:
        merged['observation'] = primary;
        merged['action'] = secondary;
    }

    return merged;
  }

  static int _payloadId(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
