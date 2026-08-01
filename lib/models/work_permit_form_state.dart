import 'dart:convert';

import 'package:insafehands/utils/project_users.dart';

/// A single precaution checklist item (Yes=1, No=2, N/A=0).
class PrecautionItem {
  PrecautionItem({
    required this.precautionId,
    required this.precautionName,
    required this.precautionTypeId,
    required this.precautionType,
    required this.permitType,
    this.status = 0,
    this.permitId = 0,
  });

  final int precautionId;
  final String precautionName;
  final int precautionTypeId;
  final String precautionType;
  final int permitType;
  int status;
  int permitId;

  Map<String, dynamic> toPayload(int workPermitId) => {
        'permitName': '',
        'precautionId': precautionId,
        'precautionName': precautionName,
        'precautionTypeId': precautionTypeId,
        'precautionType': precautionType,
        'permitId': workPermitId,
        'permitType': permitType,
        'status': status,
        'isDelete': false,
      };

  PrecautionItem copy() => PrecautionItem(
        precautionId: precautionId,
        precautionName: precautionName,
        precautionTypeId: precautionTypeId,
        precautionType: precautionType,
        permitType: permitType,
        status: status,
        permitId: permitId,
      );
}

/// Grouped precautions for a permit type (e.g. Electrical Work Safety).
class PrecautionGroup {
  PrecautionGroup({
    required this.type,
    required this.permitTypeId,
    required this.items,
  });

  final String type;
  final int permitTypeId;
  final List<PrecautionItem> items;

  PrecautionGroup copyDeep() => PrecautionGroup(
        type: type,
        permitTypeId: permitTypeId,
        items: items.map((e) => e.copy()).toList(),
      );
}

class WorkPermitInstrument {
  WorkPermitInstrument({
    this.id = 0,
    this.permitId = 0,
    required this.instrumentName,
    required this.qty,
  });

  int id;
  int permitId;
  String instrumentName;
  int qty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'permitId': permitId,
        'instrumentName': instrumentName,
        'qty': qty,
      };
}

/// Full work-permit wizard state — mirrors MobileWeb edit-work-permit.
class WorkPermitFormState {
  int id = 0;
  int activityGroupId = 0;
  int activityId = 0;
  int permitId = 0;

  bool isApplicableContractor = false;
  int subContractorId = 0;
  String subContractorReason = '';
  String subContractorAttach = '';

  int projectId = 0;
  String location = '';
  String company = '';
  String description = '';
  DateTime startDate = DateTime.now();
  String startTime = _formatTime(DateTime.now());
  DateTime endDate = DateTime.now();
  String endTime = _formatTime(DateTime.now());

  List<PrecautionGroup> precautionGroups = [];
  List<WorkPermitInstrument> instruments = [];
  int noOfWorkers = 0;
  bool isPPEs = false;
  Map<int, bool> ppeChecks = {};
  String otherPPE = '';
  int siId = 0;
  int ehsInchargeId = 0;

  String seComment = '';
  String seImage = '';
  String seSignature = '';

  static String _formatTime(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  /// Build precaution groups filtered by [permitTypeId] from API list.
  /// Matches MobileWeb `getPrecautionsLstData` mapping (`precautions` → checklist).
  static List<PrecautionGroup> groupsFromApi(
    List<Map<String, dynamic>> apiData,
    int permitTypeId, {
    List<Map<String, dynamic>> existingMaps = const [],
  }) {
    if (permitTypeId <= 0) {
      return groupsFromExistingMaps(existingMaps);
    }

    final filtered =
        apiData.where((g) => ProjectUsers.asInt(g['permitTypeId']) == permitTypeId);

    final groups = <PrecautionGroup>[];
    for (final group in filtered) {
      // MobileWeb remaps `precautions` → `precautionsMaps`; accept either.
      final rawList = group['precautions'] ?? group['precautionsMaps'];
      if (rawList is! List) continue;

      final items = <PrecautionItem>[];
      for (final raw in rawList) {
        if (raw is! Map) continue;
        final map = Map<String, dynamic>.from(raw);

        // Master list uses `id` / `precaution`; saved maps use `precautionId` / `precautionName`.
        final precautionId =
            ProjectUsers.asInt(map['id'] ?? map['precautionId']);
        if (precautionId <= 0) continue;

        final existing = existingMaps.where(
          (e) => ProjectUsers.asInt(e['precautionId']) == precautionId,
        );
        final status = existing.isNotEmpty
            ? ProjectUsers.asInt(existing.first['status'])
            : ProjectUsers.asInt(map['status']);

        final name = (map['precaution'] ?? map['precautionName'] ?? '')
            .toString()
            .trim();
        if (name.isEmpty) continue;

        items.add(
          PrecautionItem(
            precautionId: precautionId,
            precautionName: name,
            precautionTypeId: ProjectUsers.asInt(
              group['id'] ?? map['precautionTypeId'],
            ),
            precautionType: (group['type'] ?? map['precautionType'] ?? '')
                .toString(),
            permitType: ProjectUsers.asInt(
              group['permitTypeId'] ?? map['permitType'] ?? map['permitId'],
            ),
            status: status,
          ),
        );
      }

      if (items.isEmpty) continue;
      groups.add(
        PrecautionGroup(
          type: group['type']?.toString() ?? '',
          permitTypeId: ProjectUsers.asInt(group['permitTypeId']),
          items: items,
        ),
      );
    }

    if (groups.isNotEmpty) return groups;
    // Fallback: render whatever was saved on the permit record.
    return groupsFromExistingMaps(existingMaps);
  }

  /// Group saved [precautionsMaps] when master Precautions list is unavailable.
  static List<PrecautionGroup> groupsFromExistingMaps(
    List<Map<String, dynamic>> existingMaps,
  ) {
    if (existingMaps.isEmpty) return const [];

    final byType = <int, PrecautionGroup>{};
    for (final raw in existingMaps) {
      final map = Map<String, dynamic>.from(raw);
      final typeId = ProjectUsers.asInt(map['precautionTypeId']);
      final typeName = map['precautionType']?.toString() ?? 'Precautions';
      final group = byType.putIfAbsent(
        typeId,
        () => PrecautionGroup(
          type: typeName,
          permitTypeId: ProjectUsers.asInt(map['permitType'] ?? map['permitId']),
          items: [],
        ),
      );
      group.items.add(
        PrecautionItem(
          precautionId: ProjectUsers.asInt(map['precautionId']),
          precautionName: map['precautionName']?.toString() ?? '',
          precautionTypeId: typeId,
          precautionType: typeName,
          permitType: ProjectUsers.asInt(map['permitType'] ?? map['permitId']),
          status: ProjectUsers.asInt(map['status']),
        ),
      );
    }
    return byType.values.toList();
  }

  void loadFrom(Map<String, dynamic> item) {
    id = ProjectUsers.asInt(item['id']);
    activityGroupId = ProjectUsers.asInt(item['activityGroupId']);
    activityId = ProjectUsers.asInt(item['activityId']);
    permitId = ProjectUsers.asInt(item['permitId']);

    isApplicableContractor = item['isApplicableContractor'] == true ||
        item['isApplicableContractor']?.toString().toLowerCase() == 'true';
    subContractorId = ProjectUsers.asInt(item['subContractorId']);
    subContractorReason = item['subContractorReason']?.toString() ?? '';
    subContractorAttach = item['subContractorAttach']?.toString() ?? '';

    projectId = ProjectUsers.asInt(item['projectId']);
    location = item['location']?.toString() ?? '';
    company = item['company']?.toString() ?? '';
    description = item['description']?.toString() ?? '';

    final parsedStart = _parseDate(item['startDate']);
    if (parsedStart != null) startDate = parsedStart;
    final parsedEnd = _parseDate(item['endDate']);
    if (parsedEnd != null) endDate = parsedEnd;

    final rawStartTime = item['startTime'];
    if (rawStartTime != null && rawStartTime.toString().isNotEmpty) {
      startTime = rawStartTime.toString();
    }
    final rawEndTime = item['endTime'];
    if (rawEndTime != null && rawEndTime.toString().isNotEmpty) {
      endTime = rawEndTime.toString();
    }

    noOfWorkers = ProjectUsers.asInt(item['noOfWorkers']);
    isPPEs = ProjectUsers.asBool(item['isPPEs']);
    otherPPE = item['otherPPE']?.toString() ?? '';
    siId = ProjectUsers.asInt(item['siId']);
    ehsInchargeId = ProjectUsers.asInt(item['ehsInchargeId']);

    seComment = item['seComment']?.toString() ?? '';
    seImage = item['seImage']?.toString() ?? '';
    seSignature = item['seSignature']?.toString() ?? '';

    final rawInstruments = item['instruments'];
    if (rawInstruments is List) {
      instruments = rawInstruments
          .whereType<Map>()
          .map(
            (e) => WorkPermitInstrument(
              id: ProjectUsers.asInt(e['id']),
              permitId: ProjectUsers.asInt(e['permitId']),
              instrumentName: e['instrumentName']?.toString() ?? '',
              qty: ProjectUsers.asInt(e['qty']),
            ),
          )
          .toList();
    }

    ppeChecks = parsePpeProvided(item['ppeProvided']);
    if (!isPPEs && ppeChecks.values.any((v) => v)) {
      isPPEs = true;
    }
  }

  static Map<int, bool> parsePpeProvided(dynamic raw) {
    if (raw == null) return {};
    try {
      Map<String, dynamic> map;
      if (raw is String) {
        final text = raw.trim();
        if (text.isEmpty || text == '{}' || text == '[]') return {};
        final decoded = jsonDecode(text);
        if (decoded is Map) {
          map = Map<String, dynamic>.from(decoded);
        } else if (decoded is List) {
          // Some payloads send a list of {id, isCheck} objects.
          final out = <int, bool>{};
          for (final item in decoded.whereType<Map>()) {
            final id = ProjectUsers.asInt(item['id']);
            if (id > 0) {
              out[id] = ProjectUsers.asBool(item['isCheck'] ?? item['value']);
            }
          }
          return out;
        } else {
          return {};
        }
      } else if (raw is Map) {
        map = Map<String, dynamic>.from(raw);
      } else if (raw is List) {
        final out = <int, bool>{};
        for (final item in raw.whereType<Map>()) {
          final id = ProjectUsers.asInt(item['id']);
          if (id > 0) {
            out[id] = ProjectUsers.asBool(item['isCheck'] ?? item['value']);
          }
        }
        return out;
      } else {
        return {};
      }
      return {
        for (final entry in map.entries)
          ProjectUsers.asInt(entry.key): ProjectUsers.asBool(entry.value),
      };
    } catch (_) {
      return {};
    }
  }

  void applyPrecautionsFromExisting(List<Map<String, dynamic>> maps) {
    for (final group in precautionGroups) {
      for (final item in group.items) {
        final match = maps
            .where((m) => ProjectUsers.asInt(m['precautionId']) == item.precautionId)
            .toList();
        if (match.isNotEmpty) {
          item.status = ProjectUsers.asInt(match.first['status']);
        }
      }
    }
  }

  List<Map<String, dynamic>> precautionsPayload() {
    final out = <Map<String, dynamic>>[];
    for (final group in precautionGroups) {
      for (final item in group.items) {
        out.add(item.toPayload(id));
      }
    }
    return out;
  }

  String ppeProvidedJson() => _encodePpe();

  /// Returns null when valid, otherwise an error message.
  String? validateStep(int step) {
    switch (step) {
      case 1:
        if (activityGroupId <= 0) return 'Activity Group is required';
        if (activityId <= 0) return 'Activity is required';
        if (permitId <= 0) return 'Work Permit type is required';
      case 2:
        if (isApplicableContractor && subContractorId <= 0) {
          return 'Subcontractor is required';
        }
      case 3:
        if (projectId <= 0) return 'Project Name is required';
        if (location.trim().isEmpty) return 'Exact Location of Worksite is required';
        if (company.trim().isEmpty) return 'Working Agency is required';
        if (description.trim().isEmpty) return 'Description Of Work is required';
        final durationError = _validateDuration();
        if (durationError != null) return durationError;
        if (instruments.isEmpty) return 'At least one tool/instrument is required';
        if (noOfWorkers <= 0) return 'No. of Persons Working is required';
        if (siId <= 0) return 'Area Incharge is required';
        if (ehsInchargeId <= 0) return 'EHS Incharge is required';
      case 4:
        if (seImage.trim().isEmpty) return 'Attachment is required';
        if (seSignature.trim().isEmpty || seSignature == 'abcd') {
          return 'Initials are required';
        }
    }
    return null;
  }

  String? _validateDuration() {
    final start = DateTime.tryParse(
      '${_dateOnly(startDate)}T$startTime',
    );
    final end = DateTime.tryParse('${_dateOnly(endDate)}T$endTime');
    if (start == null || end == null) return 'Invalid date or time';
    final now = DateTime.now();
    if (start.isAfter(now)) {
      return 'Start Date and Time cannot be in the future';
    }
    if (end.isBefore(start)) {
      return 'End Date and Time cannot be before Start Date and Time';
    }
    final hours = end.difference(start).inMinutes / 60.0;
    if (hours > 12) return 'Work permit duration cannot exceed 12 hours';
    return null;
  }

  Map<String, dynamic> buildPayload({
    required int userId,
    required bool isDraft,
    Map<String, dynamic>? existing,
    String? seName,
    String? siName,
    String? ehsInchargeName,
  }) {
    final now = DateTime.now().toIso8601String();
    final isNew = id <= 0;
    final merged = existing != null && id > 0
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{
            'id': 0,
            'status': isDraft ? 0 : 1,
            'isDelete': false,
            'hazards': '',
            'isConfirmed': false,
            'seSiteVerify': false,
          };

    final existingSeId = ProjectUsers.asInt(merged['seId']);
    final existingCreatdDate = merged['creatdDate']?.toString();
    final existingSeDate = merged['seDate']?.toString();
    final existingIssuedDate = merged['issuedDate']?.toString();

    merged
      ..['id'] = id
      ..['activityGroupId'] = activityGroupId
      ..['activityId'] = activityId
      ..['permitId'] = permitId
      // MobileWeb always sends hazards as empty string on save.
      ..['hazards'] = ''
      ..['isApplicableContractor'] = isApplicableContractor
      ..['subContractorId'] = isApplicableContractor ? subContractorId : 0
      ..['subContractorReason'] = subContractorReason
      ..['subContractorAttach'] = subContractorAttach
      ..['projectId'] = projectId
      ..['location'] = location.trim()
      ..['company'] = company.trim()
      ..['description'] = description.trim()
      ..['startDate'] = _dateOnly(startDate)
      ..['endDate'] = _dateOnly(endDate)
      ..['startTime'] = startTime
      ..['endTime'] = endTime
      ..['issuedDate'] = isNew || existingIssuedDate == null || existingIssuedDate.isEmpty
          ? now
          : existingIssuedDate
      ..['creatdDate'] = isNew ||
              existingCreatdDate == null ||
              existingCreatdDate.isEmpty
          ? now
          : existingCreatdDate
      ..['instruments'] = instruments.map((e) => e.toJson()).toList()
      ..['noOfWorkers'] = noOfWorkers
      ..['isPPEs'] = isPPEs
      ..['otherPPE'] = isPPEs ? otherPPE.trim() : ''
      ..['ppeProvided'] = _encodePpe()
      ..['precautionsMaps'] = precautionsPayload()
      ..['siId'] = siId
      ..['ehsInchargeId'] = ehsInchargeId
      ..['seComment'] = seComment.trim()
      ..['seImage'] = seImage
      ..['seSignature'] = seSignature.isEmpty ? 'abcd' : seSignature
      ..['seId'] = isNew ? userId : (existingSeId > 0 ? existingSeId : userId)
      ..['closerId'] = merged['closerId'] ?? userId
      ..['seDate'] = isNew || existingSeDate == null || existingSeDate.isEmpty
          ? now
          : existingSeDate
      ..['isDraft'] = isDraft
      ..['status'] = isDraft ? 0 : 1
      ..['isConfirmed'] = ProjectUsers.asBool(merged['isConfirmed'])
      ..['seSiteVerify'] = ProjectUsers.asBool(merged['seSiteVerify'])
      ..['isDelete'] = ProjectUsers.asBool(merged['isDelete']);

    if (seName != null && seName.trim().isNotEmpty) {
      merged['seName'] = seName.trim();
    }
    if (siName != null && siName.trim().isNotEmpty) {
      merged['siName'] = siName.trim();
    }
    if (ehsInchargeName != null && ehsInchargeName.trim().isNotEmpty) {
      merged['ehsInchargeName'] = ehsInchargeName.trim();
    }

    return merged;
  }

  String _encodePpe() {
    if (!isPPEs) return '{}';
    final selected = <int, bool>{};
    ppeChecks.forEach((key, value) {
      if (value) selected[key] = true;
    });
    if (selected.isEmpty) return '{}';
    final parts = selected.entries.map((e) => '"${e.key}":true');
    return '{${parts.join(',')}}';
  }
}
