import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/toolbox_talk_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 3-step toolbox talk wizard — mirrors MobileWeb create-toolboxtalk.
class CreateToolboxTalkScreen extends StatefulWidget {
  const CreateToolboxTalkScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateToolboxTalkScreen> createState() =>
      _CreateToolboxTalkScreenState();
}

class _CreateToolboxTalkScreenState extends State<CreateToolboxTalkScreen> {
  final _api = ApiService();
  final _form = ToolboxTalkFormState();
  final _workPermitController = TextEditingController();
  final _companyController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _contractors = [];
  List<Map<String, dynamic>> _supervisors = [];
  List<Map<String, dynamic>> _talkTypes = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _workPermitController.dispose();
    _companyController.dispose();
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
      final contractors = await _api.getUsersByRole(10);
      final supervisors = await _api.getUsersByRole(11);
      final talkTypes = await _api.getToolboxTalkTypes();

      Map<String, dynamic>? record;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          '${ModuleKind.toolboxTalk.apiBase}${AppConfig.getByIdPath}$initialId',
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
        _contractors = contractors.data ?? [];
        _supervisors = supervisors.data ?? [];
        _talkTypes = (talkTypes.data ?? []).reversed.toList();
        _existing = record;
        if (record != null) {
          _applyRecord(record);
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _applyRecord(Map<String, dynamic> record) {
    _form.loadFrom(record);
    _workPermitController.text = _form.workPermitNo;
    _companyController.text = _form.company;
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

  List<Map<String, dynamic>> _projectUsers() =>
      ProjectUsers.usersOf(_projects, _form.projectId);

  List<Map<String, dynamic>> _rolesForProject() {
    final users = _projectUsers();
    final roles = ProjectUsers.rolesFromUsers(users);
    if (_form.assignUserRoleId > 0 &&
        !roles.any((r) => ProjectUsers.asInt(r['role']) == _form.assignUserRoleId)) {
      roles.add({
        'role': _form.assignUserRoleId,
        'designation': _existing?['assignUserRoleName']?.toString() ??
            'Role ${_form.assignUserRoleId}',
      });
    }
    return roles;
  }

  List<Map<String, dynamic>> _assigneesForRole() {
    final users =
        ProjectUsers.usersForRole(_projectUsers(), _form.assignUserRoleId);
    if (_form.assignToId > 0 &&
        !users.any((u) => ProjectUsers.asInt(u['id']) == _form.assignToId)) {
      users.insert(0, {
        'id': _form.assignToId,
        'firstName': _existing?['assignUserName']?.toString() ?? 'User',
        'lastName': '',
      });
    }
    return users;
  }

  List<Map<String, dynamic>> _talkTypesForSelected() {
    final talkType = _form.talkType;
    if (talkType <= 0) return const [];
    return _talkTypes.where((item) {
      return ProjectUsers.asInt(item['talkType']) == talkType;
    }).toList();
  }

  void _syncControllers() {
    _form.workPermitNo = _workPermitController.text.trim();
    _form.company = _companyController.text.trim();
  }

  void _goBack() {
    if (_step == 1) {
      context.go(ModuleKind.toolboxTalk.postSaveRoute);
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
    if (_step >= 3) {
      _submit();
      return;
    }
    setState(() => _step++);
  }

  Future<void> _submit() async {
    _syncControllers();
    final error = _form.validateStep(3);
    if (error != null) {
      AppSnack.error(context, error, title: 'Required');
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _submitting = true);
    final payload = _form.buildPayload(
      userId: user.id,
      existing: _existing,
    );

    try {
      final isEdit = _form.id > 0;
      final result = isEdit
          ? await _api.updateModule(
              apiBase: ModuleKind.toolboxTalk.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.toolboxTalk.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          isEdit
              ? 'Toolbox Talk updated successfully'
              : 'Toolbox Talk created successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.toolboxTalk.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to save toolbox talk',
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
              const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger)),
          ],
        ),
      ),
    );
  }

  Widget _selectField({
    required String label,
    required int? value,
    required List<AppSelectOption<int>> options,
    required ValueChanged<int?> onChanged,
    bool required = false,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSelectField<int>(
        label: label,
        required: required,
        value: value,
        options: options,
        onChanged: onChanged,
        enabled: enabled,
      ),
    );
  }

  Widget _stepHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.brandBlack,
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader('Toolbox Talk'),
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
          onChanged: (v) => setState(() {
            _form.activityGroupId = v ?? 0;
            _form.activityId = 0;
          }),
        ),
        _selectField(
          label: 'Activity',
          required: true,
          enabled: _form.activityGroupId > 0,
          value: _form.activityId == 0 ? null : _form.activityId,
          options: _activitiesForGroup(_form.activityGroupId)
              .map(
                (a) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(a['id'] ?? a['Id']),
                  label: a['name']?.toString() ?? 'Activity',
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.activityId = v ?? 0),
        ),
        _selectField(
          label: 'Checklist',
          required: true,
          value: _form.talkType == 0 ? null : _form.talkType,
          options: ChecklistConstants.toolboxTalkChecklists
              .map(
                (c) => AppSelectOption<int>(
                  value: int.tryParse(c.value) ?? 0,
                  label: c.label,
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.talkType = v ?? 0),
        ),
      ],
    );
  }

  Widget _buildWorkDateTimeRow() {
    final now = DateTime.now();
    final today = FormDateTime.dateOnly(now);
    final minDate = today.subtract(const Duration(days: 3));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Date', required: true),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _form.workDate.isAfter(today) ? today : _form.workDate,
                    firstDate: minDate,
                    lastDate: today,
                  );
                  if (picked == null) return;
                  setState(() {
                    _form.workDate = picked;
                    if (FormDateTime.isFuture(_form.workDate, _form.workTime)) {
                      _form.workTime = FormDateTime.formatTime(now);
                    }
                  });
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${_form.workDate.year}-${_form.workDate.month.toString().padLeft(2, '0')}-${_form.workDate.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final parts = _form.workTime.split(':');
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: int.tryParse(parts.first) ?? 0,
                      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                    ),
                  );
                  if (picked == null) return;
                  final formatted =
                      '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                  setState(() {
                    if (FormDateTime.isFuture(_form.workDate, formatted)) {
                      _form.workTime = FormDateTime.formatTime(now);
                    } else {
                      _form.workTime = formatted;
                    }
                  });
                },
                icon: const Icon(Icons.access_time, size: 18),
                label: Text(_form.workTime),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildTalkTypeCard() {
    final sections = _talkTypesForSelected();
    if (sections.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildTalkTypeCollapsible(sections[i], initiallyExpanded: true),
        ],
      ],
    );
  }

  Widget _buildTalkTypeCollapsible(
    Map<String, dynamic> content, {
    required bool initiallyExpanded,
  }) {
    final talks = content['talks'];
    final items = talks is List
        ? talks.whereType<Map>().toList()
        : const <Map>[];
    if (items.isEmpty) return const SizedBox.shrink();

    final title = content['typeName']?.toString().trim();
    final heading = (title == null || title.isEmpty)
        ? 'Following precautions need to be taken'
        : (title.endsWith(':') ? title.substring(0, title.length - 1) : title);

    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.12)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          iconColor: AppColors.brandBlue,
          collapsedIconColor: AppColors.brandBlue,
          title: Text(
            heading,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.brandBlack,
            ),
          ),
          children: [
            for (var i = 0; i < items.length; i++)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 6),
                  child: Text(
                    '${i + 1}. ${items[i]['name']?.toString() ?? ''}',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader(_form.checklistLabel.isEmpty ? 'Toolbox Talk' : _form.checklistLabel),
        _selectField(
          label: 'Project scope',
          required: true,
          value: _form.projectId == 0 ? null : _form.projectId,
          options: _projects
              .map(
                (p) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(p['id']),
                  label: p['name']?.toString() ?? 'Project',
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _form.projectId = v ?? 0;
            _form.assignUserRoleId = 0;
            _form.assignToId = 0;
          }),
        ),
        _selectField(
          label: 'User Type',
          required: true,
          enabled: _form.projectId > 0,
          value: _form.assignUserRoleId == 0 ? null : _form.assignUserRoleId,
          options: _rolesForProject()
              .map(
                (r) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(r['role']),
                  label: r['designation']?.toString() ?? 'Role',
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _form.assignUserRoleId = v ?? 0;
            _form.assignToId = 0;
          }),
        ),
        _selectField(
          label: 'Assign To',
          required: true,
          enabled: _form.assignUserRoleId > 0,
          value: _form.assignToId == 0 ? null : _form.assignToId,
          options: _assigneesForRole()
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.assignToId = v ?? 0),
        ),
        _label('Work Permit Number', required: true),
        TextField(
          controller: _workPermitController,
          keyboardType: TextInputType.text,
          decoration: _inputDecoration(hint: 'Work Permit Number'),
        ),
        const SizedBox(height: 12),
        _label('Name of Company', required: true),
        TextField(
          controller: _companyController,
          decoration: _inputDecoration(hint: 'Name of Company'),
        ),
        const SizedBox(height: 12),
        _selectField(
          label: 'Contractor',
          required: true,
          value: _form.contractorId == 0 ? null : _form.contractorId,
          options: _contractors
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.contractorId = v ?? 0),
        ),
        _selectField(
          label: 'Name of Supervisor',
          required: true,
          value: _form.supervisorId == 0 ? null : _form.supervisorId,
          options: _supervisors
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.supervisorId = v ?? 0),
        ),
        _buildWorkDateTimeRow(),
        _buildTalkTypeCard(),
      ],
    );
  }

  Widget _buildStep3() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader('Toolbox Talk'),
        _label('Add Initials', required: true),
        SignaturePadField(
          initialData: _form.issuedSignature.isEmpty ? null : _form.issuedSignature,
          onSignatureChanged: (value) => _form.issuedSignature = value,
        ),
      ],
    );
  }

  Widget _actionButtons() {
    final isFirst = _step == 1;
    final isLast = _step == 3;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      color: AppColors.cream,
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
              child: Text(isFirst ? 'Cancel' : 'Back'),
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
            title: isEdit ? 'Edit Toolbox Talk' : 'Create Toolbox Talk',
            onBack: _goBack,
          ),
          WorkPermitStepper(currentStep: _step, totalSteps: 3),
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
