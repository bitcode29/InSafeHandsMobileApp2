import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/inspection_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 4-step EHS Inspection wizard — mirrors MobileWeb edit-inspection.
class CreateInspectionScreen extends StatefulWidget {
  const CreateInspectionScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateInspectionScreen> createState() => _CreateInspectionScreenState();
}

class _CreateInspectionScreenState extends State<CreateInspectionScreen> {
  final _api = ApiService();
  final _form = InspectionFormState();
  final _locationController = TextEditingController();
  final _observationController = TextEditingController();
  final _actionController = TextEditingController();
  final _subReasonController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _hazards = [];
  List<Map<String, dynamic>> _hazardTypes = [];
  List<Map<String, dynamic>> _inspectionTypes = [];
  List<Map<String, dynamic>> _riskLevels = [];
  List<Map<String, dynamic>> _subcontractors = [];
  /// Project-scoped Site Engineers (role 7) — rebuilt on project change.
  List<Map<String, dynamic>> _seUsers = [];
  /// Project-scoped Area Incharges (role 6) — rebuilt on project change.
  List<Map<String, dynamic>> _areaInchargeUsers = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _locationController.dispose();
    _observationController.dispose();
    _actionController.dispose();
    _subReasonController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      final projects = await _api.getProjectsByUser(user.id);
      final groups = await _api.getActivityGroups();
      final hazards = await _api.getHazards();
      final hazardTypes = await _api.getHazardsTypeInspection();
      final riskLevels = await _api.getRiskLevels();
      final subcontractors = await _api.getUsersByRole(10);

      Map<String, dynamic>? record;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          ModuleKind.inspection.getByIdPath(initialId),
        );
        record = fetched.isSuccess && fetched.data != null
            ? fetched.data
            : widget.initialItem;
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _hazards = hazards.data ?? [];
        final typeRows = hazardTypes.data ?? [];
        _hazardTypes =
            typeRows.where((e) => '${e['type']}' == '1').toList();
        _inspectionTypes =
            typeRows.where((e) => '${e['type']}' == '2').toList();
        _riskLevels = riskLevels.data ?? [];
        _subcontractors = subcontractors.data ?? [];
        _existing = record;
        if (record != null) {
          _form.loadFrom(record);
          _locationController.text = _form.location;
          _observationController.text = _form.observation;
          _actionController.text = _form.action;
          _subReasonController.text = _form.subContractorReason;
          _form.recomputeRiskLevel(_riskLevels);
        }
        _refreshAssignUsers();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  /// Mirrors web `OnChangeProject`: SE / Area Incharge lists come from the
  /// selected project's `usersLst`.
  void _refreshAssignUsers() {
    final users = ProjectUsers.usersOf(_projects, _form.projectId);
    _seUsers = ProjectUsers.usersForRole(users, 7);
    _areaInchargeUsers = ProjectUsers.usersForRole(users, 6);
  }

  void _onChangeProject(int? projectId) {
    setState(() {
      _form.projectId = projectId ?? 0;
      _form.assignTo = '';
      _form.seId = 0;
      _form.siId = 0;
      _refreshAssignUsers();
    });
  }

  void _syncControllers() {
    _form.location = _locationController.text.trim();
    _form.observation = _observationController.text.trim();
    _form.action = _actionController.text.trim();
    _form.subContractorReason = _subReasonController.text.trim();
  }

  List<Map<String, dynamic>> _activitiesForGroup(int groupId) {
    for (final group in _activityGroups) {
      if (ProjectUsers.asInt(group['id']) == groupId) {
        final activities = group['activities'];
        if (activities is List) {
          return activities
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return const [];
  }

  List<Map<String, dynamic>> _riskOfType(String type) =>
      _riskLevels.where((e) => '${e['type']}' == type).toList();

  String _nameOf(List<Map<String, dynamic>> items, int id) {
    for (final item in items) {
      if (ProjectUsers.asInt(item['id']) == id) {
        return item['name']?.toString() ?? 'Item $id';
      }
    }
    return id > 0 ? 'Item $id' : '-';
  }

  Future<void> _pickImage(ValueChanged<String> onPicked) async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      onPicked(dataUrl);
      setState(() {});
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  void _goBack() {
    if (_step == 1) {
      context.go(ModuleKind.inspection.postSaveRoute);
      return;
    }
    setState(() => _step--);
  }

  void _goNext() {
    _syncControllers();
    final error = _form.validateStep(_step);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }
    if (_step >= 4) {
      _submit();
      return;
    }
    setState(() => _step++);
  }

  String _formatSaveError(String? message) {
    final text = message?.trim();
    if (text == null || text.isEmpty) {
      return 'Unable to save inspection';
    }
    final lower = text.toLowerCase();
    if (lower.contains('something went wrong') ||
        lower.contains('request entity too large') ||
        lower.contains('payload too large') ||
        lower.contains('413')) {
      return 'Upload failed. Please use a smaller photo or retake the attachment.';
    }
    return text;
  }

  Future<void> _submit() async {
    _syncControllers();
    final error = _form.validateStep(4);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _submitting = true);

    try {
      // Re-compress right before submit so image + signature stay within API limits.
      _form.issuedImages = ensureUploadDataUrl(_form.issuedImages);
      if (_form.issuedSignature.isNotEmpty && _form.issuedSignature != 'abcd') {
        _form.issuedSignature = ensureUploadDataUrl(_form.issuedSignature);
      }
      if (_form.subContractorAttach.isNotEmpty) {
        _form.subContractorAttach =
            ensureUploadDataUrl(_form.subContractorAttach);
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppSnack.error(context, e.message, title: 'Upload');
      return;
    }

    final payload = _form.buildPayload(
      userId: user.id,
      existing: _existing,
    );

    try {
      final isEdit = _form.id > 0;
      final result = isEdit
          ? await _api.updateModule(
              apiBase: ModuleKind.inspection.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.inspection.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          isEdit
              ? 'Inspection updated successfully'
              : 'Inspection created successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.inspection.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          _formatSaveError(result.message),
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

  Future<void> _pickDate({
    required DateTime initial,
    required DateTime firstDate,
    required DateTime lastDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate)
          ? firstDate
          : (initial.isAfter(lastDate) ? lastDate : initial),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickTime({
    required String current,
    required ValueChanged<String> onPicked,
  }) async {
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 0,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      ),
    );
    if (picked == null) return;
    onPicked(
      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          _header(),
          WorkPermitStepper(currentStep: _step),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Text(
                        _stepTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.brandBlue,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...switch (_step) {
                        1 => _buildStep1(),
                        2 => _buildStep2(),
                        3 => _buildStep3(),
                        _ => _buildStep4(),
                      },
                    ],
                  ),
          ),
          _footer(),
        ],
      ),
    );
  }

  String get _stepTitle => switch (_step) {
        1 => 'EHS Inspection',
        2 => 'Location & Subcon/Workmen',
        3 => 'Observation Details',
        _ => 'Attachment & Initials',
      };

  Widget _header() {
    return PageSubHeader(
      title: _form.id > 0 ? 'Edit EHS Inspection' : 'Create EHS Inspection',
      onBack: _goBack,
    );
  }

  Widget _footer() {
    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.brandBlue.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            if (_step > 1) ...[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _goBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  label: const Text('Back'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandYellow,
                    foregroundColor: AppColors.brandBlack,
                    disabledBackgroundColor:
                        AppColors.brandYellow.withValues(alpha: 0.6),
                    elevation: 1,
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: ElevatedButton(
                onPressed: _submitting || _loading ? null : _goNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      AppColors.brandBlue.withValues(alpha: 0.5),
                  elevation: 2,
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_step >= 4 ? 'Submit' : 'Next'),
                          const SizedBox(width: 8),
                          Icon(
                            _step >= 4
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStep1() {
    final activities = _activitiesForGroup(_form.activityGroupId);
    return [
      AppSelectField<int>(
        label: 'Activity Group',
        required: true,
        value: _form.activityGroupId == 0 ? null : _form.activityGroupId,
        options: _activityGroups
            .map(
              (g) => AppSelectOption(
                value: ProjectUsers.asInt(g['id']),
                label: g['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          _form.activityGroupId = v ?? 0;
          _form.activityId = 0;
        }),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Activity',
        required: true,
        enabled: _form.activityGroupId > 0,
        value: _form.activityId == 0 ? null : _form.activityId,
        options: activities
            .map(
              (a) => AppSelectOption(
                value: ProjectUsers.asInt(a['id']),
                label: a['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.activityId = v ?? 0),
      ),
      const SizedBox(height: 12),
      AppSelectField<String>(
        label: 'Observation',
        required: true,
        value: _form.observationAction.isEmpty ? null : _form.observationAction,
        options: InspectionFormState.observationOptions
            .map((name) => AppSelectOption(value: name, label: name))
            .toList(),
        onChanged: (v) => setState(() => _form.observationAction = v ?? ''),
      ),
    ];
  }

  List<Widget> _buildStep2() {
    return [
      const Text(
        'Subcontractor Details *',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.brandBlue,
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: ChoiceChip(
              label: const Text('Applicable'),
              selected: _form.isApplicable,
              onSelected: (_) => setState(() => _form.isApplicable = true),
              selectedColor: AppColors.brandYellow,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ChoiceChip(
              label: const Text('Not Applicable'),
              selected: !_form.isApplicable,
              onSelected: (_) => setState(() {
                _form.isApplicable = false;
                _form.subContractorId = 0;
              }),
              selectedColor: AppColors.brandYellow,
            ),
          ),
        ],
      ),
      if (_form.isApplicable) ...[
        const SizedBox(height: 12),
        AppSelectField<int>(
          label: 'Subcontractor',
          required: true,
          value: _form.subContractorId == 0 ? null : _form.subContractorId,
          options: _subcontractors
              .map(
                (u) => AppSelectOption(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.subContractorId = v ?? 0),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _subReasonController,
          maxLines: 2,
          decoration: _inputDecoration(hint: 'Reason'),
        ),
      ],
    ];
  }

  List<Widget> _buildStep3() {
    final today = FormDateTime.dateOnly(DateTime.now());
    final minStart = today.subtract(const Duration(days: 3));
    final riskLevelName = _form.riskLevel > 0
        ? _nameOf(_riskOfType('4'), _form.riskLevel)
        : 'Auto-calculated';

    return [
      AppSelectField<int>(
        label: 'Project Name',
        required: true,
        value: _form.projectId == 0 ? null : _form.projectId,
        options: _projects
            .map(
              (p) => AppSelectOption(
                value: ProjectUsers.asInt(p['id']),
                label: p['projectName']?.toString() ??
                    p['name']?.toString() ??
                    '',
              ),
            )
            .toList(),
        onChanged: _onChangeProject,
      ),
      const SizedBox(height: 12),
      AppSelectField<String>(
        label: 'Unsafe Act / Unsafe Condition',
        required: true,
        value: _form.conditions.isEmpty ? null : _form.conditions,
        options: InspectionFormState.conditionOptions
            .map((c) => AppSelectOption(value: c, label: c))
            .toList(),
        onChanged: (v) => setState(() => _form.conditions = v ?? ''),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Hazards',
        required: true,
        value: _form.hazards == 0 ? null : _form.hazards,
        options: _hazards
            .map(
              (h) => AppSelectOption(
                value: ProjectUsers.asInt(h['id']),
                label: h['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.hazards = v ?? 0),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Hazards Type',
        required: true,
        value: _form.hazardType == 0 ? null : _form.hazardType,
        options: _hazardTypes
            .map(
              (h) => AppSelectOption(
                value: ProjectUsers.asInt(h['id']),
                label: h['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.hazardType = v ?? 0),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Inspection Type',
        required: true,
        value: _form.inspectionType == 0 ? null : _form.inspectionType,
        options: _inspectionTypes
            .map(
              (h) => AppSelectOption(
                value: ProjectUsers.asInt(h['id']),
                label: h['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.inspectionType = v ?? 0),
      ),
      const SizedBox(height: 12),
      _label('Exact Location of Worksite', required: true),
      TextField(
        controller: _locationController,
        decoration: _inputDecoration(hint: 'Exact Location of Worksite'),
      ),
      const SizedBox(height: 12),
      _label('Observation', required: true),
      TextField(
        controller: _observationController,
        maxLines: 3,
        decoration: _inputDecoration(hint: 'Observation'),
      ),
      const SizedBox(height: 12),
      _dateTimeRow(
        title: 'Start Date / Time',
        date: _form.date,
        time: _form.time,
        onDate: () => _pickDate(
          initial: _form.date,
          firstDate: minStart,
          lastDate: today,
          onPicked: (d) => setState(() => _form.date = d),
        ),
        onTime: () => _pickTime(
          current: _form.time,
          onPicked: (t) => setState(() => _form.time = t),
        ),
      ),
      AppSelectField<int>(
        label: 'Risk Exposure',
        required: true,
        value: _form.riskExposure == 0 ? null : _form.riskExposure,
        options: _riskOfType('1')
            .map(
              (e) => AppSelectOption(
                value: ProjectUsers.asInt(e['id']),
                label: e['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          _form.riskExposure = v ?? 0;
          _form.recomputeRiskLevel(_riskLevels);
        }),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Risk Severity',
        required: true,
        value: _form.riskSecurity == 0 ? null : _form.riskSecurity,
        options: _riskOfType('2')
            .map(
              (e) => AppSelectOption(
                value: ProjectUsers.asInt(e['id']),
                label: e['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          _form.riskSecurity = v ?? 0;
          _form.recomputeRiskLevel(_riskLevels);
        }),
      ),
      const SizedBox(height: 12),
      AppSelectField<int>(
        label: 'Risk Likelihood',
        required: true,
        value: _form.likelihood == 0 ? null : _form.likelihood,
        options: _riskOfType('3')
            .map(
              (e) => AppSelectOption(
                value: ProjectUsers.asInt(e['id']),
                label: e['name']?.toString() ?? '',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          _form.likelihood = v ?? 0;
          _form.recomputeRiskLevel(_riskLevels);
        }),
      ),
      const SizedBox(height: 12),
      _label('Risk Level', required: true),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: AppFieldDecorations.selectBox(enabled: false),
        child: Text(
          riskLevelName,
          style: TextStyle(
            color: _form.riskLevel > 0
                ? AppColors.brandBlack
                : Colors.grey.shade600,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(height: 12),
      _dateTimeRow(
        title: 'Expected Closure Date / Time',
        date: _form.expectDate,
        time: _form.expectTime,
        onDate: () => _pickDate(
          initial: _form.expectDate,
          firstDate: FormDateTime.dateOnly(_form.date),
          lastDate: today.add(const Duration(days: 365)),
          onPicked: (d) => setState(() => _form.expectDate = d),
        ),
        onTime: () => _pickTime(
          current: _form.expectTime,
          onPicked: (t) => setState(() => _form.expectTime = t),
        ),
      ),
      _label('Action'),
      TextField(
        controller: _actionController,
        maxLines: 2,
        decoration: _inputDecoration(hint: 'Action'),
      ),
      const SizedBox(height: 12),
      AppSelectField<String>(
        key: ValueKey('assign_to_${_form.projectId}'),
        label: 'Assign To',
        required: true,
        enabled: _form.projectId > 0,
        value: _form.assignTo.isEmpty ? null : _form.assignTo,
        options: const [
          AppSelectOption(value: 'SE', label: 'Site Engineer'),
          AppSelectOption(value: 'SI', label: 'Area Incharge'),
        ],
        onChanged: (v) => setState(() {
          _form.assignTo = v ?? '';
          if (_form.assignTo != 'SE') _form.seId = 0;
        }),
      ),
      if (_form.assignTo == 'SE') ...[
        const SizedBox(height: 12),
        AppSelectField<int>(
          key: ValueKey('se_${_form.projectId}'),
          label: 'Site Engineer',
          required: true,
          enabled: _form.projectId > 0,
          value: ProjectUsers.dropdownValue(
            _form.seId == 0 ? null : _form.seId,
            _seUsers.map((u) => ProjectUsers.asInt(u['id'])),
          ),
          options: _seUsers
              .map(
                (u) => AppSelectOption(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.seId = v ?? 0),
        ),
      ],
      const SizedBox(height: 12),
      AppSelectField<int>(
        key: ValueKey('si_${_form.projectId}'),
        label: 'Area Incharge',
        required: false,
        enabled: _form.projectId > 0,
        value: ProjectUsers.dropdownValue(
          _form.siId == 0 ? null : _form.siId,
          _areaInchargeUsers.map((u) => ProjectUsers.asInt(u['id'])),
        ),
        options: _areaInchargeUsers
            .map(
              (u) => AppSelectOption(
                value: ProjectUsers.asInt(u['id']),
                label: ProjectUsers.userLabel(u),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.siId = v ?? 0),
      ),
    ];
  }

  List<Widget> _buildStep4() {
    final hasData = AttachmentPreview.hasData(_form.issuedImages);
    return [
      AttachmentPreview(
        label: 'Attachment *',
        data: hasData ? _form.issuedImages : null,
        height: 160,
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _pickImage((v) => setState(() => _form.issuedImages = v)),
        icon: Icon(hasData ? Icons.check_circle : Icons.attach_file),
        label: Text(hasData ? 'Change attachment' : 'Add attachment'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.brandBlue,
          side: const BorderSide(color: AppColors.brandBlue),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'Initials *',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.brandBlue,
        ),
      ),
      const SizedBox(height: 8),
      SignaturePadField(
        initialData: _form.issuedSignature.isEmpty ? null : _form.issuedSignature,
        onSignatureChanged: (v) => setState(() => _form.issuedSignature = v),
      ),
    ];
  }

  Widget _dateTimeRow({
    required String title,
    required DateTime date,
    required String time,
    required VoidCallback onDate,
    required VoidCallback onTime,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, required: true),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onTime,
                icon: const Icon(Icons.access_time, size: 18),
                label: Text(time),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brandBlue,
          ),
          children: [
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

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.inputFill,
        border: AppFieldDecorations.outlineBorder(),
        enabledBorder: AppFieldDecorations.outlineBorder(),
        focusedBorder: AppFieldDecorations.outlineBorder(width: 2),
      );
}
