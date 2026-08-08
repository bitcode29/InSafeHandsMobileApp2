import 'package:flutter/material.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';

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

/// Dashboard metric modules — matches MobileWeb DashboardCards order.
const dashboardModuleStrip = [
  ModuleKind.safetyImprovement,
  ModuleKind.inspection,
  ModuleKind.workPermit,
  ModuleKind.nearMiss,
  ModuleKind.toolboxTalk,
  ModuleKind.suggestion,
  ModuleKind.walkAndTalk,
  ModuleKind.fieldService,
];

/// Checklist submission-history modules (excludes incident / inspection).
const checklistHistoryModules = [
  ModuleKind.suggestion,
  ModuleKind.toolboxTalk,
  ModuleKind.workPermit,
  ModuleKind.walkAndTalk,
  ModuleKind.fieldService,
  ModuleKind.safetyImprovement,
];

extension ModuleKindChecklistQuery on ModuleKind {
  String get checklistQueryValue => switch (this) {
        ModuleKind.suggestion => 'suggestion',
        ModuleKind.toolboxTalk => 'tbt',
        ModuleKind.workPermit => 'ptw',
        ModuleKind.walkAndTalk => 'walk-and-talk',
        ModuleKind.fieldService => 'fse',
        ModuleKind.safetyImprovement => 'sis',
        ModuleKind.nearMiss => 'near-miss',
        ModuleKind.inspection => 'inspection',
      };

  static ModuleKind? fromChecklistQuery(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return switch (value.trim().toLowerCase()) {
      'suggestion' => ModuleKind.suggestion,
      'tbt' || 'toolbox-talk' || 'toolboxtalk' => ModuleKind.toolboxTalk,
      'ptw' || 'work-permit' || 'workpermit' => ModuleKind.workPermit,
      'walk-and-talk' || 'walkandtalk' => ModuleKind.walkAndTalk,
      'field-service' || 'fieldservice' || 'fse' => ModuleKind.fieldService,
      'safety-improvement' ||
      'safetyimprovement' ||
      'sis' =>
        ModuleKind.safetyImprovement,
      'near-miss' || 'nearmiss' => ModuleKind.nearMiss,
      'inspection' => ModuleKind.inspection,
      _ => null,
    };
  }

  /// Route to open after a module is created or updated from a create form.
  String get postSaveRoute {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return switch (this) {
      ModuleKind.suggestion ||
      ModuleKind.toolboxTalk ||
      ModuleKind.workPermit ||
      ModuleKind.walkAndTalk ||
      ModuleKind.fieldService ||
      ModuleKind.safetyImprovement =>
        '/home/checklist?module=$checklistQueryValue&r=$stamp',
      ModuleKind.nearMiss => '/home/incident?r=$stamp',
      ModuleKind.inspection => '/home/inspections?r=$stamp',
    };
  }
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

  /// Work Permit uses `Permit/byId/{id}`; other modules use `/GetById/`.
  String getByIdPath(int id) => switch (this) {
        ModuleKind.workPermit => '$apiBase${AppConfig.permitByIdPath}$id',
        _ => '$apiBase${AppConfig.getByIdPath}$id',
      };

  /// Modules that should re-fetch the full record when opening view/edit.
  bool get fetchRecordOnOpen =>
      this == ModuleKind.walkAndTalk ||
      this == ModuleKind.workPermit ||
      this == ModuleKind.inspection ||
      this == ModuleKind.nearMiss ||
      this == ModuleKind.toolboxTalk ||
      this == ModuleKind.fieldService ||
      this == ModuleKind.safetyImprovement;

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
      return WorkPermitHistory.actionLabel(item, userId);
    }
    if (usesEditViewHistoryAction) {
      final isRead = _historyIsRead(item);
      final creatorId = _historyCreatorId(item);
      return !isRead && creatorId == userId ? 'Edit' : 'View';
    }

    return switch (this) {
      ModuleKind.fieldService => _fieldServiceActionLabel(item, userId),
      ModuleKind.safetyImprovement =>
        _safetyImprovementActionLabel(item, userId),
      ModuleKind.nearMiss => _nearMissActionLabel(item),
      ModuleKind.inspection => _inspectionActionLabel(item, userId),
      _ => historyStatusLabel(item),
    };
  }

  /// Whether tapping the card should open the edit form (MobileWeb [onEdit]).
  bool historyOpensEdit(Map<String, dynamic> item, int userId) {
    if (this == ModuleKind.workPermit) {
      return WorkPermitHistory.opensEdit(item, userId);
    }
    if (usesEditViewHistoryAction) {
      final isRead = _historyIsRead(item);
      final creatorId = _historyCreatorId(item);

      return switch (this) {
        ModuleKind.suggestion => isRead || creatorId == userId,
        ModuleKind.toolboxTalk => !isRead && creatorId == userId,
        ModuleKind.walkAndTalk => !isRead && creatorId == userId,
        _ => false,
      };
    }

    return switch (this) {
      ModuleKind.fieldService => _fieldServiceOpensEdit(item, userId),
      ModuleKind.safetyImprovement => _safetyImprovementOpensEdit(item, userId),
      ModuleKind.inspection => _inspectionOpensEdit(item),
      _ => false,
    };
  }

  /// Area In-charge / EHS / other role approval action (not SE edit).
  bool historyOpensApproval(Map<String, dynamic> item, int userId) {
    if (this == ModuleKind.workPermit) {
      return WorkPermitHistory.opensApproval(item, userId);
    }
    if (this == ModuleKind.inspection) {
      return _inspectionOpensAction(item);
    }
    return false;
  }

  static bool _inspectionOpensEdit(Map<String, dynamic> item) {
    final status = _itemStatusText(item);
    // Rejected returns to edit wizard; New/Pending/Approved use action+readonly view.
    return status == 'Rejected';
  }

  static bool _inspectionOpensAction(Map<String, dynamic> item) {
    final status = _itemStatusText(item);
    return status == 'New' || status == 'Pending' || status == 'Approved';
  }

  String get approveRoute => '$listRoute/approve';

  String approveRouteFor(int id) => '$listRoute/approve/$id';

  static int _itemStatusCode(Map<String, dynamic> item) {
    return int.tryParse(item['status']?.toString() ?? '') ?? -1;
  }

  static String _itemStatusText(Map<String, dynamic> item) {
    return item['status']?.toString() ?? '';
  }

  static String _fieldServiceActionLabel(
    Map<String, dynamic> item,
    int userId,
  ) {
    final status = _itemStatusCode(item);
    // List is view-only — no Edit CTA (create wizard remains for Create New).
    if (status == 3) return 'Rejected';
    if (status == 2) return 'Approved';
    if (status == 1) return 'Pending For Approval';
    return 'View';
  }

  static bool _fieldServiceOpensEdit(Map<String, dynamic> item, int userId) {
    return false;
  }

  static String _safetyImprovementActionLabel(
    Map<String, dynamic> item,
    int userId,
  ) {
    final status = _itemStatusText(item);
    final assignUserId =
        int.tryParse(item['assignUserId']?.toString() ?? '') ?? 0;
    final assuedUserId =
        int.tryParse(item['assuedUserId']?.toString() ?? '') ?? 0;

    if ((assignUserId == userId || assuedUserId == userId) &&
        status == 'New') {
      return 'Take Action';
    }
    if (status == 'Pending') return 'Pending for Approval';
    if (status == 'Approved') return 'Approved';
    if (status == 'Rejected') return 'Rejected';
    return 'View';
  }

  static bool _safetyImprovementOpensEdit(
    Map<String, dynamic> item,
    int userId,
  ) {
    final status = _itemStatusText(item);
    final assuedUserId =
        int.tryParse(item['assuedUserId']?.toString() ?? '') ?? 0;
    return assuedUserId == userId && status == 'New';
  }

  static String _nearMissActionLabel(Map<String, dynamic> item) {
    return switch (_itemStatusCode(item)) {
      0 => 'Pending for Approval',
      1 => 'Approved',
      2 => 'Rejected',
      _ => 'View',
    };
  }

  static String _inspectionActionLabel(Map<String, dynamic> item, int userId) {
    final status = _itemStatusText(item);
    final siId = int.tryParse(item['siId']?.toString() ?? '') ?? 0;
    final seId = int.tryParse(item['seId']?.toString() ?? '') ?? 0;
    final issuedBy = int.tryParse(item['issuedBy']?.toString() ?? '') ?? 0;

    if ((siId == userId || seId == userId || issuedBy == userId) &&
        status == 'New') {
      final issuedName = item['issuedName']?.toString().trim();
      if (issuedName != null && issuedName.isNotEmpty) {
        return 'Raised by $issuedName';
      }
      return 'Take Action';
    }
    if (status == 'Pending') return 'Pending for Approval';
    if (status == 'Approved') return 'Approved';
    if (status == 'Rejected') return 'Rejected';
    return 'View';
  }

  /// Status label for modules that still show approval workflow text.
  String historyStatusLabel(Map<String, dynamic> item) {
    if (item['isDraft'] == true) return 'Draft';

    return switch (this) {
      ModuleKind.fieldService => _fieldServiceActionLabel(item, 0),
      ModuleKind.safetyImprovement => _safetyImprovementActionLabel(item, 0),
      ModuleKind.nearMiss => _nearMissActionLabel(item),
      ModuleKind.inspection => _inspectionActionLabel(item, 0),
      _ => _genericStatusLabel(item),
    };
  }

  static String _genericStatusLabel(Map<String, dynamic> item) {
    final status = _itemStatusText(item);
    if (status.isNotEmpty && status != 'null') return status;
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

  /// Creator id used for delete permission (MobileWeb history delete rules).
  int historyCreatorId(Map<String, dynamic> item) {
    return switch (this) {
      // Suggestion / Near Miss: `issuedId == userData.id`
      ModuleKind.suggestion || ModuleKind.nearMiss =>
        ProjectUsers.asInt(item['issuedId'] ?? item['issuedBy']),
      // SIS: `assuedUserId == userData.id`
      ModuleKind.safetyImprovement =>
        ProjectUsers.asInt(item['assuedUserId'] ?? item['issuedBy']),
      // Work Permit: `closerId == userData.id`
      ModuleKind.workPermit => ProjectUsers.asInt(
          item['closerId'] ?? item['issuedBy'] ?? item['seId'],
        ),
      // TBT / W&T / FSE / Inspection: `issuedBy == userData.id`
      _ => ProjectUsers.asInt(item['issuedBy'] ?? item['issuedId']),
    };
  }

  /// Only the record creator can delete from submission history
  /// (and only when the role also has Delete — gated by callers).
  bool canDeleteHistory(Map<String, dynamic> item, int userId) {
    if (userId <= 0) return false;
    final creatorId = historyCreatorId(item);
    return creatorId > 0 && creatorId == userId;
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
        ModuleKind.fieldService => 'Site Name',
        ModuleKind.safetyImprovement => 'Safety Issue',
        ModuleKind.nearMiss => 'Incident Description',
        ModuleKind.inspection => 'Observation',
      };

  String get secondaryFieldLabel => switch (this) {
        ModuleKind.suggestion => 'Suggestion for Improvement',
        ModuleKind.toolboxTalk => 'Key Points',
        ModuleKind.workPermit => 'Company / Notes',
        ModuleKind.walkAndTalk => 'Action Taken',
        ModuleKind.fieldService => 'Line Manager',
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
        ModuleKind.fieldService => item['siteName']?.toString() ?? '',
        ModuleKind.safetyImprovement => item['description']?.toString() ?? '',
        ModuleKind.nearMiss => () {
          for (final key in ['description', 'issue', 'concern']) {
            final text = item[key]?.toString().trim() ?? '';
            if (text.isNotEmpty) return text;
          }
          return '';
        }(),
        ModuleKind.inspection => item['observation']?.toString() ?? '',
      };

  String secondaryValueFromItem(Map<String, dynamic> item) => switch (this) {
        ModuleKind.suggestion => item['improvement']?.toString() ?? '',
        ModuleKind.toolboxTalk => item['remarks']?.toString() ?? '',
        ModuleKind.walkAndTalk => item['action']?.toString() ?? '',
        ModuleKind.workPermit => item['company']?.toString() ?? '',
        ModuleKind.fieldService => item['lineManagerName']?.toString() ?? '',
        ModuleKind.safetyImprovement => item['improvement']?.toString() ?? '',
        ModuleKind.nearMiss => () {
          for (final key in ['action', 'improvement']) {
            final text = item[key]?.toString().trim() ?? '';
            if (text.isNotEmpty) return text;
          }
          return '';
        }(),
        ModuleKind.inspection => item['action']?.toString() ?? '',
      };

  int projectIdFromItem(Map<String, dynamic> item) {
    final value = item['projectId'];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Display name for who the record was initiated/assigned for.
  String initiatedForLabel(Map<String, dynamic> item) {
    String read(String key) {
      final value = item[key]?.toString().trim() ?? '';
      return value.isEmpty ? '' : value;
    }

    for (final key in const ['assignToName', 'assignUserName']) {
      final value = read(key);
      if (value.isNotEmpty) return value;
    }

    // Inspection: assignTo is role code SE/SI; person names are seName/siName.
    final assignTo = read('assignTo').toUpperCase();
    if (assignTo == 'SE' && read('seName').isNotEmpty) return read('seName');
    if (assignTo == 'SI' && read('siName').isNotEmpty) return read('siName');

    for (final key in const ['seName', 'siName']) {
      final value = read(key);
      if (value.isNotEmpty) return value;
    }
    return '-';
  }

  /// Read-only detail rows for the view screen.
  List<MapEntry<String, String>> viewDetailFields(Map<String, dynamic> item) {
    String read(String key) {
      final value = item[key];
      if (value == null || value.toString().isEmpty) return '-';
      return value.toString();
    }

    String firstNonEmpty(List<String> keys) {
      for (final key in keys) {
        final value = read(key);
        if (value != '-') return value;
      }
      return '-';
    }

    String narrative(String Function() prefer, List<String> keys) {
      final preferred = prefer().trim();
      if (preferred.isNotEmpty) return preferred;
      return firstNonEmpty(keys);
    }

    // SIS Take Action / View — MobileWeb Show-Safety-Improvement + create fields.
    if (this == ModuleKind.safetyImprovement) {
      return [
        MapEntry('ID', read('id')),
        MapEntry('Status', read('status')),
        MapEntry('Project Name', firstNonEmpty(const ['projectName'])),
        MapEntry('Segment', read('segment')),
        MapEntry(
          'Date',
          firstNonEmpty(const [
            'date',
            'creatdDate',
            'issuedDate',
            'createdDate',
          ]),
        ),
        MapEntry('Time', read('time')),
        MapEntry(
          'Issued To',
          firstNonEmpty(const ['assignDesignation', 'userRoleName']),
        ),
        MapEntry(
          'Chosen User',
          firstNonEmpty(const ['assignUserName', 'assignToName']),
        ),
        MapEntry('Location', read('location')),
        MapEntry(
          'Safety Issue',
          narrative(
            () => primaryValueFromItem(item),
            const ['description', 'issue', 'concern'],
          ),
        ),
        MapEntry(
          'Recommended Action',
          narrative(
            () => secondaryValueFromItem(item),
            const ['improvement', 'action', 'recommendedAction'],
          ),
        ),
        MapEntry('Initiated for', initiatedForLabel(item)),
        MapEntry(
          'Initiated by',
          firstNonEmpty(const [
            'assuedUserName',
            'issuedUserName',
            'issuedName',
            'createdBy',
            'seName',
          ]),
        ),
      ];
    }

    final common = <MapEntry<String, String>>[
      MapEntry('ID', read('id')),
      MapEntry('Location', read('location')),
      MapEntry('Project', read('projectName')),
      if (this == ModuleKind.workPermit) ...[
        MapEntry(
          'Initiated for Area Incharge',
          firstNonEmpty(const ['siName']),
        ),
        MapEntry(
          'Initiated for Ehs Incharge',
          firstNonEmpty(const ['ehsInchargeName']),
        ),
        MapEntry(
          'Initiated By',
          firstNonEmpty(const [
            'seName',
            'issuedName',
            'assuedUserName',
            'createdBy',
          ]),
        ),
      ] else if (this == ModuleKind.toolboxTalk) ...[
        MapEntry(
          'Type',
          ChecklistConstants.labelForValue(
            ChecklistConstants.toolboxTalkChecklists,
            ProjectUsers.asInt(item['talkType']),
          ),
        ),
        MapEntry(
          'Initiated for',
          firstNonEmpty(const [
            'assignUserName',
            'assignToName',
            'supervisorName',
          ]),
        ),
        MapEntry(
          'Initiated by',
          firstNonEmpty(const [
            'issuedUserName',
            'issuedName',
            'assuedUserName',
            'createdBy',
            'seName',
          ]),
        ),
      ] else ...[
        MapEntry('Initiated for', initiatedForLabel(item)),
        MapEntry(
          'Initiated by',
          firstNonEmpty(const [
            'issuedUserName',
            'issuedName',
            'assuedUserName',
            'createdBy',
            'seName',
          ]),
        ),
      ],
      MapEntry(
        'Date',
        firstNonEmpty(const ['date', 'creatdDate', 'issuedDate', 'createdDate']),
      ),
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
        MapEntry('Work permit no.', read('workPermitNo')),
        MapEntry('Company', read('company')),
        MapEntry('Contractor', read('contractorName')),
        MapEntry('Supervisor', read('supervisorName')),
        MapEntry('Work date', read('workDate')),
        MapEntry('Work time', read('workTime')),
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
      ModuleKind.inspection => [
        MapEntry('Status', read('status')),
        MapEntry('Time', read('time')),
        MapEntry('Checklist', read('observationAction')),
        MapEntry('Activity group', read('activityGroupName')),
        MapEntry('Activity', read('activityName')),
        MapEntry(
          'Subcontractor',
          item['isApplicable'] == true ? 'Applicable' : 'Not Applicable',
        ),
        MapEntry('Unsafe Act / Condition', read('conditions')),
        MapEntry('Hazards', read('hazardsName')),
        MapEntry('Hazards type', read('hazardTypeName')),
        MapEntry('Inspection type', read('inspectionTypeName')),
        MapEntry('Observation', read('observation')),
        MapEntry('Risk exposure', read('riskExposureName')),
        MapEntry('Risk severity', read('riskSecurityName')),
        MapEntry('Risk likelihood', read('likelihoodName')),
        MapEntry('Risk level', read('riskLevelName')),
        MapEntry('Expected closure date', read('expectDate')),
        MapEntry('Expected closure time', read('expectTime')),
        MapEntry('Action', read('action')),
        MapEntry(
          'Assign to',
          () {
            final assignTo = read('assignTo').toUpperCase();
            if (assignTo == 'SE') return 'Site Engineer';
            if (assignTo == 'SI') return 'Area Incharge';
            return read('assignTo');
          }(),
        ),
        MapEntry('Site Engineer', read('seName')),
        MapEntry('Area Incharge', read('siName')),
      ],
      ModuleKind.nearMiss => [
        MapEntry('Status', read('status')),
        MapEntry('Time', read('time')),
        MapEntry(
          'Description',
          () {
            for (final key in ['description', 'issue', 'concern']) {
              final value = read(key);
              if (value != '-') return value;
            }
            return '-';
          }(),
        ),
        MapEntry(
          'Action',
          () {
            for (final key in ['action', 'improvement']) {
              final value = read(key);
              if (value != '-') return value;
            }
            return '-';
          }(),
        ),
      ],
      ModuleKind.fieldService => LotoFormState.isLotoRecord(item)
          ? [
              MapEntry('Status', () {
                final s = ProjectUsers.asInt(item['status']);
                return switch (s) {
                  1 => 'Open',
                  2 => 'Closed',
                  3 => 'Expired',
                  _ => read('status'),
                };
              }()),
              MapEntry('Checklist', read('observationAction')),
              MapEntry('Project', read('projectName')),
              MapEntry('Equipment', read('equipment')),
              MapEntry('Customer Name & Area', read('area')),
              MapEntry('Description', read('description')),
              MapEntry(
                'Posted LOTO Instruction',
                item['instruction'] == true ? 'Yes' : 'No',
              ),
              MapEntry(
                'Others',
                item['others'] == true ? 'Yes' : 'No',
              ),
              if (item['others'] == true)
                MapEntry('Others Description', read('othersDescription')),
              MapEntry('Line Manager', read('lineManagerName')),
              MapEntry('Permit Issuer', read('issuer')),
              MapEntry('Issuer Position', read('issuerPosition')),
              MapEntry('Other measures', read('otherMeasures')),
            ]
          : [
              MapEntry('Status', () {
                final s = ProjectUsers.asInt(item['status']);
                return switch (s) {
                  0 => 'New',
                  1 => 'Pending',
                  2 => 'Approved',
                  3 => 'Rejected',
                  _ => read('status'),
                };
              }()),
              MapEntry('Time', read('time')),
              MapEntry('Site Name', read('siteName')),
              MapEntry('Checklist', read('observationAction')),
              MapEntry('Activity group', read('activityGroupName')),
              MapEntry('Activity', read('activityName')),
              MapEntry('Line Manager', read('lineManagerName')),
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
    final dateOnly =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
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
          'date': dateOnly,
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
          'issuedBy': userId,
          'date': dateOnly,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
          'checkListMaps': <Map<String, dynamic>>[],
          'activityGroupId': 0,
          'activityId': 0,
          'assignToId': 0,
          'lineManagerId': 0,
          'status': 0,
        },
      ModuleKind.safetyImprovement => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'description': primary,
          'improvement': secondary,
          'issuedId': userId,
          'assuedUserId': userId,
          'date': dateOnly,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
          'status': 'New',
          'createdBy': userId.toString(),
          'updatedBy': userId.toString(),
          'approvedDate': date,
          'approveComment': '',
          'approvedSignature': '',
          'approverdImage': '',
          'assignImages': '',
          'assuedImages': '',
          'assignSignDate': date,
          'assuedSignDate': date,
          'assignSignature': 'abcd',
          'assuedSignature': 'abcd',
          'assignDescription': '',
          'assuedDescription': '',
          'assignUserLocation': '',
          'assuedUserLocation': '',
          'activityGroupId': 0,
          'activityId': 0,
          'observationAction': '',
          'segment': '',
          'assignUserId': 0,
          'safetyImprovmentMaps': <Map<String, dynamic>>[],
        },
      ModuleKind.nearMiss => {
          'id': 0,
          'projectId': projectId,
          'location': location,
          'issue': primary,
          'concern': primary,
          'improvement': secondary.isNotEmpty ? secondary : primary,
          'description': primary,
          'action': secondary,
          'images': '',
          'signature': '',
          'issuedId': userId,
          'assignToId': 0,
          'selectedUserId': 0,
          'activityGroupId': 0,
          'activityId': 0,
          'incidentAction': 'Near Miss',
          'date': dateOnly,
          'time': time,
          'isDraft': isDraft,
          'isDelete': false,
          'isApplicableSubContractor': false,
          'subContractorId': 0,
          'subContractorReason': '',
          'subContractorAttachment': '',
          'isApplicableWorker': false,
          'workerId': 0,
          'workerReason': '',
          'workerAttachment': '',
          'signDate': date,
          'status': 0,
          'createdBy': userId.toString(),
          'updatedBy': userId.toString(),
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
        merged['issue'] = primary;
        merged['concern'] = primary;
        merged['improvement'] =
            secondary.isNotEmpty ? secondary : primary;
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
