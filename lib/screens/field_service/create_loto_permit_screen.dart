import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/loto_permit_util.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_confirm_dialog.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/loto_lifecycle_step.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// Activity context passed from Field Service step 1 when LOTO is selected.
class LotoActivityArgs {
  const LotoActivityArgs({
    required this.activityGroupId,
    required this.activityId,
    this.activityGroupName,
    this.activityName,
    this.observationAction = LotoFormState.checklistName,
  });

  final int activityGroupId;
  final int activityId;
  final String? activityGroupName;
  final String? activityName;
  final String observationAction;

  factory LotoActivityArgs.fromMap(Map<String, dynamic> map) {
    return LotoActivityArgs(
      activityGroupId: ProjectUsers.asInt(map['activityGroupId']),
      activityId: ProjectUsers.asInt(map['activityId']),
      activityGroupName: map['activityGroupName']?.toString(),
      activityName: map['activityName']?.toString(),
      observationAction: map['observationAction']?.toString().trim().isNotEmpty ==
              true
          ? map['observationAction'].toString()
          : LotoFormState.checklistName,
    );
  }
}

/// LOTO Permits-CS-FS create / edit / view wizard — MobileWeb `edit-loto-permit`.
///
/// Create steps 2–4 after shared activity step 1.
/// Edit adds step 5 (lifecycle sections 5–8) and freezes sections 1–4.
class CreateLotoPermitScreen extends StatefulWidget {
  const CreateLotoPermitScreen({
    super.key,
    this.activity,
    this.initialItem,
    this.forceViewOnly = false,
  });

  final LotoActivityArgs? activity;
  final Map<String, dynamic>? initialItem;
  final bool forceViewOnly;

  @override
  State<CreateLotoPermitScreen> createState() => _CreateLotoPermitScreenState();
}

class _CreateLotoPermitScreenState extends State<CreateLotoPermitScreen> {
  final _api = ApiService();
  final _form = LotoFormState();

  final _equipmentController = TextEditingController();
  final _areaController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _othersDescController = TextEditingController();
  final _otherMeasuresController = TextEditingController();
  final _issuerController = TextEditingController();
  final _issuerPositionController = TextEditingController();
  final _acceptorNameController = TextEditingController();
  final _acceptorCompanyController = TextEditingController();

  /// Overall wizard step (2–4). Step 1 was activity selection.
  /// Create: 3 steps total. Edit/view: 4 (adds lifecycle).
  int _step = 2;
  bool _loading = true;
  bool _submitting = false;
  bool _sec1Expanded = true;
  bool _sec2Expanded = true;
  bool _sec3Expanded = true;
  bool _sec4Expanded = true;
  bool _viewOnly = false;
  bool _lifecycleOnly = false;
  TimeOfDay? _lockAddTime;
  TimeOfDay? _lockRemoveTime;
  final Set<int> _expandedGroups = {};
  List<Map<String, dynamic>> _savedMaps = [];

  List<Map<String, dynamic>> _projects = [];

  bool get _isEdit => _form.id > 0;
  bool get _frozen => _lifecycleOnly || _viewOnly;
  int get _totalSteps => _isEdit || _viewOnly ? 4 : 3;
  int get _lastStep => _totalSteps;

  @override
  void initState() {
    super.initState();
    final activity = widget.activity;
    if (activity != null) {
      _form.applyActivity(
        activityGroupId: activity.activityGroupId,
        activityId: activity.activityId,
        activityGroupName: activity.activityGroupName,
        activityName: activity.activityName,
        observationAction: activity.observationAction,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _equipmentController.dispose();
    _areaController.dispose();
    _descriptionController.dispose();
    _othersDescController.dispose();
    _otherMeasuresController.dispose();
    _issuerController.dispose();
    _issuerPositionController.dispose();
    _acceptorNameController.dispose();
    _acceptorCompanyController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    _form.bindAcceptorFromUser(
      userId: user.id,
      fullName: user.fullName,
      designation: user.displayRole,
    );

    try {
      final projects = await _api.getProjectsByUser(user.id);
      final isolations = await _api.getIsolationsChecklists();
      final projectList = projects.data ?? [];
      var isoRows = isolations.data ?? [];

      Map<String, dynamic>? record = widget.initialItem;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          '${AppConfig.lotoPermitUrl}${AppConfig.getByIdPath}$initialId',
        );
        if (fetched.isSuccess && fetched.data != null) {
          record = fetched.data;
        }
      }

      if (!mounted) return;

      if (isoRows.isEmpty) {
        final details = await _api.getIsolationsChecklistDetails();
        if (!mounted) return;
        isoRows = [];
        _form.bindIsolationsFromDetails(details.data ?? []);
      } else {
        _form.bindIsolationsTree(isoRows);
      }

      if (record != null && ProjectUsers.asInt(record['id']) > 0) {
        final maps = record['checklistMaps'] ?? record['ChecklistMaps'];
        if (maps is List) {
          _savedMaps = maps
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        _form.loadFrom(record);
        if (_savedMaps.isNotEmpty) {
          _form.mergeSavedChecklistMaps(_savedMaps);
        }
        _resolveProjectLabel(projectList);

        final statusCode = ProjectUsers.asInt(record['status']);
        final isClosed = statusCode == LotoPermitStatus.closed.code;
        final canEdit = canEditLotoPermit(
          item: record,
          currentUserId: user.id,
        );
        _viewOnly = widget.forceViewOnly || isClosed || !canEdit;
        _lifecycleOnly = !_viewOnly;
        if (_lifecycleOnly) {
          _form.prepareLifecycleEdit();
        }

        _equipmentController.text = _form.equipment;
        _areaController.text = _form.area;
        _descriptionController.text = _form.description;
        _othersDescController.text = _form.othersDescription;
        _otherMeasuresController.text = _form.otherMeasures;
        _issuerController.text = _form.issuer;
        _issuerPositionController.text = _form.issuerPosition;
        if (_form.acceptorName.trim().isEmpty) {
          _form.bindAcceptorFromUser(
            userId: user.id,
            fullName: user.fullName,
            designation: user.displayRole,
          );
        }
      } else if (_form.projectId <= 0 && projectList.isNotEmpty) {
        final first = projectList.first;
        _form.projectId = ProjectUsers.asInt(first['id']);
        _form.projectName = first['name']?.toString();
      }

      setState(() {
        _projects = projectList;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _projectUsers =>
      ProjectUsers.usersOf(_projects, _form.projectId);

  List<Map<String, dynamic>> get _lineManagers =>
      ProjectUsers.usersForRole(_projectUsers, 22);

  String get _projectDisplayLabel {
    final named = _form.projectName?.trim() ?? '';
    if (named.isNotEmpty) return named;
    for (final p in _projects) {
      if (ProjectUsers.asInt(p['id']) == _form.projectId) {
        final n = p['name']?.toString().trim() ?? '';
        if (n.isNotEmpty) return n;
      }
    }
    return _form.projectId > 0 ? 'Project ${_form.projectId}' : '';
  }

  List<AppSelectOption<int>> get _projectSelectOptions {
    final options = _projects
        .map(
          (p) => AppSelectOption(
            value: ProjectUsers.asInt(p['id']),
            label: p['name']?.toString() ?? 'Project',
          ),
        )
        .toList();
    if (_form.projectId > 0 &&
        !options.any((o) => o.value == _form.projectId)) {
      options.insert(
        0,
        AppSelectOption(
          value: _form.projectId,
          label: _projectDisplayLabel.isEmpty
              ? 'Project ${_form.projectId}'
              : _projectDisplayLabel,
        ),
      );
    }
    return options;
  }

  void _resolveProjectLabel(List<Map<String, dynamic>> projectList) {
    if (_form.projectId <= 0) return;
    final current = _form.projectName?.trim() ?? '';
    if (current.isNotEmpty) return;
    for (final p in projectList) {
      if (ProjectUsers.asInt(p['id']) == _form.projectId) {
        _form.projectName = p['name']?.toString();
        return;
      }
    }
  }

  void _onProjectChanged(int? projectId) {
    setState(() {
      _form.projectId = projectId ?? 0;
      _form.lineManagerId = 0;
      _form.lineManagerName = null;
      for (final p in _projects) {
        if (ProjectUsers.asInt(p['id']) == _form.projectId) {
          _form.projectName = p['name']?.toString();
          break;
        }
      }
    });
  }

  Future<void> _pickAttachment() async {
    if (_frozen) return;
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _form.attachment = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  void _syncSection1Fields() {
    if (_frozen) return;
    _form.equipment = _equipmentController.text;
    _form.area = _areaController.text;
    _form.description = _descriptionController.text;
    _form.othersDescription = _othersDescController.text;
    _form.otherMeasures = _otherMeasuresController.text;
    _form.issuer = _issuerController.text;
    _form.issuerPosition = _issuerPositionController.text;
  }

  void _exitToList() {
    SubmissionHistoryRefresh.go(
      context,
      ModuleKind.fieldService.postSaveRoute,
    );
  }

  void _goBack() {
    if (_step > 2) {
      setState(() => _step -= 1);
      return;
    }
    _exitToList();
  }

  void _goNext() {
    if (_viewOnly) {
      if (_step < _lastStep) {
        setState(() => _step += 1);
        return;
      }
      _exitToList();
      return;
    }

    _syncSection1Fields();
    final error = _form.validateStep(_step, frozen: _frozen && _step < 4);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }
    if (_step < _lastStep) {
      setState(() => _step += 1);
      return;
    }
    if (_isEdit) {
      _confirmSubmitAndClose();
    } else {
      _submit();
    }
  }

  Future<void> _confirmSubmitAndClose() async {
    final error = _form.validateLifecycle();
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Submit and close permit?',
      message:
          'Submitting will save your changes and permanently close this LOTO permit. After closing, you will not be able to edit this permit again.',
      messageSpan: TextSpan(
        style: TextStyle(
          color: AppColors.brandBlack.withValues(alpha: 0.72),
          height: 1.45,
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        children: const [
          TextSpan(text: 'Submitting will '),
          TextSpan(
            text: 'save your changes',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlack,
            ),
          ),
          TextSpan(text: ' and '),
          TextSpan(
            text: 'permanently close',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlack,
            ),
          ),
          TextSpan(text: ' this LOTO permit.\n'),
          TextSpan(
            text: 'After closing, you will not be able to edit this permit again.',
          ),
        ],
      ),
      confirmLabel: 'Yes, submit & close',
      cancelLabel: 'Cancel',
      icon: Icons.priority_high_rounded,
      accent: const Color(0xFFE07A5F),
      danger: false,
    );
    if (!confirmed || !mounted) return;
    await _submit(closePermit: true);
  }

  Future<void> _submit({bool closePermit = false}) async {
    _syncSection1Fields();
    if (!_isEdit) {
      final error = _form.validateStep(3);
      if (error != null) {
        AppSnack.error(context, error, title: 'Required');
        return;
      }
    } else {
      final error = _form.validateLifecycle();
      if (error != null) {
        AppSnack.error(context, error, title: 'Required');
        return;
      }
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _submitting = true);
    final payload = _form.buildPayload(
      userId: user.id,
      projects: _projects,
      closePermit: closePermit,
      lifecycleOnly: _lifecycleOnly,
    );

    try {
      final result = _isEdit
          ? await _api.updateModule(
              apiBase: AppConfig.lotoPermitUrl,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: AppConfig.lotoPermitUrl,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          closePermit
              ? 'LOTO Permit closed successfully...!!'
              : (_isEdit
                  ? 'LOTO Permit Updated Successfully...!!'
                  : 'LOTO Permit Added Successfully...!!'),
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.fieldService.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to save LOTO Permit',
          title: 'Save failed',
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnack.error(
        context,
        'Network error. Please try again.',
        title: 'Connection',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return '';
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final ampm = time.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} $ampm';
  }

  Widget _lockTimeField({
    required String label,
    required TimeOfDay? value,
    required VoidCallback onTap,
  }) {
    final display = value == null ? '--:-- --' : _formatTimeOfDay(value);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade400),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade400),
            ),
            suffixIcon: Icon(
              Icons.access_time,
              size: 20,
              color: Colors.grey.shade700,
            ),
          ),
          child: Text(
            display,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: value == null ? Colors.grey.shade500 : AppColors.brandBlue,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickLockTime({required bool added}) async {
    if (_frozen) return;
    final initial = (added ? _lockAddTime : _lockRemoveTime) ?? TimeOfDay.now();
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      if (added) {
        _lockAddTime = picked;
      } else {
        _lockRemoveTime = picked;
      }
    });
  }

  /// Permit Issuer time — editable on Create only.
  Future<void> _pickIssuerTime() async {
    if (_isEdit || _viewOnly || _frozen) return;
    final current = _form.issueDateTime ?? DateTime.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _form.issueDateTime = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _addAcceptor() {
    if (_frozen) return;
    final name = _acceptorNameController.text.trim();
    if (name.length < 2) {
      AppSnack.error(
        context,
        'Acceptor name must be at least 2 characters',
        title: 'Required',
      );
      return;
    }
    setState(() {
      _form.acceptors = [
        ..._form.acceptors,
        LotoAcceptor(
          name: name.length > 50 ? name.substring(0, 50) : name,
          company: _acceptorCompanyController.text.trim(),
          personalLockAdd: _formatTimeOfDay(_lockAddTime),
          personalLockRemove: _formatTimeOfDay(_lockRemoveTime),
        ),
      ];
      _acceptorNameController.clear();
      _acceptorCompanyController.clear();
      _lockAddTime = null;
      _lockRemoveTime = null;
    });
  }

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brandBlue,
          ),
          children: [
            TextSpan(text: text),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.danger),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required bool expanded,
    required VoidCallback onToggle,
  }) {
    return Material(
      color: AppColors.brandYellow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
              Icon(
                expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: AppColors.brandBlack,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggleRow({
    required String label,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: AppColors.brandYellow,
            activeTrackColor: AppColors.brandYellow.withValues(alpha: 0.55),
            onChanged: onChanged,
          ),
          const SizedBox(width: 4),
          Text(
            value ? 'Yes' : 'No',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: value ? const Color(0xFF2E7D32) : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    final isolationEntries = _form.step2IsolationEntries();
    final freeTextEntries = _form.step2FreeTextEntries();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _sectionHeader(
          title: 'Section 1 – Details of Work to be conducted',
          expanded: _sec1Expanded,
          onToggle: () => setState(() => _sec1Expanded = !_sec1Expanded),
        ),
        if (_sec1Expanded) ...[
          const SizedBox(height: 12),
          if (_viewOnly || _frozen) ...[
            _label('Project', required: true),
            _readOnlyBox(_projectDisplayLabel),
          ] else
            AppSelectField<int>(
              label: 'Project',
              required: true,
              enabled: true,
              value: _form.projectId == 0 ? null : _form.projectId,
              valueLabel: _projectDisplayLabel,
              options: _projectSelectOptions,
              onChanged: _onProjectChanged,
            ),
          const SizedBox(height: 12),
          _label('Equipment', required: true),
          if (_viewOnly)
            _readOnlyBox(_form.equipment)
          else
            TextField(
              controller: _equipmentController,
              readOnly: _frozen,
              decoration: _inputDecoration(hint: 'Equipment'),
              onChanged: (v) => _form.equipment = v,
            ),
          const SizedBox(height: 12),
          _label('Customer Name & Area', required: true),
          if (_viewOnly)
            _readOnlyBox(_form.area)
          else
            TextField(
              controller: _areaController,
              readOnly: _frozen,
              decoration: _inputDecoration(hint: 'Customer Name & Area'),
              onChanged: (v) => _form.area = v,
            ),
          const SizedBox(height: 12),
          _label('Description of Work'),
          if (_viewOnly)
            _readOnlyBox(_form.description)
          else
            TextField(
              controller: _descriptionController,
              readOnly: _frozen,
              maxLines: 3,
              decoration: _inputDecoration(hint: 'Description of Work'),
              onChanged: (v) => _form.description = v,
            ),
          const SizedBox(height: 8),
          _toggleRow(
            label: 'Does the equipment have a posted LOTO Instruction?',
            value: _form.instruction,
            onChanged: _frozen
                ? null
                : (v) => setState(() => _form.instruction = v),
          ),
          _toggleRow(
            label: 'Others',
            value: _form.others,
            onChanged: _frozen
                ? null
                : (v) => setState(() {
                      _form.others = v;
                      if (!v) {
                        _form.othersDescription = '';
                        _othersDescController.clear();
                      }
                    }),
          ),
          if (_form.others) ...[
            const SizedBox(height: 8),
            _label('Others Description', required: true),
            if (_viewOnly)
              _readOnlyBox(_form.othersDescription)
            else
              TextField(
                controller: _othersDescController,
                readOnly: _frozen,
                maxLines: 3,
                decoration: _inputDecoration(
                  hint: 'Add description regarding Others',
                ),
                onChanged: (v) => _form.othersDescription = v,
              ),
          ],
          const SizedBox(height: 12),
          if (_viewOnly || _frozen) ...[
            _label('Line Manager', required: true),
            _readOnlyBox(
              () {
                final named = _form.lineManagerName?.trim() ?? '';
                if (named.isNotEmpty) return named;
                return ProjectUsers.nameForId(
                      _lineManagers,
                      _form.lineManagerId,
                    ) ??
                    (_form.lineManagerId > 0
                        ? 'User ${_form.lineManagerId}'
                        : '');
              }(),
            ),
          ] else
            AppSelectField<int>(
              key: ValueKey('loto_lm_${_form.projectId}'),
              label: 'Line Manager',
              required: true,
              enabled: _form.projectId > 0,
              value: ProjectUsers.dropdownValue(
                _form.lineManagerId == 0 ? null : _form.lineManagerId,
                _lineManagers.map((u) => ProjectUsers.asInt(u['id'])),
              ),
              valueLabel: _form.lineManagerName,
              options: _lineManagers
                  .map(
                    (u) => AppSelectOption(
                      value: ProjectUsers.asInt(u['id']),
                      label: ProjectUsers.userLabel(u),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                _form.lineManagerId = v ?? 0;
                _form.lineManagerName =
                    ProjectUsers.nameForId(_lineManagers, _form.lineManagerId);
              }),
            ),
          const SizedBox(height: 16),
        ],
        _sectionHeader(
          title: 'Section 2 – Isolations Checklist',
          expanded: _sec2Expanded,
          onToggle: () => setState(() => _sec2Expanded = !_sec2Expanded),
        ),
        if (_sec2Expanded) ...[
          const SizedBox(height: 10),
          if (isolationEntries.isEmpty && freeTextEntries.isEmpty) ...[
            Text(
              'No isolation checkpoints loaded.',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            _staticOtherMeasuresTile(),
          ] else ...[
            for (final entry in isolationEntries)
              _isolationGroupTile(entry.$1, entry.$2),
            for (final entry in freeTextEntries)
              _isolationFreeTextTile(entry.$1, entry.$2),
            if (freeTextEntries.isEmpty) _staticOtherMeasuresTile(),
          ],
        ],
        const SizedBox(height: 16),
        ..._attachmentAndAcceptorSection(),
      ],
    );
  }

  List<Widget> _attachmentAndAcceptorSection() {
    final hasAttach = AttachmentMedia.hasData(_form.attachment);
    final signedAt = _form.section2AcceptorDateTime ?? DateTime.now();
    final dateStr =
        '${signedAt.month.toString().padLeft(2, '0')}/${signedAt.day.toString().padLeft(2, '0')}/${signedAt.year}';
    final hour = signedAt.hour % 12 == 0 ? 12 : signedAt.hour % 12;
    final ampm = signedAt.hour >= 12 ? 'PM' : 'AM';
    final timeStr =
        '${hour.toString().padLeft(2, '0')}:${signedAt.minute.toString().padLeft(2, '0')} $ampm';

    return [
      Row(
        children: [
          _label('Attachment', required: true),
          const Spacer(),
          IconButton(
            onPressed: _frozen ? null : _pickAttachment,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.brandBlack,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.attach_file),
          ),
        ],
      ),
      if (hasAttach) ...[
        AttachmentPreview(
          label: 'Attachment',
          data: _form.attachment,
          height: 140,
        ),
        const SizedBox(height: 8),
      ],
      const SizedBox(height: 8),
      const Text(
        'I confirm the above is correct signed by the Permit Acceptor.',
        style: TextStyle(
          color: AppColors.danger,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF7B1FA2).withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Permit Acceptor (IIPL Engg)',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF7B1FA2),
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Section 2 confirmation — I confirm the above is correct',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 12),
            _label('Name'),
            _readOnlyBox(_form.acceptorName),
            const SizedBox(height: 10),
            _label('Position'),
            _readOnlyBox(_form.acceptorPosition),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Date'),
                      _readOnlyBox(dateStr),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Time'),
                      _readOnlyBox(timeStr),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _label('Signed', required: true),
            SignaturePadField(
              initialData: _form.section2AcceptorSignature.isEmpty
                  ? null
                  : _form.section2AcceptorSignature,
              onSignatureChanged: _frozen
                  ? (_) {}
                  : (v) => setState(() {
                        _form.setSection2Signature(v);
                      }),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _isolationGroupTile(
    int index,
    LotoIsolationGroup group, {
    bool forceEditable = false,
  }) {
    final expanded = _expandedGroups.contains(index);
    final number = _form.groupNumberInPdfSection(index);
    final locked = _frozen && !forceEditable;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() {
              if (expanded) {
                _expandedGroups.remove(index);
              } else {
                _expandedGroups.add(index);
              }
            }),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brandYellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$number',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      group.type,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              child: Column(
                children: [
                  for (var j = 0; j < group.checklistMaps.length; j++)
                    _checkpointRow(
                      group.checklistMaps[j],
                      j,
                      locked: locked,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static const _roman = [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
  ];

  Widget _checkpointRow(
    LotoCheckItem item,
    int index, {
    bool locked = false,
  }) {
    final roman = index < _roman.length ? _roman[index] : '${index + 1}';
    final isLocked = locked;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$roman. ${item.checkPoint}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _choice(
                label: 'Yes',
                color: const Color(0xFF2E7D32),
                selected: item.status == 1,
                onTap: isLocked ? () {} : () => setState(() => item.status = 1),
              ),
              _choice(
                label: 'No',
                color: AppColors.danger,
                selected: item.status == 2,
                onTap: isLocked ? () {} : () => setState(() => item.status = 2),
              ),
              _choice(
                label: 'N/A',
                color: AppColors.brandBlack,
                selected: item.status == 0,
                onTap: isLocked ? () {} : () => setState(() => item.status = 0),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Switch.adaptive(
                value: item.showRemark,
                activeThumbColor: AppColors.brandYellow,
                activeTrackColor: AppColors.brandYellow.withValues(alpha: 0.55),
                onChanged: isLocked
                    ? null
                    : (on) => setState(() {
                          item.showRemark = on;
                          if (!on) item.remark = '';
                        }),
              ),
              const SizedBox(width: 4),
              Text(
                'Add Remark (optional)',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (item.showRemark) ...[
            const SizedBox(height: 4),
            TextFormField(
              key: ValueKey('loto_remark_${item.isolationsChecklistDetailId}'),
              initialValue: item.remark,
              enabled: !isLocked,
              maxLines: 3,
              onChanged: (v) => item.remark = v,
              decoration: _inputDecoration(hint: 'Enter remark...'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _choice({
    required String label,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                color: selected ? color : Colors.transparent,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readOnlyBox(String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        value.isEmpty ? '—' : value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _isolationFreeTextTile(int index, LotoIsolationGroup group) {
    final expanded = _expandedGroups.contains(index);
    final number = _form.groupNumberInPdfSection(index);
    return _otherMeasuresAccordion(
      number: number,
      title: group.type,
      expandKey: index,
      expanded: expanded,
    );
  }

  /// Fallback when API omits free-text group 8 — still shows static accordion.
  Widget _staticOtherMeasuresTile() {
    const expandKey = -8;
    final expanded = _expandedGroups.contains(expandKey);
    return _otherMeasuresAccordion(
      number: 8,
      title: 'Other measures/Observations/Additional information',
      expandKey: expandKey,
      expanded: expanded,
    );
  }

  Widget _otherMeasuresAccordion({
    required int number,
    required String title,
    required int expandKey,
    required bool expanded,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() {
              if (expanded) {
                _expandedGroups.remove(expandKey);
              } else {
                _expandedGroups.add(expandKey);
              }
            }),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brandYellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$number',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
              child: TextField(
                controller: _otherMeasuresController,
                readOnly: _frozen,
                maxLines: 4,
                decoration: _inputDecoration(
                  hint:
                      'Enter other measures, observations or additional information...',
                ),
                onChanged: (v) => _form.otherMeasures = v,
              ),
            ),
        ],
      ),
    );
  }

  Widget _actionButtons() {
    final isLast = _step == _lastStep;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: _submitting ? null : _goBack,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandBlack,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
              ),
              child: Text(_step == 2 ? (_isEdit || _viewOnly ? 'Close' : 'Back') : 'Back'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _submitting ? null : _goNext,
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
              child: _submitting && isLast && !_viewOnly
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.brandBlack,
                      ),
                    )
                  : Text(
                      _viewOnly
                          ? (isLast ? 'Done' : 'Next')
                          : (isLast
                              ? (_isEdit ? 'Submit & Close' : 'Submit')
                              : 'Next'),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    final confirmations = _form.step4ConfirmationEntries();
    final issuerAt = _form.issueDateTime ?? DateTime.now();
    final dateStr =
        '${issuerAt.year.toString().padLeft(4, '0')}-${issuerAt.month.toString().padLeft(2, '0')}-${issuerAt.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${issuerAt.hour.toString().padLeft(2, '0')}:${issuerAt.minute.toString().padLeft(2, '0')}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _sectionHeader(
          title: 'Section 3 – LOTO Permit Authorisation',
          expanded: _sec3Expanded,
          onToggle: () => setState(() => _sec3Expanded = !_sec3Expanded),
        ),
        if (_sec3Expanded) ...[
          const SizedBox(height: 10),
          for (final entry in confirmations)
            _isolationGroupTile(entry.$1, entry.$2),
          const SizedBox(height: 8),
          const Text(
            'I confirm that it is safe for LOTO to proceed',
            style: TextStyle(
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.brandBlue.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Name of Permit Issuer (Customer)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                const SizedBox(height: 12),
                _label('Name', required: true),
                TextField(
                  controller: _issuerController,
                  decoration: _inputDecoration(hint: 'Name'),
                  onChanged: (v) => _form.issuer = v,
                ),
                const SizedBox(height: 10),
                _label('Position'),
                TextField(
                  controller: _issuerPositionController,
                  decoration: _inputDecoration(hint: 'Position'),
                  onChanged: (v) => _form.issuerPosition = v,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Date'),
                          _readOnlyBox(dateStr),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Time'),
                          // Time editable on Create only — locked for Edit / View.
                          if (!_isEdit && !_viewOnly && !_frozen)
                            OutlinedButton.icon(
                              onPressed: _pickIssuerTime,
                              icon: const Icon(Icons.access_time, size: 18),
                              label: Text(timeStr),
                            )
                          else
                            _readOnlyBox(timeStr),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _label('Signed'),
                SignaturePadField(
                  initialData: _form.issuerSignature.isEmpty
                      ? null
                      : _form.issuerSignature,
                  onSignatureChanged: _frozen
                      ? (_) {}
                      : (v) => setState(() {
                            _form.setIssuerSignature(v);
                          }),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _sectionHeader(
          title: 'Section 4 – Additional Acceptors (optional)',
          expanded: _sec4Expanded,
          onToggle: () => setState(() => _sec4Expanded = !_sec4Expanded),
        ),
        if (_sec4Expanded) ...[
          const SizedBox(height: 8),
          _toggleRow(
            label: 'Add additional acceptors?',
            value: _form.addAcceptor,
            onChanged: _frozen
                ? null
                : (v) => setState(() {
                      _form.addAcceptor = v;
                      if (!v) _form.acceptors = [];
                    }),
          ),
          if (_form.addAcceptor) ...[
            Text(
              'All persons undertaking work (including the original permit acceptor) must sign below.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            if (!_frozen) ...[
            _label('Name', required: true),
            TextField(
              controller: _acceptorNameController,
              maxLength: 50,
              decoration: _inputDecoration(hint: 'Acceptor Name'),
            ),
            _label('Company'),
            TextField(
              controller: _acceptorCompanyController,
              maxLength: 50,
              decoration: _inputDecoration(hint: 'Company'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Personal lock (time)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _lockTimeField(
                    label: 'Added',
                    value: _lockAddTime,
                    onTap: () => _pickLockTime(added: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _lockTimeField(
                    label: 'Removed',
                    value: _lockRemoveTime,
                    onTap: () => _pickLockTime(added: false),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _addAcceptor,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(
                        color: Color(0xFF2E7D32),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      foregroundColor: const Color(0xFF2E7D32),
                    ),
                    child: const Icon(Icons.add, size: 26),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ],
            if (_form.acceptors.isEmpty)
              Text(
                'No additional acceptors added yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              )
            else
              for (var i = 0; i < _form.acceptors.length; i++)
                _acceptorCard(i, _form.acceptors[i]),
          ],
        ],
      ],
    );
  }

  Widget _acceptorCard(int index, LotoAcceptor item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.brandYellow,
            foregroundColor: AppColors.brandBlack,
            child: Text(
              item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (item.company.isNotEmpty)
                  Text(
                    item.company,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                if (item.personalLockAdd.isNotEmpty)
                  Text(
                    'Added: ${item.personalLockAdd}',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12.5,
                    ),
                  ),
                if (item.personalLockRemove.isNotEmpty)
                  Text(
                    'Removed: ${item.personalLockRemove}',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 12.5,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: _frozen
                ? null
                : () => setState(() {
                      _form.acceptors = [
                        for (var j = 0; j < _form.acceptors.length; j++)
                          if (j != index) _form.acceptors[j],
                      ];
                    }),
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _viewOnly
        ? 'View LOTO Permit'
        : (_isEdit ? 'Edit LOTO Permit' : 'Create LOTO Permit');
    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: title,
            onBack: _goBack,
          ),
          if (_lifecycleOnly && !_viewOnly)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Sections 1–4 are locked. Complete optional sections 5–8, then Submit & Close.',
                style: TextStyle(fontWeight: FontWeight.w600, height: 1.35),
              ),
            ),
          WorkPermitStepper(currentStep: _step, totalSteps: _totalSteps),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_step) {
                    2 => _buildStep2(),
                    3 => _buildStep3(),
                    _ => LotoLifecycleStep(
                        form: _form,
                        readOnly: _viewOnly,
                        onChanged: () => setState(() {}),
                        isolationGroupBuilder: (i, g) =>
                            _isolationGroupTile(i, g, forceEditable: true),
                      ),
                  },
          ),
          if (!_loading) _actionButtons(),
        ],
      ),
    );
  }
}
