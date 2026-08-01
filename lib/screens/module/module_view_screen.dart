import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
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
      final result =
          await _api.getModuleById(widget.kind.getByIdPath(widget.recordId));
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
        final groups = widget.kind == ModuleKind.workPermit
            ? await _loadPrecautions(widget.initialItem!)
            : <PrecautionGroup>[];
        final talkTypes = widget.kind == ModuleKind.toolboxTalk
            ? await _loadToolboxTalkTypes()
            : <Map<String, dynamic>>[];
        if (!mounted) return;
        setState(() {
          _item = widget.initialItem;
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
