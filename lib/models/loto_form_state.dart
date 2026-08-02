import 'package:insafehands/utils/loto_permit_util.dart';
import 'package:insafehands/utils/project_users.dart';

/// Additional acceptor row — MobileWeb `LotoAcceptor` / loto-acceptors-crud.
class LotoAcceptor {
  LotoAcceptor({
    this.id = 0,
    required this.name,
    this.company = '',
    this.personalLockAdd = '',
    this.personalLockRemove = '',
    this.signature = '',
    this.lotoPermitId = 0,
  });

  int id;
  String name;
  String company;
  String personalLockAdd;
  String personalLockRemove;
  String signature;
  int lotoPermitId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'company': company,
        'personalLockAdd': personalLockAdd,
        'personalLockRemove': personalLockRemove,
        'signature': signature,
        'lotoPermitId': lotoPermitId,
      };
}

/// Single Yes/No/N/A isolation checkpoint — MobileWeb `checklistMaps` row.
class LotoCheckItem {
  LotoCheckItem({
    this.id = 0,
    this.lotoPermitId = 0,
    required this.isolationsChecklistDetailId,
    this.isolationsChecklistId = 0,
    this.checklistTitle = '',
    required this.checkPoint,
    this.status = 0,
    this.remark = '',
    bool? showRemark,
  }) : showRemark = showRemark ?? remark.trim().isNotEmpty;

  int id;
  int lotoPermitId;
  int isolationsChecklistDetailId;
  int isolationsChecklistId;
  String checklistTitle;
  String checkPoint;

  /// Yes=1, No=2, N/A=0 (MobileWeb default).
  int status;
  String remark;
  bool showRemark;

  Map<String, dynamic> toJson() => {
        'id': id,
        'lotoPermitId': lotoPermitId,
        'isolationsChecklistDetailId': isolationsChecklistDetailId,
        'status': status,
        'remark': remark,
      };
}

/// Isolation accordion group (Work Precautions shape).
class LotoIsolationGroup {
  LotoIsolationGroup({
    this.id = 0,
    required this.type,
    this.section = 0,
    this.isolationsChecklistId = 0,
    this.freeTextField,
    List<LotoCheckItem>? checklistMaps,
  }) : checklistMaps = checklistMaps ?? [];

  int id;
  String type;
  int section;
  int isolationsChecklistId;

  /// When set (e.g. `otherMeasures`), group is a free-text box.
  String? freeTextField;
  List<LotoCheckItem> checklistMaps;

  bool get isFreeText => freeTextField != null && freeTextField!.isNotEmpty;
}

/// Form state for LOTO Permits-CS-FS create wizard (MobileWeb edit-loto-permit).
class LotoFormState {
  static const checklistName = 'LOTO Permits-CS-FS';
  static const fseChecklistName = 'Field Service Employee';
  static const recordTypeKey = '_recordType';
  static const recordTypeLoto = 'LOTO';
  static const recordTypeFse = 'FSE';

  static bool isLotoRecord(Map<String, dynamic> item) {
    final tagged = item[recordTypeKey]?.toString() ??
        item['recordType']?.toString() ??
        '';
    if (tagged.toUpperCase() == recordTypeLoto) return true;
    final action = item['observationAction']?.toString() ?? '';
    return action.contains('LOTO');
  }

  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  String observationAction = checklistName;
  String? activityGroupName;
  String? activityName;

  int projectId = 0;
  String? projectName;
  String equipment = '';
  String area = '';
  String description = '';
  bool instruction = false;
  bool others = false;
  String othersDescription = '';
  int lineManagerId = 0;
  String? lineManagerName;

  String otherMeasures = '';
  String attachment = '';

  int acceptorId = 0;
  String acceptorName = '';
  String acceptorPosition = '';
  String section2AcceptorSignature = '';
  DateTime? section2AcceptorDateTime;

  String issuer = '';
  String issuerPosition = '';
  String issuerSignature = '';
  DateTime? issueDateTime;

  bool addAcceptor = false;
  List<LotoAcceptor> acceptors = [];

  // Lifecycle sections 5–8
  bool enableSection5 = false;
  bool enableSection6 = false;
  bool enableSection7 = false;
  bool enableSection8 = false;
  String lockoutRemoved = '';
  String justification = '';
  String sec5IssuerApprovalSignature = '';
  DateTime? sec5IssuerApprovalDateTime;
  String sec5AreaOwnerApprovalSignature = '';
  DateTime? sec5AreaOwnerApprovalDateTime;
  String sec5AcceptorReisoSignature = '';
  DateTime? sec5AcceptorReisoDateTime;
  String sec5IssuerClosureSignature = '';
  DateTime? sec5IssuerClosureDateTime;
  /// UI-only Sec 5 Area Owner labels (not in API payload).
  String sec5AreaOwnerName = '';
  String sec5AreaOwnerPosition = '';
  String sec6AcceptorSignature = '';
  DateTime? sec6AcceptorDateTime;
  String sec7IssuerSignature = '';
  DateTime? sec7IssuerDateTime;
  String areaOwnerName = '';
  String areaOwnerPosition = '';
  String areaOwnerSignature = '';
  DateTime? areaOwnerDatetime;

  String? creatdDate;
  String? updatedDate;
  int createdUserId = 0;
  int status = 1;

  int isolationsChecklistId = 0;
  List<LotoIsolationGroup> isolationGroups = [];

  void applyActivity({
    required int activityGroupId,
    required int activityId,
    String? activityGroupName,
    String? activityName,
    String? observationAction,
  }) {
    this.activityGroupId = activityGroupId;
    this.activityId = activityId;
    this.activityGroupName = activityGroupName;
    this.activityName = activityName;
    this.observationAction =
        (observationAction?.trim().isNotEmpty == true)
            ? observationAction!.trim()
            : checklistName;
  }

  void bindAcceptorFromUser({
    required int userId,
    required String fullName,
    required String designation,
  }) {
    acceptorId = userId;
    acceptorName = fullName;
    if (acceptorPosition.trim().isEmpty) {
      acceptorPosition = designation;
    }
  }

  /// Map IsolationsChecklist API rows → UI tree (MobileWeb `mapIsolationsApiToTree`).
  void bindIsolationsTree(List<Map<String, dynamic>> rows) {
    final groups = <LotoIsolationGroup>[];
    for (var index = 0; index < rows.length; index++) {
      final item = rows[index];
      if (item['isDelete'] == true || item['isDelete'] == 1) continue;

      final groupId = ProjectUsers.asInt(item['id'] ?? item['Id']);
      final groupTitle = (item['title'] ??
              item['type'] ??
              item['Title'] ??
              item['Type'] ??
              'Isolation Group ${groupId > 0 ? groupId : index + 1}')
          .toString()
          .trim();
      final section = ProjectUsers.asInt(item['section'] ?? item['Section']);
      final children = item['details'] ??
          item['precautions'] ??
          item['Details'] ??
          item['Precautions'] ??
          const [];
      final maps = <LotoCheckItem>[];
      if (children is List) {
        for (final raw in children) {
          if (raw is! Map) continue;
          final child = Map<String, dynamic>.from(raw);
          final checkPoint = (child['title'] ??
                  child['precaution'] ??
                  child['Title'] ??
                  child['Precaution'] ??
                  child['checkPoint'] ??
                  '')
              .toString()
              .trim();
          if (checkPoint.isEmpty) continue;
          maps.add(
            LotoCheckItem(
              isolationsChecklistDetailId:
                  ProjectUsers.asInt(child['id'] ?? child['Id']),
              isolationsChecklistId: groupId,
              checklistTitle: groupTitle,
              checkPoint: checkPoint,
            ),
          );
        }
      }

      final freeText = _freeTextFieldFor(groupTitle);
      if (maps.isEmpty && freeText == null) continue;

      groups.add(
        LotoIsolationGroup(
          id: groupId,
          type: groupTitle,
          section: section,
          isolationsChecklistId: groupId,
          freeTextField: freeText,
          checklistMaps: maps,
        ),
      );
    }

    groups.sort(_compareGroups);
    if (!groups.any((g) => g.freeTextField == 'otherMeasures')) {
      groups.add(
        LotoIsolationGroup(
          type: 'Other measures/Observations/Additional information',
          section: 2,
          freeTextField: 'otherMeasures',
        ),
      );
      groups.sort(_compareGroups);
    }

    isolationGroups = groups;
    if (isolationsChecklistId <= 0) {
      for (final g in groups) {
        if (g.isolationsChecklistId > 0) {
          isolationsChecklistId = g.isolationsChecklistId;
          break;
        }
      }
      if (isolationsChecklistId <= 0) isolationsChecklistId = 1;
    }
  }

  /// Fallback: group IsolationsChecklistDetail rows by parent id.
  void bindIsolationsFromDetails(List<Map<String, dynamic>> details) {
    final byParent = <int, List<Map<String, dynamic>>>{};
    for (final d in details) {
      final parentId = ProjectUsers.asInt(
        d['isolationsChecklistId'] ?? d['IsolationsChecklistId'],
      );
      byParent.putIfAbsent(parentId, () => []).add(d);
    }

    final rows = <Map<String, dynamic>>[];
    byParent.forEach((parentId, children) {
      final title = (children.first['checklistTitle'] ??
              children.first['ChecklistTitle'] ??
              (parentId > 0
                  ? 'Isolation Group $parentId'
                  : 'Isolation Precautions'))
          .toString()
          .trim();
      rows.add({
        'id': parentId,
        'title': title,
        'type': title,
        'section': 2,
        'details': children,
      });
    });
    bindIsolationsTree(rows);
  }

  static String? _freeTextFieldFor(String title) {
    final t = title.toLowerCase();
    if (t.contains('other measures') ||
        t.contains('observation') ||
        t.contains('additional information')) {
      return 'otherMeasures';
    }
    return null;
  }

  static int _compareGroups(LotoIsolationGroup a, LotoIsolationGroup b) {
    final secDiff = a.section - b.section;
    if (secDiff != 0) return secDiff;
    if (a.freeTextField == 'otherMeasures') return 1;
    if (b.freeTextField == 'otherMeasures') return -1;
    return a.id - b.id;
  }

  /// PDF section mapping — MobileWeb `getPdfSection`.
  int pdfSectionOf(int index) {
    if (index < 0 || index >= isolationGroups.length) return 2;
    final title = isolationGroups[index].type.toLowerCase();
    if (title.contains('confirmation')) return 3;
    if (title.contains('end of intervention')) return 6;
    final s = isolationGroups[index].section;
    if (s >= 2 && s <= 8) return s;
    return 2;
  }

  int groupNumberInPdfSection(int index) {
    final pdf = pdfSectionOf(index);
    var count = 0;
    for (var k = 0; k <= index && k < isolationGroups.length; k++) {
      if (pdfSectionOf(k) == pdf) count++;
    }
    return count;
  }

  /// Isolations Checklist for stepper 2 — Yes/No groups 1–7 (API) + free-text 8.
  List<(int index, LotoIsolationGroup group)> step2IsolationEntries() {
    return _createDetailYesNoEntries();
  }

  /// Static/free-text Other measures row shown as point 8 on stepper 2.
  List<(int index, LotoIsolationGroup group)> step2FreeTextEntries() {
    final out = <(int, LotoIsolationGroup)>[];
    for (var i = 0; i < isolationGroups.length; i++) {
      if (isolationGroups[i].isFreeText) {
        out.add((i, isolationGroups[i]));
      }
    }
    return out;
  }

  /// Confirmation questions — Section 3 on stepper 4.
  List<(int index, LotoIsolationGroup group)> step4ConfirmationEntries() {
    final out = <(int, LotoIsolationGroup)>[];
    for (var i = 0; i < isolationGroups.length; i++) {
      if (isolationGroups[i].isFreeText) continue;
      if (pdfSectionOf(i) == 3) out.add((i, isolationGroups[i]));
    }
    return out;
  }

  /// End of intervention checklist — Section 6.
  List<(int index, LotoIsolationGroup group)> step5EndOfInterventionEntries() {
    final out = <(int, LotoIsolationGroup)>[];
    for (var i = 0; i < isolationGroups.length; i++) {
      if (isolationGroups[i].isFreeText) continue;
      if (pdfSectionOf(i) == 6) out.add((i, isolationGroups[i]));
    }
    return out;
  }

  /// Create-time Section 2 isolations — exclude Confirmation (3) / End of Intervention (6).
  List<(int index, LotoIsolationGroup group)> _createDetailYesNoEntries() {
    final out = <(int, LotoIsolationGroup)>[];
    for (var i = 0; i < isolationGroups.length; i++) {
      if (isolationGroups[i].isFreeText) continue;
      final pdf = pdfSectionOf(i);
      if (pdf == 3 || pdf == 6) continue;
      out.add((i, isolationGroups[i]));
    }
    return out;
  }

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    observationAction = item['observationAction']?.toString().trim().isNotEmpty ==
            true
        ? item['observationAction'].toString()
        : checklistName;
    activityGroupName = item['activityGroupName']?.toString();
    activityName = item['activityName']?.toString();
    projectId = ProjectUsers.asInt(
      item['projectId'] ??
          item['ProjectId'] ??
          (item['project'] is Map ? (item['project'] as Map)['id'] : null),
    );
    projectName = item['projectName']?.toString() ??
        item['ProjectName']?.toString() ??
        (item['project'] is Map
            ? (item['project'] as Map)['name']?.toString()
            : null);
    equipment = item['equipment']?.toString() ?? '';
    area = item['area']?.toString() ?? '';
    description = item['description']?.toString() ?? '';
    instruction = item['instruction'] == true || item['instruction'] == 1;
    others = item['others'] == true || item['others'] == 1;
    othersDescription = item['othersDescription']?.toString() ??
        item['OthersDescription']?.toString() ??
        '';
    lineManagerId = ProjectUsers.asInt(item['lineManager']);
    lineManagerName = item['lineManagerName']?.toString();
    otherMeasures = item['otherMeasures']?.toString() ?? '';
    attachment = (item['attachment'] ?? item['Attachment'])?.toString() ?? '';
    acceptorId = ProjectUsers.asInt(item['acceptorId']);
    acceptorName = item['acceptorName']?.toString() ?? '';
    acceptorPosition = item['acceptorPosition']?.toString() ?? '';
    section2AcceptorSignature =
        item['section2AcceptorSignature']?.toString() ?? '';
    section2AcceptorDateTime = parseLotoDate(item['section2AcceptorDateTime']);
    issuer = item['issuer']?.toString() ?? '';
    issuerPosition = item['issuerPosition']?.toString() ?? '';
    issuerSignature = item['issuerSignature']?.toString() ?? '';
    issueDateTime = parseLotoDate(item['issueDateTime']);
    isolationsChecklistId = ProjectUsers.asInt(item['isolationsChecklistId']);
    status = ProjectUsers.asInt(item['status']);
    if (status <= 0) status = 1;
    creatdDate = item['creatdDate']?.toString();
    updatedDate = item['updatedDate']?.toString();
    createdUserId =
        ProjectUsers.asInt(item['createdUserId'] ?? item['createdBy']);

    lockoutRemoved = item['lockoutRemoved']?.toString() ?? '';
    justification = item['justification']?.toString() ?? '';
    sec5IssuerApprovalSignature =
        item['sec5IssuerApprovalSignature']?.toString() ?? '';
    sec5IssuerApprovalDateTime =
        parseLotoDate(item['sec5IssuerApprovalDateTime']);
    sec5AreaOwnerApprovalSignature =
        item['sec5AreaOwnerApprovalSignature']?.toString() ?? '';
    sec5AreaOwnerApprovalDateTime =
        parseLotoDate(item['sec5AreaOwnerApprovalDateTime']);
    sec5AcceptorReisoSignature =
        item['sec5AcceptorReisoSignature']?.toString() ?? '';
    sec5AcceptorReisoDateTime =
        parseLotoDate(item['sec5AcceptorReisoDateTime']);
    sec5IssuerClosureSignature =
        item['sec5IssuerClosureSignature']?.toString() ?? '';
    sec5IssuerClosureDateTime =
        parseLotoDate(item['sec5IssuerClosureDateTime']);
    sec6AcceptorSignature = item['sec6AcceptorSignature']?.toString() ?? '';
    sec6AcceptorDateTime = parseLotoDate(item['sec6AcceptorDateTime']);
    sec7IssuerSignature = item['sec7IssuerSignature']?.toString() ?? '';
    sec7IssuerDateTime = parseLotoDate(item['sec7IssuerDateTime']);
    areaOwnerName = item['areaOwnerName']?.toString() ?? '';
    areaOwnerPosition = item['areaOwnerPosition']?.toString() ?? '';
    areaOwnerSignature = item['areaOwnerSignature']?.toString() ?? '';
    areaOwnerDatetime = parseLotoDate(item['areaOwnerDatetime']);

    enableSection5 = item['enableSection5'] == true;
    enableSection6 = item['enableSection6'] == true;
    enableSection7 = item['enableSection7'] == true;
    enableSection8 = item['enableSection8'] == true;

    final rawAcceptors = item['acceptors'] ?? item['Acceptors'];
    if (rawAcceptors is List) {
      acceptors = rawAcceptors.whereType<Map>().map((x) {
        final m = Map<String, dynamic>.from(x);
        return LotoAcceptor(
          id: ProjectUsers.asInt(m['id'] ?? m['Id']),
          name: (m['name'] ?? m['Name'] ?? '').toString(),
          company: (m['company'] ?? m['Company'] ?? '').toString(),
          personalLockAdd:
              (m['personalLockAdd'] ?? m['PersonalLockAdd'] ?? '').toString(),
          personalLockRemove: (m['personalLockRemove'] ??
                  m['personallockRemove'] ??
                  m['PersonalLockRemove'] ??
                  '')
              .toString(),
          signature: (m['signature'] ?? m['Signature'] ?? '').toString(),
          lotoPermitId: ProjectUsers.asInt(
            m['lotoPermitId'] ?? m['LotoPermitId'] ?? id,
          ),
        );
      }).toList();
      addAcceptor = acceptors.isNotEmpty;
    }

    final maps = item['checklistMaps'] ?? item['ChecklistMaps'];
    if (maps is List && maps.isNotEmpty) {
      mergeSavedChecklistMaps(
        maps.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
      );
    }

    _syncEnableFlagsFromLoadedData();
  }

  void mergeSavedChecklistMaps(List<Map<String, dynamic>> maps) {
    if (maps.isEmpty) return;
    if (isolationGroups.isEmpty) {
      final byTitle = <String, LotoIsolationGroup>{};
      for (final m in maps) {
        final title = (m['checklistTitle'] ??
                m['ChecklistTitle'] ??
                'Isolation Precautions')
            .toString()
            .trim();
        final group = byTitle.putIfAbsent(
          title,
          () => LotoIsolationGroup(type: title, section: 2),
        );
        final point =
            (m['checkPoint'] ?? m['CheckPoint'] ?? '').toString().trim();
        if (point.isEmpty) continue;
        group.checklistMaps.add(
          LotoCheckItem(
            id: ProjectUsers.asInt(m['id']),
            lotoPermitId: id,
            isolationsChecklistDetailId: ProjectUsers.asInt(
              m['isolationsChecklistDetailId'] ??
                  m['IsolationsChecklistDetailId'],
            ),
            checklistTitle: title,
            checkPoint: point,
            status: ProjectUsers.asInt(m['status'] ?? m['Status']),
            remark: (m['remark'] ?? m['Remark'] ?? '').toString(),
          ),
        );
      }
      isolationGroups =
          byTitle.values.where((g) => g.checklistMaps.isNotEmpty).toList();
      return;
    }

    final byDetail = <int, Map<String, dynamic>>{
      for (final m in maps)
        ProjectUsers.asInt(
          m['isolationsChecklistDetailId'] ?? m['IsolationsChecklistDetailId'],
        ): m,
    };
    for (final group in isolationGroups) {
      for (final item in group.checklistMaps) {
        final saved = byDetail[item.isolationsChecklistDetailId];
        if (saved == null) continue;
        item.id = ProjectUsers.asInt(saved['id']);
        item.lotoPermitId = id;
        item.status = ProjectUsers.asInt(saved['status'] ?? saved['Status']);
        item.remark = (saved['remark'] ?? saved['Remark'] ?? '').toString();
        item.showRemark = item.remark.trim().isNotEmpty;
      }
    }
  }

  void _syncEnableFlagsFromLoadedData() {
    if (!enableSection5) {
      enableSection5 = lockoutRemoved.trim().isNotEmpty ||
          justification.trim().isNotEmpty ||
          sec5IssuerApprovalSignature.trim().isNotEmpty ||
          sec5AreaOwnerApprovalSignature.trim().isNotEmpty ||
          sec5AcceptorReisoSignature.trim().isNotEmpty ||
          sec5IssuerClosureSignature.trim().isNotEmpty;
    }
    if (!enableSection6) {
      enableSection6 = sec6AcceptorSignature.trim().isNotEmpty;
    }
    if (!enableSection7) {
      enableSection7 = sec7IssuerSignature.trim().isNotEmpty;
    }
    if (!enableSection8) {
      areaOwnerName = '';
      areaOwnerPosition = '';
      areaOwnerSignature = '';
      areaOwnerDatetime = null;
    }
  }

  void prepareLifecycleEdit() {
    enableSection6 = true;
    enableSection7 = true;
    sec7IssuerSignature = '';
    // Fresh editable stamp — user can change date/time before signing.
    sec7IssuerDateTime = DateTime.now();
    sec6AcceptorDateTime ??= DateTime.now();
  }

  String? validateStep(int step, {bool frozen = false}) {
    if (frozen) return null;
    switch (step) {
      case 2:
        if (projectId <= 0) return 'Project is required (Section 1)';
        if (equipment.trim().isEmpty) {
          return 'Equipment is required (Section 1)';
        }
        if (area.trim().isEmpty) {
          return 'Customer Name & Area is required (Section 1)';
        }
        if (others && othersDescription.trim().isEmpty) {
          return 'Others description is required when Others is Yes (Section 1)';
        }
        if (lineManagerId <= 0) {
          return 'Line Manager is required (Section 1)';
        }
        if (attachment.trim().isEmpty) {
          return 'Attachment is required (Section 2)';
        }
        if (section2AcceptorSignature.trim().isEmpty) {
          return 'Permit Acceptor signature is required. Draw your signature and tap Save.';
        }
        return null;
      case 3:
        if (issuer.trim().isEmpty) {
          return 'Permit Issuer name is required (Section 3)';
        }
        return null;
      case 4:
        return validateLifecycle();
    }
    return null;
  }

  String? validateLifecycle() {
    if (sec6AcceptorDateTime == null) {
      return 'Date & time are required for Section 6';
    }
    if (sec6AcceptorSignature.trim().isEmpty) {
      return 'Permit Acceptor signature is required for Section 6';
    }
    if (sec7IssuerDateTime == null) {
      return 'Date & time are required for Section 7';
    }
    if (sec7IssuerSignature.trim().isEmpty) {
      return 'Permit Issuer signature is required for Section 7';
    }
    return null;
  }

  void setSection2Signature(String? dataUrl) {
    final value = dataUrl?.trim() ?? '';
    section2AcceptorSignature = value;
    section2AcceptorDateTime = value.isEmpty ? null : DateTime.now();
  }

  void setIssuerSignature(String? dataUrl) {
    final value = dataUrl?.trim() ?? '';
    issuerSignature = value;
    if (value.isEmpty) {
      issueDateTime = null;
    } else {
      issueDateTime ??= DateTime.now();
    }
  }

  String? _signedIso(String signature, DateTime? when) {
    if (signature.trim().isEmpty) return null;
    return (when ?? DateTime.now()).toUtc().toIso8601String();
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    required List<Map<String, dynamic>> projects,
    bool closePermit = false,
    bool lifecycleOnly = false,
  }) {
    String projectLabel = projectName ?? '';
    for (final project in projects) {
      if (ProjectUsers.asInt(project['id']) == projectId) {
        projectLabel = project['name']?.toString() ?? projectLabel;
        break;
      }
    }

    final maps = <Map<String, dynamic>>[];
    for (var gi = 0; gi < isolationGroups.length; gi++) {
      final group = isolationGroups[gi];
      if (group.isFreeText) continue;
      if (lifecycleOnly) {
        if (pdfSectionOf(gi) != 6) continue;
      } else if (pdfSectionOf(gi) == 6) {
        continue;
      }
      for (final item in group.checklistMaps) {
        maps.add({
          'id': item.id,
          'lotoPermitId': id,
          'isolationsChecklistDetailId': item.isolationsChecklistDetailId,
          'status': item.status,
          'remark': item.remark,
        });
      }
    }

    final firstGroupId = isolationsChecklistId > 0
        ? isolationsChecklistId
        : (isolationGroups.isNotEmpty
            ? (isolationGroups.first.isolationsChecklistId > 0
                ? isolationGroups.first.isolationsChecklistId
                : isolationGroups.first.id)
            : 1);

    final signedAt = section2AcceptorDateTime ?? DateTime.now();
    final issuerSignedAt = issueDateTime;
    final hasIssuerSign = issuerSignature.trim().isNotEmpty;
    final isEdit = id > 0;
    final sec5 = enableSection5;
    final sec6 = isEdit ? true : enableSection6;
    final sec7 = isEdit ? true : enableSection7;
    final sec8 = enableSection8;
    final resolvedStatus = closePermit
        ? LotoPermitStatus.closed.code
        : (isEdit ? status : LotoPermitStatus.open.code);

    final payload = <String, dynamic>{
      'id': id,
      'isolationsChecklistId': firstGroupId > 0 ? firstGroupId : 1,
      'activityId': activityId,
      'observationAction':
          observationAction.trim().isEmpty ? checklistName : observationAction,
      'projectId': projectId,
      'projectName': projectLabel,
      'equipment': equipment.trim(),
      'area': area.trim(),
      'description': description.trim(),
      'instruction': instruction,
      'others': others,
      'othersDescription': others ? othersDescription.trim() : '',
      'lineManager': lineManagerId,
      'lineManagerPosition': '',
      'lineManagerName': lineManagerName ?? '',
      'acceptorId': acceptorId > 0 ? acceptorId : userId,
      'acceptorPosition': acceptorPosition.trim(),
      'issuer': issuer.trim(),
      'issuerPosition': issuerPosition.trim(),
      'issuerSignature': hasIssuerSign ? issuerSignature : null,
      'attachment': attachment,
      'lockoutRemoved': sec5 ? lockoutRemoved.trim() : '',
      'justification': sec5 ? justification.trim() : '',
      'otherMeasures': otherMeasures.trim(),
      'status': resolvedStatus,
      'enableSection5': sec5,
      'enableSection6': sec6,
      'enableSection7': sec7,
      'enableSection8': sec8,
      'section2AcceptorSignature': section2AcceptorSignature,
      'section2AcceptorDateTime': signedAt.toUtc().toIso8601String(),
      'sec5IssuerApprovalSignature':
          sec5 && sec5IssuerApprovalSignature.trim().isNotEmpty
              ? sec5IssuerApprovalSignature
              : null,
      'sec5IssuerApprovalDateTime':
          sec5 ? _signedIso(sec5IssuerApprovalSignature, sec5IssuerApprovalDateTime) : null,
      'sec5AreaOwnerApprovalSignature':
          sec5 && sec5AreaOwnerApprovalSignature.trim().isNotEmpty
              ? sec5AreaOwnerApprovalSignature
              : null,
      'sec5AreaOwnerApprovalDateTime': sec5
          ? _signedIso(
              sec5AreaOwnerApprovalSignature, sec5AreaOwnerApprovalDateTime)
          : null,
      'sec5AcceptorReisoSignature':
          sec5 && sec5AcceptorReisoSignature.trim().isNotEmpty
              ? sec5AcceptorReisoSignature
              : null,
      'sec5AcceptorReisoDateTime':
          sec5 ? _signedIso(sec5AcceptorReisoSignature, sec5AcceptorReisoDateTime) : null,
      'sec5IssuerClosureSignature':
          sec5 && sec5IssuerClosureSignature.trim().isNotEmpty
              ? sec5IssuerClosureSignature
              : null,
      'sec5IssuerClosureDateTime':
          sec5 ? _signedIso(sec5IssuerClosureSignature, sec5IssuerClosureDateTime) : null,
      'sec6AcceptorSignature':
          sec6AcceptorSignature.trim().isNotEmpty ? sec6AcceptorSignature : null,
      'sec6AcceptorDateTime':
          _signedIso(sec6AcceptorSignature, sec6AcceptorDateTime),
      'sec7IssuerSignature':
          sec7IssuerSignature.trim().isNotEmpty ? sec7IssuerSignature : null,
      'sec7IssuerDateTime':
          _signedIso(sec7IssuerSignature, sec7IssuerDateTime),
      'areaOwner': 0,
      'areaOwnerName': sec8 ? areaOwnerName.trim() : '',
      'areaOwnerPosition':
          sec8 && areaOwnerName.trim().isNotEmpty ? areaOwnerPosition.trim() : '',
      'acceptorSignature': null,
      'areaOwnerSignature': sec8 &&
              areaOwnerName.trim().isNotEmpty &&
              areaOwnerSignature.trim().isNotEmpty
          ? areaOwnerSignature
          : null,
      'issueDateTime': hasIssuerSign
          ? (issuerSignedAt ?? DateTime.now()).toUtc().toIso8601String()
          : null,
      'acceptorDateTime': null,
      'areaOwnerDatetime': sec8 && areaOwnerName.trim().isNotEmpty
          ? _signedIso(areaOwnerSignature, areaOwnerDatetime)
          : null,
      'createdBy': isEdit && createdUserId > 0
          ? createdUserId.toString()
          : userId.toString(),
      'checklistMaps': maps,
    };

    if (!lifecycleOnly && !isEdit) {
      payload['acceptors'] = !addAcceptor
          ? <Map<String, dynamic>>[]
          : acceptors
              .map(
                (a) => {
                  'id': 0,
                  'name': a.name,
                  'company': a.company,
                  'personalLockAdd': a.personalLockAdd,
                  'personalLockRemove': a.personalLockRemove,
                  'signature': a.signature,
                  'lotoPermitId': id,
                },
              )
              .toList();
    }

    return payload;
  }
}
