import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/module_rich_detail_body.dart';
import 'package:insafehands/widgets/page_sub_header.dart';

/// Read-only submission detail — matches MobileWeb view screens.
class ModuleViewScreen extends StatefulWidget {
  const ModuleViewScreen({
    super.key,
    required this.kind,
    required this.recordId,
    this.initialItem,
  });

  final ModuleKind kind;
  final int recordId;
  final Map<String, dynamic>? initialItem;

  @override
  State<ModuleViewScreen> createState() => _ModuleViewScreenState();
}

class _ModuleViewScreenState extends State<ModuleViewScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _item;
  List<PrecautionGroup> _precautionGroups = [];
  List<Map<String, dynamic>> _toolboxTalkTypes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (widget.recordId <= 0) {
      setState(() {
        _loading = false;
        _error = 'Invalid record';
      });
      return;
    }

    if (!widget.kind.fetchRecordOnOpen &&
        widget.initialItem != null &&
        widget.initialItem!['id'] != null) {
      setState(() {
        _item = widget.initialItem;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final isLoto = widget.kind == ModuleKind.fieldService &&
          LotoFormState.isLotoRecord(widget.initialItem ?? const {});
      final path = isLoto
          ? '${AppConfig.lotoPermitUrl}${AppConfig.getByIdPath}${widget.recordId}'
          : widget.kind.getByIdPath(widget.recordId);
      final result = await _api.getModuleById(path);
      if (!mounted) return;

      Map<String, dynamic>? record;
      if (result.isSuccess && result.data != null) {
        record = result.data;
      } else if (widget.initialItem != null) {
        record = widget.initialItem;
      }

      if (record == null) {
        setState(() {
          _loading = false;
          _error = result.message ?? 'Unable to load record';
        });
        return;
      }

      record = _mergeMissingFields(record, widget.initialItem);
      if (isLoto) {
        record = Map<String, dynamic>.from(record);
        record[LotoFormState.recordTypeKey] = LotoFormState.recordTypeLoto;
      } else if (widget.kind == ModuleKind.fieldService) {
        record = await _ensureFieldServiceCheckpoints(record);
      } else if (widget.kind == ModuleKind.safetyImprovement) {
        record = await _ensureSisHazardMaps(record);
      }

      var groups = <PrecautionGroup>[];
      if (widget.kind == ModuleKind.workPermit) {
        groups = await _loadPrecautions(record);
      }

      var talkTypes = <Map<String, dynamic>>[];
      if (widget.kind == ModuleKind.toolboxTalk) {
        talkTypes = await _loadToolboxTalkTypes();
      }

      if (!mounted) return;
      setState(() {
        _item = record;
        _precautionGroups = groups;
        _toolboxTalkTypes = talkTypes;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (widget.initialItem != null) {
        var fallback = widget.initialItem!;
        if (widget.kind == ModuleKind.safetyImprovement) {
          fallback = await _ensureSisHazardMaps(fallback);
        }
        final groups = widget.kind == ModuleKind.workPermit
            ? await _loadPrecautions(fallback)
            : <PrecautionGroup>[];
        final talkTypes = widget.kind == ModuleKind.toolboxTalk
            ? await _loadToolboxTalkTypes()
            : <Map<String, dynamic>>[];
        if (!mounted) return;
        setState(() {
          _item = fallback;
          _precautionGroups = groups;
          _toolboxTalkTypes = talkTypes;
          _loading = false;
        });
        return;
      }
      setState(() {
        _loading = false;
        _error = 'Unable to load record';
      });
    }
  }

  Future<List<PrecautionGroup>> _loadPrecautions(
    Map<String, dynamic> record,
  ) async {
    final existingMaps = record['precautionsMaps'];
    final maps = existingMaps is List
        ? existingMaps
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    try {
      final precautions = await _api.getPrecautions();
      var groups = WorkPermitFormState.groupsFromApi(
        precautions.data ?? const [],
        ProjectUsers.asInt(record['permitId']),
        existingMaps: maps,
      );
      if (groups.isEmpty && maps.isNotEmpty) {
        groups = WorkPermitFormState.groupsFromExistingMaps(maps);
      }
      return groups;
    } catch (_) {
      return maps.isNotEmpty
          ? WorkPermitFormState.groupsFromExistingMaps(maps)
          : const [];
    }
  }

  Future<List<Map<String, dynamic>>> _loadToolboxTalkTypes() async {
    try {
      final result = await _api.getToolboxTalkTypes();
      final rows = result.data ?? const <Map<String, dynamic>>[];
      return rows.reversed.toList();
    } catch (_) {
      return const [];
    }
  }

  /// Prefer API record, but keep list/extra fields when GetById omits them.
  Map<String, dynamic> _mergeMissingFields(
    Map<String, dynamic> record,
    Map<String, dynamic>? initial,
  ) {
    if (initial == null) return record;
    final merged = Map<String, dynamic>.from(record);

    bool isBlank(dynamic value) {
      if (value == null) return true;
      if (value is String) return value.trim().isEmpty;
      if (value is List) return value.isEmpty;
      return false;
    }

    for (final key in const [
      'checkListMaps',
      'CheckListMaps',
      'issuedImage',
      'issuedImages',
      'issuedSignature',
      'activityGroupName',
      'activityName',
      'siteName',
      'lineManagerName',
      'observationAction',
      'projectName',
      'location',
      'description',
      'improvement',
      'segment',
      'assignDesignation',
      'assignUserName',
      'assuedUserName',
      'assuedImages',
      'assuedSignature',
      'assignImages',
      'assignSignature',
      'assignDescription',
      'safetyImprovmentMaps',
      'safetyImprovementMaps',
    ]) {
      if (isBlank(merged[key]) && !isBlank(initial[key])) {
        merged[key] = initial[key];
      }
    }
    return merged;
  }

  /// Prefer saved SIS hazard maps; fill names from SafetyCondition master when needed.
  Future<Map<String, dynamic>> _ensureSisHazardMaps(
    Map<String, dynamic> record,
  ) async {
    final saved = _normalizeSisHazardMaps(
      record['safetyImprovmentMaps'] ??
          record['safetyImprovementMaps'] ??
          record['SafetyImprovmentMaps'],
    );

    List<Map<String, dynamic>> master = const [];
    try {
      final result = await _api.getSafetyConditions();
      master = result.data ?? const [];
    } catch (_) {}

    if (master.isNotEmpty) {
      final byConditionId = <int, Map<String, dynamic>>{};
      for (final row in saved) {
        final id = ProjectUsers.asInt(
          row['conditionId'] ?? row['ConditionId'],
        );
        if (id > 0) byConditionId[id] = row;
      }

      final maps = <Map<String, dynamic>>[];
      for (final row in master) {
        final conditionId = ProjectUsers.asInt(row['id'] ?? row['conditionId']);
        if (conditionId <= 0) continue;
        final name = (row['condition'] ??
                row['conditionName'] ??
                row['name'] ??
                '')
            .toString()
            .trim();
        if (name.isEmpty) continue;
        final match = byConditionId[conditionId];
        maps.add({
          'id': ProjectUsers.asInt(match?['id']),
          'conditionId': conditionId,
          'conditionName': name,
          'improvmentId': ProjectUsers.asInt(
            match?['improvmentId'] ?? match?['improvementId'] ?? record['id'],
          ),
          'isCheck': _asBool(match?['isCheck'] ?? match?['IsCheck']),
          'userIsCheck':
              _asBool(match?['userIsCheck'] ?? match?['UserIsCheck']),
          'checkDate': match?['checkDate'] ?? '',
          'isDelete': row['isDelete'] ?? false,
        });
      }
      if (maps.isNotEmpty) {
        return Map<String, dynamic>.from(record)
          ..['safetyImprovmentMaps'] = maps;
      }
    }

    if (saved.isNotEmpty) {
      return Map<String, dynamic>.from(record)
        ..['safetyImprovmentMaps'] = saved;
    }
    return record;
  }

  List<Map<String, dynamic>> _normalizeSisHazardMaps(dynamic raw) {
    var maps = raw;
    if (maps is String && maps.trim().isNotEmpty) {
      try {
        maps = jsonDecode(maps);
      } catch (_) {
        return const [];
      }
    }
    if (maps is! List) return const [];
    return maps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text == 'true' || text == '1' || text == 'yes';
  }

  Future<Map<String, dynamic>> _ensureFieldServiceCheckpoints(
    Map<String, dynamic> record,
  ) async {
    final saved = _normalizeFieldServiceMaps(
      record['checkListMaps'] ??
          record['CheckListMaps'] ??
          record['checklistMaps'],
    );

    List<Map<String, dynamic>> master = const [];
    try {
      final result = await _api.getCheckLists();
      master = result.data ?? const [];
    } catch (_) {}

    // Merge like MobileWeb show-field-service-employee: master text + saved status/remark.
    if (master.isNotEmpty) {
      final byCheckListId = <int, Map<String, dynamic>>{};
      for (final row in saved) {
        final id = ProjectUsers.asInt(
          row['checkListId'] ?? row['CheckListId'] ?? row['checklistId'],
        );
        if (id > 0) byCheckListId[id] = row;
      }
      final maps = <Map<String, dynamic>>[];
      for (var i = 0; i < master.length; i++) {
        final row = master[i];
        final checkListId =
            ProjectUsers.asInt(row['id'] ?? row['checkListId']);
        if (checkListId <= 0) continue;
        final point = row['checkPoint']?.toString().trim() ?? '';
        if (point.isEmpty) continue;
        final match = byCheckListId[checkListId] ??
            (i < saved.length ? saved[i] : null);
        maps.add({
          'id': ProjectUsers.asInt(match?['id']),
          'checkListId': checkListId,
          'checkPoint': (match?['checkPoint']?.toString().trim().isNotEmpty ==
                  true)
              ? match!['checkPoint'].toString()
              : point,
          'serviceId': ProjectUsers.asInt(match?['serviceId'] ?? record['id']),
          'status': match == null
              ? 0
              : ProjectUsers.asInt(match['status'] ?? match['Status']),
          'remark': (match?['remark'] ??
                      match?['Remark'] ??
                      match?['remarks'] ??
                      '')
                  .toString(),
        });
      }
      if (maps.isNotEmpty) {
        return Map<String, dynamic>.from(record)..['checkListMaps'] = maps;
      }
    }

    // Fallback: saved rows may already include checkPoint text.
    if (saved.isNotEmpty) {
      return Map<String, dynamic>.from(record)..['checkListMaps'] = saved;
    }
    return record;
  }

  List<Map<String, dynamic>> _normalizeFieldServiceMaps(dynamic raw) {
    var maps = raw;
    if (maps is String && maps.trim().isNotEmpty) {
      try {
        maps = jsonDecode(maps);
      } catch (_) {
        return const [];
      }
    }
    if (maps is! List) return const [];
    return maps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: 'View ${kind.title}',
            onBack: () => context.go(kind.postSaveRoute),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.brandBlue),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        children: [
                          ModuleRichDetailBody(
                            kind: kind,
                            item: _item!,
                            recordId: widget.recordId,
                            precautionGroups: _precautionGroups,
                            toolboxTalkTypes: _toolboxTalkTypes,
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
