import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/sis_form_state.dart';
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

/// 3-step SIS wizard — mirrors MobileWeb `edit-safety-improvement-slip`.
class CreateSafetyImprovementScreen extends StatefulWidget {
  const CreateSafetyImprovementScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateSafetyImprovementScreen> createState() =>
      _CreateSafetyImprovementScreenState();
}

class _CreateSafetyImprovementScreenState
    extends State<CreateSafetyImprovementScreen> {
  final _api = ApiService();
  final _form = SisFormState();
  final _locationController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }

    final initial = widget.initialItem == null
        ? null
        : Map<String, dynamic>.from(widget.initialItem!);
    final initialId = ProjectUsers.asInt(initial?['id']);

    try {
      final projects = await _api.getProjectsByUser(user.id);
      final groups = await _api.getActivityGroups();
      final hazards = await _api.getSafetyConditions();

      Map<String, dynamic>? record = initial;
      if (initialId > 0) {
        try {
          final fetched = await _api.getModuleById(
            ModuleKind.safetyImprovement.getByIdPath(initialId),
          );
          if (fetched.isSuccess && fetched.data != null) {
            record = _mergeRecord(fetched.data!, initial);
          }
        } catch (_) {
          // Keep list card fields when GetById fails.
          record = initial;
        }
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _existing = record;
        if (record != null && ProjectUsers.asInt(record['id']) > 0) {
          _form.loadFrom(record);
          _locationController.text = _form.location;
          _hydrateAssigneeFields();
          // Edit opens on Details (web step 2) with prefilled values.
          _step = 2;
        }
        _form.applyHazardMaster(
          hazards.data ?? const [],
          saved: _form.safetyImprovmentMaps.isEmpty
              ? null
              : _form.safetyImprovmentMaps,
        );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      // Still apply list/history item so edit is never a blank create form.
      if (initial != null && initialId > 0) {
        _form.loadFrom(initial);
        _locationController.text = _form.location;
        _existing = initial;
        _step = 2;
      }
      setState(() => _loading = false);
    }
  }

  /// Prefer GetById, but keep history/list fields the API omits.
  Map<String, dynamic> _mergeRecord(
    Map<String, dynamic> api,
    Map<String, dynamic>? initial,
  ) {
    if (initial == null) return Map<String, dynamic>.from(api);
    final merged = Map<String, dynamic>.from(api);

    bool isBlank(dynamic value) {
      if (value == null) return true;
      if (value is String) return value.trim().isEmpty;
      if (value is List) return value.isEmpty;
      if (value is num) return value == 0;
      return false;
    }

    for (final key in const [
      'projectId',
      'projectName',
      'location',
      'segment',
      'date',
      'time',
      'description',
      'improvement',
      'assignUserId',
      'assignUserName',
      'assignDesignation',
      'assignUserRoleId',
      'assuedUserId',
      'assuedUserName',
      'assuedImages',
      'assuedSignature',
      'activityGroupId',
      'activityId',
      'activityGroupName',
      'activityName',
      'observationAction',
      'safetyImprovmentMaps',
      'safetyImprovementMaps',
      'status',
    ]) {
      if (isBlank(merged[key]) && !isBlank(initial[key])) {
        merged[key] = initial[key];
      }
    }
    return merged;
  }

  /// `assignUserRoleId` is UI-only on web — recover role/user from saved fields.
  void _hydrateAssigneeFields() {
    final users = _projectUsers();
    if (users.isEmpty) return;

    if (_form.assignUserId > 0) {
      for (final user in users) {
        if (ProjectUsers.asInt(user['id']) != _form.assignUserId) continue;
        final role = ProjectUsers.roleOf(user);
        if (role > 0) _form.assignUserRoleId = role;
        final designation = user['designation']?.toString().trim() ?? '';
        if (designation.isNotEmpty) _form.assignDesignation = designation;
        _form.assignUserName = ProjectUsers.userLabel(user);
        return;
      }
    }

    final wantName = _form.assignUserName.trim().toLowerCase();
    if (wantName.isNotEmpty) {
      for (final user in users) {
        if (ProjectUsers.userLabel(user).toLowerCase() != wantName) continue;
        _form.assignUserId = ProjectUsers.asInt(user['id']);
        final role = ProjectUsers.roleOf(user);
        if (role > 0) _form.assignUserRoleId = role;
        final designation = user['designation']?.toString().trim() ?? '';
        if (designation.isNotEmpty) _form.assignDesignation = designation;
        return;
      }
    }

    final wantRole = _form.assignDesignation.trim().toLowerCase();
    if (_form.assignUserRoleId <= 0 && wantRole.isNotEmpty) {
      for (final role in ProjectUsers.rolesFromUsers(users)) {
        final label = role['designation']?.toString().trim().toLowerCase() ?? '';
        if (label != wantRole) continue;
        _form.assignUserRoleId = ProjectUsers.asInt(role['role']);
        break;
      }
    }
  }

  List<Map<String, dynamic>> _projectUsers() =>
      ProjectUsers.usersOf(_projects, _form.projectId);

  List<Map<String, dynamic>> _roles() =>
      ProjectUsers.rolesFromUsers(_projectUsers());

  List<Map<String, dynamic>> _usersForSelectedRole() {
    final all = _projectUsers();
    if (_form.assignUserRoleId > 0) {
      return ProjectUsers.usersForRole(all, _form.assignUserRoleId);
    }
    // Edit: show the saved assignee even before role is recovered.
    if (_form.assignUserId > 0) {
      return all
          .where((u) => ProjectUsers.asInt(u['id']) == _form.assignUserId)
          .toList();
    }
    return const [];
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

  String _projectLabel(Map<String, dynamic> project) {
    final name = project['name']?.toString().trim() ?? '';
    return name.isEmpty ? 'Project ${ProjectUsers.asInt(project['id'])}' : name;
  }

  void _syncControllers() {
    _form.location = _locationController.text.trim();
  }

  void _goBack() {
    if (_step <= 1) {
      context.go(ModuleKind.safetyImprovement.postSaveRoute);
      return;
    }
    setState(() => _step -= 1);
  }

  void _goNext() {
    _syncControllers();
    final error = _form.validateStep(_step);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }
    if (_step >= 3) {
      _submit();
      return;
    }
    setState(() => _step += 1);
  }

  Future<void> _pickImage(ValueChanged<String> onPicked) async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      onPicked(dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  String _formatSaveError(String? message) {
    final text = message?.trim();
    if (text == null || text.isEmpty) {
      return 'Unable to save Safety Improvement Slip';
    }
    if (text.toLowerCase().contains('something went wrong')) {
      return 'Upload failed. Please use a smaller photo or retake the attachment.';
    }
    return text;
  }

  Future<void> _submit() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    _syncControllers();
    final error = _form.validateStep(3);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }

    setState(() => _submitting = true);
    final payload = _form.buildPayload(
      userId: user.id,
      existing: _existing,
    );

    try {
      final result = _form.id > 0
          ? await _api.updateModule(
              apiBase: ModuleKind.safetyImprovement.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.safetyImprovement.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          _form.id > 0
              ? 'Safety Improvement Slip updated successfully'
              : 'Safety Improvement Slip added successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.safetyImprovement.postSaveRoute,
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

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _label(String text, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: text,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandBlack,
                ),
              ),
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _selectField({
    required String label,
    required int? value,
    required List<AppSelectOption<int>> options,
    required ValueChanged<int?> onChanged,
    bool required = false,
    bool enabled = true,
    String? placeholder,
    String? valueLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSelectField<int>(
        label: label,
        required: required,
        value: value,
        options: options,
        enabled: enabled,
        placeholder: placeholder,
        valueLabel: valueLabel,
        onChanged: onChanged,
      ),
    );
  }

  Widget _selectStringField({
    required String label,
    required String? value,
    required List<AppSelectOption<String>> options,
    required ValueChanged<String?> onChanged,
    bool required = false,
    String? placeholder,
    String? valueLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSelectField<String>(
        label: label,
        required: required,
        value: value == null || value.isEmpty ? null : value,
        options: options,
        placeholder: placeholder,
        valueLabel: valueLabel,
        onChanged: onChanged,
      ),
    );
  }

  List<Widget> _buildStep1() {
    final activities = _activitiesForGroup(_form.activityGroupId);
    return [
      _selectField(
        label: 'Activity Group',
        required: true,
        value: _form.activityGroupId == 0 ? null : _form.activityGroupId,
        options: _activityGroups
            .map(
              (g) => AppSelectOption<int>(
                value: ProjectUsers.asInt(g['id']),
                label: g['name']?.toString() ?? 'Group',
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _form.activityGroupId = v ?? 0;
            _form.activityId = 0;
          });
        },
      ),
      _selectField(
        label: 'Activity',
        required: true,
        enabled: _form.activityGroupId > 0,
        value: _form.activityId == 0 ? null : _form.activityId,
        options: activities
            .map(
              (a) => AppSelectOption<int>(
                value: ProjectUsers.asInt(a['id']),
                label: a['name']?.toString() ?? 'Activity',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.activityId = v ?? 0),
      ),
      _selectStringField(
        label: 'Checklist',
        required: true,
        value: _form.observationAction,
        options: SisFormState.checklistOptions
            .map((name) => AppSelectOption<String>(value: name, label: name))
            .toList(),
        onChanged: (v) {
          setState(() {
            _form.observationAction = v ?? SisFormState.checklistOptions.first;
          });
        },
      ),
    ];
  }

  List<Widget> _buildStep2() {
    final today = FormDateTime.dateOnly(DateTime.now());
    final minDate = today.subtract(const Duration(days: 3));
    final roles = _roles();
    final users = _usersForSelectedRole();

    return [
      Text(
        'Details',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: AppColors.brandBlack,
        ),
      ),
      const SizedBox(height: 16),
      _selectField(
        label: 'Project Name',
        required: true,
        value: _form.projectId == 0 ? null : _form.projectId,
        valueLabel: _existing?['projectName']?.toString(),
        options: _projects
            .map(
              (p) => AppSelectOption<int>(
                value: ProjectUsers.asInt(p['id']),
                label: _projectLabel(p),
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _form.projectId = v ?? 0;
            _form.assignUserRoleId = 0;
            _form.assignDesignation = '';
            _form.assignUserId = 0;
            _form.assignUserName = '';
          });
        },
      ),
      _selectStringField(
        label: 'Segment',
        required: true,
        value: _form.segment,
        placeholder: 'Select Segment',
        valueLabel: _form.segment.isEmpty ? null : _form.segment,
        options: SisFormState.segments
            .map((name) => AppSelectOption<String>(value: name, label: name))
            .toList(),
        onChanged: (v) => setState(() => _form.segment = v ?? ''),
      ),
      _label('Date & Time', required: true),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _form.date.isBefore(minDate)
                      ? minDate
                      : (_form.date.isAfter(today) ? today : _form.date),
                  firstDate: minDate,
                  lastDate: today,
                );
                if (picked == null) return;
                setState(() => _form.date = picked);
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(
                '${_form.date.year}-${_form.date.month.toString().padLeft(2, '0')}-${_form.date.day.toString().padLeft(2, '0')}',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                final parts = _form.time.split(':');
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(
                    hour: int.tryParse(parts.first) ?? 0,
                    minute:
                        int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                  ),
                );
                if (picked == null) return;
                setState(() {
                  _form.time =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                });
              },
              icon: const Icon(Icons.access_time, size: 18),
              label: Text(_form.time),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _selectField(
        label: 'Issued To',
        required: true,
        enabled: _form.projectId > 0,
        value: _form.assignUserRoleId == 0 ? null : _form.assignUserRoleId,
        valueLabel:
            _form.assignDesignation.isEmpty ? null : _form.assignDesignation,
        placeholder: 'Select Issued To',
        options: roles
            .map(
              (r) => AppSelectOption<int>(
                value: ProjectUsers.asInt(r['role']),
                label: r['designation']?.toString() ?? 'Role',
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _form.assignUserRoleId = v ?? 0;
            var designation = '';
            for (final r in roles) {
              if (ProjectUsers.asInt(r['role']) == _form.assignUserRoleId) {
                designation = r['designation']?.toString() ?? '';
                break;
              }
            }
            _form.assignDesignation = designation;
            _form.assignUserId = 0;
            _form.assignUserName = '';
          });
        },
      ),
      _selectField(
        label: 'Choose User',
        required: true,
        enabled: _form.projectId > 0 &&
            (_form.assignUserRoleId > 0 || _form.assignUserId > 0),
        value: _form.assignUserId == 0 ? null : _form.assignUserId,
        valueLabel: _form.assignUserName.isEmpty ? null : _form.assignUserName,
        placeholder: 'Select User',
        options: users
            .map(
              (u) => AppSelectOption<int>(
                value: ProjectUsers.asInt(u['id']),
                label: ProjectUsers.userLabel(u),
              ),
            )
            .toList(),
        onChanged: (v) {
          setState(() {
            _form.assignUserId = v ?? 0;
            _form.assignUserName =
                ProjectUsers.nameForId(users, _form.assignUserId) ?? '';
          });
        },
      ),
      _label('Location', required: true),
      TextField(
        controller: _locationController,
        decoration: _inputDecoration(hint: 'Location'),
      ),
      const SizedBox(height: 16),
      _label(
        'Hazard (Unsafe Act/Unsafe Condition) to be Connected & prohibited',
      ),
      if (_form.safetyImprovmentMaps.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'No hazard conditions available.',
            style: TextStyle(color: AppColors.brandBlue),
          ),
        )
      else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.brandBlue.withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < _form.safetyImprovmentMaps.length; i++)
                _hazardRow(i),
            ],
          ),
        ),
    ];
  }

  Widget _hazardRow(int index) {
    final row = _form.safetyImprovmentMaps[index];
    final name = row['conditionName']?.toString() ?? '';
    final checked = ProjectUsers.asBool(row['isCheck']);
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.trailing,
      value: checked,
      activeColor: AppColors.brandBlue,
      title: Text(
        name,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: checked ? const Color(0xFFB42318) : AppColors.brandBlack,
        ),
      ),
      onChanged: (v) {
        setState(() {
          _form.safetyImprovmentMaps[index] = {
            ...row,
            'isCheck': v == true,
          };
        });
      },
    );
  }

  List<Widget> _buildStep3() {
    final hasImage = AttachmentPreview.hasData(_form.assuedImages);
    return [
      AttachmentPreview(
        label: 'Attachment *',
        data: hasImage ? _form.assuedImages : null,
        height: 160,
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () =>
            _pickImage((v) => setState(() => _form.assuedImages = v)),
        icon: Icon(hasImage ? Icons.check_circle : Icons.attach_file),
        label: Text(hasImage ? 'Change attachment' : 'Add attachment'),
      ),
      const SizedBox(height: 16),
      _label('Initials', required: true),
      SignaturePadField(
        initialData:
            _form.assuedSignature.isEmpty ? null : _form.assuedSignature,
        onSignatureChanged: (v) => setState(() => _form.assuedSignature = v),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _form.id > 0 ||
        ProjectUsers.asInt(widget.initialItem?['id']) > 0;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: isEdit
                ? 'Edit Safety Improvement Slip'
                : 'Create Safety Improvement Slip',
            onBack: _goBack,
          ),
          WorkPermitStepper(currentStep: _step, totalSteps: 3),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                AppColors.brandBlue.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_step == 1) ..._buildStep1(),
                            if (_step == 2) ..._buildStep2(),
                            if (_step == 3) ..._buildStep3(),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting ? null : _goBack,
                      child: Text(_step <= 1 ? 'Cancel' : 'Back'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submitting || _loading ? null : _goNext,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandYellow,
                        foregroundColor: AppColors.brandBlack,
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_step >= 3 ? 'Submit' : 'Next'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
