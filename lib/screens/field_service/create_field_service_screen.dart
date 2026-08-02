import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/field_service_form_state.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 3-step Field Service Employee wizard — mirrors MobileWeb edit-field-service-employee.
class CreateFieldServiceScreen extends StatefulWidget {
  const CreateFieldServiceScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateFieldServiceScreen> createState() =>
      _CreateFieldServiceScreenState();
}

class _CreateFieldServiceScreenState extends State<CreateFieldServiceScreen> {
  final _api = ApiService();
  final _form = FieldServiceFormState();
  final _siteController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _checkListMaster = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _siteController.dispose();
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
      final checks = await _api.getCheckLists();

      Map<String, dynamic>? record;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          ModuleKind.fieldService.getByIdPath(initialId),
        );
        if (fetched.isSuccess && fetched.data != null) {
          record = fetched.data;
        } else {
          record = widget.initialItem;
        }
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _checkListMaster = checks.data ?? [];
        _existing = record;
        if (record != null) {
          _form.loadFrom(record);
          _siteController.text = _form.siteName;
        }
        _form.applyMasterCheckpoints(_checkListMaster);
        if (_form.observationAction.trim().isEmpty) {
          _form.observationAction = FieldServiceFormState.checklistName;
        }
        // Default project on step 2 when user has mapped projects.
        if (_form.projectId <= 0 && _projects.isNotEmpty) {
          final first = _projects.first;
          _form.projectId = ProjectUsers.asInt(first['id']);
          _form.projectName = first['name']?.toString();
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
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

  int _activityIdOf(Map<String, dynamic> activity) =>
      ProjectUsers.asInt(activity['id'] ?? activity['Id']);

  List<Map<String, dynamic>> get _projectUsers =>
      ProjectUsers.usersOf(_projects, _form.projectId);

  List<Map<String, dynamic>> get _lineManagers =>
      ProjectUsers.usersForRole(_projectUsers, 22);

  void _onProjectChanged(int? projectId) {
    setState(() {
      _form.projectId = projectId ?? 0;
      _form.assignUserRoleId = 0;
      _form.assignToId = 0;
      _form.lineManagerId = 0;
      for (final p in _projects) {
        if (ProjectUsers.asInt(p['id']) == _form.projectId) {
          _form.projectName = p['name']?.toString();
          break;
        }
      }
    });
  }

  Future<void> _pickDate() async {
    final today = FormDateTime.dateOnly(DateTime.now());
    final min = today.subtract(const Duration(days: 3));
    final picked = await showDatePicker(
      context: context,
      initialDate: _form.date.isBefore(min) || _form.date.isAfter(today)
          ? today
          : _form.date,
      firstDate: min,
      lastDate: today,
    );
    if (picked == null) return;
    setState(() => _form.date = FormDateTime.dateOnly(picked));
  }

  Future<void> _pickTime() async {
    final parts = _form.time.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? TimeOfDay.now().hour,
      minute:
          int.tryParse(parts.length > 1 ? parts[1] : '') ?? TimeOfDay.now().minute,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() {
      _form.time =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _pickAttachment() async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _form.issuedImage = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  void _goBack() {
    if (_step > 1) {
      setState(() => _step -= 1);
      return;
    }
    context.go(ModuleKind.fieldService.postSaveRoute);
  }

  void _goNext() {
    final error = _form.validateStep(_step);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }
    if (_step == 1 &&
        _form.observationAction == LotoFormState.checklistName) {
      _openLotoFlow();
      return;
    }
    if (_step < 3) {
      setState(() => _step += 1);
      return;
    }
    _submit();
  }

  void _openLotoFlow() {
    String? groupName;
    for (final group in _activityGroups) {
      if (ProjectUsers.asInt(group['id']) == _form.activityGroupId) {
        groupName = group['name']?.toString();
        break;
      }
    }
    String? activityName;
    for (final activity in _activitiesForGroup(_form.activityGroupId)) {
      if (_activityIdOf(activity) == _form.activityId) {
        activityName = activity['name']?.toString();
        break;
      }
    }

    context.push(
      '${ModuleKind.fieldService.listRoute}/create-loto',
      extra: {
        'activityGroupId': _form.activityGroupId,
        'activityId': _form.activityId,
        'activityGroupName': groupName,
        'activityName': activityName,
        'observationAction': _form.observationAction,
      },
    );
  }

  Future<void> _submit() async {
    final error = _form.validateStep(3);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    // Keep names for payload display fields.
    for (final group in _activityGroups) {
      if (ProjectUsers.asInt(group['id']) == _form.activityGroupId) {
        _form.activityGroupName = group['name']?.toString();
        break;
      }
    }
    for (final activity in _activitiesForGroup(_form.activityGroupId)) {
      if (_activityIdOf(activity) == _form.activityId) {
        _form.activityName = activity['name']?.toString();
        break;
      }
    }

    setState(() => _submitting = true);
    final payload = _form.buildPayload(
      userId: user.id,
      projects: _projects,
      existing: _existing,
    );

    try {
      final isEdit = _form.id > 0;
      final result = isEdit
          ? await _api.updateModule(
              apiBase: ModuleKind.fieldService.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.fieldService.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          isEdit
              ? 'Field Service Employee Updated Successfully...!!'
              : 'Field Service Employee Added Successfully...!!',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.fieldService.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to save Field Service Employee',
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

  Widget _stepTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: AppColors.brandBlack,
        ),
      ),
    );
  }

  Widget _buildStep1() {
    final activities = _activitiesForGroup(_form.activityGroupId);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _stepTitle('Field Service Employee'),
        AppSelectField<int>(
          label: 'Activity Group',
          required: true,
          value: _form.activityGroupId == 0 ? null : _form.activityGroupId,
          options: _activityGroups
              .map(
                (g) => AppSelectOption(
                  value: ProjectUsers.asInt(g['id']),
                  label: g['name']?.toString() ?? 'Group',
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
          value: ProjectUsers.dropdownValue(
            _form.activityId == 0 ? null : _form.activityId,
            activities.map(_activityIdOf),
          ),
          options: activities
              .map(
                (a) => AppSelectOption(
                  value: _activityIdOf(a),
                  label: a['name']?.toString() ?? 'Activity',
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.activityId = v ?? 0),
        ),
        const SizedBox(height: 12),
        AppSelectField<String>(
          label: 'Checklist',
          required: true,
          value: _form.observationAction.isEmpty
              ? null
              : _form.observationAction,
          options: const [
            AppSelectOption(
              value: FieldServiceFormState.checklistName,
              label: FieldServiceFormState.checklistName,
            ),
            AppSelectOption(
              value: LotoFormState.checklistName,
              label: LotoFormState.checklistName,
            ),
          ],
          onChanged: (v) => setState(
            () => _form.observationAction = v ?? '',
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _stepTitle('Details'),
        AppSelectField<int>(
          label: 'Project Name',
          required: true,
          value: _form.projectId == 0 ? null : _form.projectId,
          options: _projects
              .map(
                (p) => AppSelectOption(
                  value: ProjectUsers.asInt(p['id']),
                  label: p['name']?.toString() ?? 'Project',
                ),
              )
              .toList(),
          onChanged: _onProjectChanged,
        ),
        const SizedBox(height: 12),
        _label('Site Name', required: true),
        TextField(
          controller: _siteController,
          decoration: _inputDecoration(hint: 'Site Name'),
          onChanged: (v) => _form.siteName = v,
        ),
        const SizedBox(height: 12),
        _label('Date & Time', required: true),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${_form.date.year}-${_form.date.month.toString().padLeft(2, '0')}-${_form.date.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.access_time, size: 18),
                label: Text(_form.time),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppSelectField<int>(
          key: ValueKey('lm_${_form.projectId}'),
          label: 'Line Manager',
          required: true,
          enabled: _form.projectId > 0,
          value: ProjectUsers.dropdownValue(
            _form.lineManagerId == 0 ? null : _form.lineManagerId,
            _lineManagers.map((u) => ProjectUsers.asInt(u['id'])),
          ),
          options: _lineManagers
              .map(
                (u) => AppSelectOption(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.lineManagerId = v ?? 0),
        ),
        const SizedBox(height: 16),
        const Text(
          'Check Points',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: AppColors.brandBlack,
          ),
        ),
        const SizedBox(height: 8),
        if (_form.checkListMaps.isEmpty)
          Text(
            'No checkpoints loaded.',
            style: TextStyle(color: Colors.grey.shade700),
          )
        else
          for (var i = 0; i < _form.checkListMaps.length; i++)
            _checkpointRow(i, _form.checkListMaps[i]),
      ],
    );
  }

  Widget _checkpointRow(int index, FieldServiceCheckItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${index + 1}. ${item.checkPoint}',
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
                onTap: () => setState(() => item.status = 1),
              ),
              _choice(
                label: 'No',
                color: AppColors.danger,
                selected: item.status == 2,
                onTap: () => setState(() => item.status = 2),
              ),
              _choice(
                label: 'N/A',
                color: AppColors.brandBlack,
                selected: item.status == 0,
                onTap: () => setState(() => item.status = 0),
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
                onChanged: (on) => setState(() {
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
              key: ValueKey('fse_remark_${item.checkListId}'),
              initialValue: item.remark,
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

  Widget _buildStep3() {
    final hasData = AttachmentMedia.hasData(_form.issuedImage);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _stepTitle('Details'),
        AttachmentPreview(
          label: 'Attachment *',
          data: hasData ? _form.issuedImage : null,
          height: 160,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickAttachment,
          icon: Icon(hasData ? Icons.check_circle : Icons.attach_file),
          label: Text(hasData ? 'File Uploaded' : 'Add attachment'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.brandBlue,
            side: const BorderSide(color: AppColors.brandBlue),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Initial *',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(height: 8),
        SignaturePadField(
          initialData:
              _form.issuedSignature.isEmpty ? null : _form.issuedSignature,
          onSignatureChanged: (v) =>
              setState(() => _form.issuedSignature = v),
        ),
      ],
    );
  }

  Widget _actionButtons() {
    final isLast = _step == 3;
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
              child: Text(_step == 1 ? 'Cancel' : 'Back'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _submitting ? null : _goNext,
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
              child: _submitting && isLast
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.brandBlack,
                      ),
                    )
                  : Text(isLast ? 'Submit' : 'Next'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _form.id > 0;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: isEdit
                ? 'Edit Field Service Employees'
                : 'Create Field Service Employees',
            onBack: _goBack,
          ),
          WorkPermitStepper(
            currentStep: _step,
            totalSteps: 3,
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_step) {
                    1 => _buildStep1(),
                    2 => _buildStep2(),
                    _ => _buildStep3(),
                  },
          ),
          if (!_loading) _actionButtons(),
        ],
      ),
    );
  }
}
