import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/walk_and_talk_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/submission_history_refresh.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 3-step Walk & Talk wizard — mirrors MobileWeb `walkandtalk`.
class CreateWalkAndTalkScreen extends StatefulWidget {
  const CreateWalkAndTalkScreen({
    super.key,
    this.initialItem,
    this.forceViewOnly = false,
  });

  final Map<String, dynamic>? initialItem;
  final bool forceViewOnly;

  @override
  State<CreateWalkAndTalkScreen> createState() =>
      _CreateWalkAndTalkScreenState();
}

class _CreateWalkAndTalkScreenState extends State<CreateWalkAndTalkScreen> {
  final _api = ApiService();
  final _form = WalkAndTalkFormState();

  final _summaryController = TextEditingController();
  final _siemensPersonsController = TextEditingController(text: '0');
  final _siemensHoursController = TextEditingController(text: '0');
  final _thirdPartyPersonsController = TextEditingController(text: '0');
  final _thirdPartyHoursController = TextEditingController(text: '0');
  final _contractorPersonsController = TextEditingController(text: '0');
  final _contractorHoursController = TextEditingController(text: '0');

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _observationAreasAll = [];
  Map<String, dynamic>? _existing;

  bool get _viewOnly => widget.forceViewOnly;

  @override
  void initState() {
    super.initState();
    void refresh() {
      if (mounted) setState(() {});
    }

    _siemensHoursController.addListener(refresh);
    _thirdPartyHoursController.addListener(refresh);
    _contractorHoursController.addListener(refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _siemensPersonsController.dispose();
    _siemensHoursController.dispose();
    _thirdPartyPersonsController.dispose();
    _thirdPartyHoursController.dispose();
    _contractorPersonsController.dispose();
    _contractorHoursController.dispose();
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
      final areas = await _api.getObservationAreas();

      Map<String, dynamic>? record;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          ModuleKind.walkAndTalk.getByIdPath(initialId),
        );
        record = fetched.isSuccess && fetched.data != null
            ? fetched.data
            : widget.initialItem;
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _observationAreasAll = areas.data ?? [];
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
    _summaryController.text = _form.summary;
    _siemensPersonsController.text = '${_form.siemensNoOfPersons}';
    _siemensHoursController.text = '${_form.siemensPersonHours}';
    _thirdPartyPersonsController.text = '${_form.thirdPartyNoOfPersons}';
    _thirdPartyHoursController.text = '${_form.thirdPartyPersonHours}';
    _contractorPersonsController.text = '${_form.contractorNoOfPersons}';
    _contractorHoursController.text = '${_form.contractorPersonHours}';
    if (_form.observationAction.isNotEmpty) {
      _form.setObservationAreas(_observationAreasAll);
      final map = record['observationMap'];
      _form.applyObservationMap(map is List ? map : null);
    }
  }

  void _syncControllers() {
    _form.summary = _summaryController.text.trim();
    _form.siemensNoOfPersons =
        int.tryParse(_siemensPersonsController.text.trim()) ?? 0;
    _form.siemensPersonHours =
        int.tryParse(_siemensHoursController.text.trim()) ?? 0;
    _form.thirdPartyNoOfPersons =
        int.tryParse(_thirdPartyPersonsController.text.trim()) ?? 0;
    _form.thirdPartyPersonHours =
        int.tryParse(_thirdPartyHoursController.text.trim()) ?? 0;
    _form.contractorNoOfPersons =
        int.tryParse(_contractorPersonsController.text.trim()) ?? 0;
    _form.contractorPersonHours =
        int.tryParse(_contractorHoursController.text.trim()) ?? 0;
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

  int _activityOptionId(Map<String, dynamic> activity) {
    final id = ProjectUsers.asInt(activity['id']);
    if (id > 0) return id;
    return ProjectUsers.asInt(activity['Id']);
  }

  List<Map<String, dynamic>> _projectUsers() =>
      ProjectUsers.usersOf(_projects, _form.projectId);

  List<Map<String, dynamic>> _roles() =>
      ProjectUsers.rolesFromUsers(_projectUsers());

  List<Map<String, dynamic>> _usersForSelectedRole() =>
      ProjectUsers.usersForRole(_projectUsers(), _form.selectedUserId);

  String _projectLabel(Map<String, dynamic> project) {
    final name = project['projectName']?.toString() ??
        project['name']?.toString() ??
        '';
    return name.isEmpty
        ? 'Project ${ProjectUsers.asInt(project['id'])}'
        : name;
  }

  Future<void> _pickImage() async {
    if (_viewOnly) return;
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _form.issuedImage = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      AppSnack.error(context, e.message, title: 'Attachment');
    }
  }

  void _exitToList() {
    SubmissionHistoryRefresh.go(
      context,
      ModuleKind.walkAndTalk.postSaveRoute,
    );
  }

  void _goBack() {
    if (_step == 1) {
      _exitToList();
      return;
    }
    setState(() => _step--);
  }

  void _goNext() {
    if (_viewOnly) {
      if (_step >= 3) {
        _exitToList();
        return;
      }
      setState(() => _step++);
      return;
    }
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
    final payload = _form.buildPayload(userId: user.id);

    try {
      final isEdit = _form.id > 0;
      final result = isEdit
          ? await _api.updateModule(
              apiBase: ModuleKind.walkAndTalk.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.walkAndTalk.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        AppSnack.success(
          context,
          isEdit
              ? 'Walk & Talk updated successfully'
              : 'Walk & Talk submitted successfully',
        );
        SubmissionHistoryRefresh.go(
          context,
          ModuleKind.walkAndTalk.postSaveRoute,
        );
      } else {
        AppSnack.error(
          context,
          result.message ?? 'Unable to save Walk & Talk',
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

  InputDecoration _inputDecoration({String? hint, Widget? prefixIcon}) =>
      AppFieldDecorations.dropdown(hintText: hint).copyWith(
        prefixIcon: prefixIcon,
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
                  color: AppColors.brandBlue,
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

  Widget _sectionCard({
    required IconData icon,
    required String title,
    String? subtitle,
    required List<Widget> children,
    Color? accent,
  }) {
    final color = accent ?? AppColors.brandBlue;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.softYellow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color.withValues(alpha: 0.7),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _stepBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.brandYellow.withValues(alpha: 0.55),
            AppColors.softYellow,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.record_voice_over_outlined,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _stepTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandBlue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Step $_step of 3',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandBlue.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hintBanner(String text) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.brandBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.brandBlack,
              ),
            ),
          ),
        ],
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
    String? valueLabel,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSelectField<int>(
        label: label,
        required: required && !_viewOnly,
        value: value,
        options: options,
        enabled: enabled && !_viewOnly,
        valueLabel: valueLabel,
        onChanged: onChanged,
      ),
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    bool required = false,
    bool enabled = true,
  }) {
    final hasValue = value != null;
    final text = !hasValue
        ? 'Select date'
        : '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    final canTap = enabled && !_viewOnly;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(label, required: required && !_viewOnly),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: canTap ? onTap : null,
              borderRadius: BorderRadius.circular(AppFieldDecorations.fieldRadius),
              child: Ink(
                decoration: AppFieldDecorations.selectBox(enabled: canTap),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 20,
                        color: hasValue
                            ? AppColors.brandBlue
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: hasValue
                                ? AppColors.brandBlack
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      if (canTap)
                        Icon(
                          Icons.edit_calendar_outlined,
                          size: 18,
                          color: AppColors.brandBlue.withValues(alpha: 0.7),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    bool required = false,
    IconData icon = Icons.tag,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(label, required: required),
          TextField(
            controller: controller,
            readOnly: _viewOnly,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: _inputDecoration(
              hint: '0',
              prefixIcon: Icon(icon, color: AppColors.brandBlue, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberPair({
    required String countLabel,
    required TextEditingController countController,
    required String hoursLabel,
    required TextEditingController hoursController,
    bool required = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _numberField(
            label: countLabel,
            controller: countController,
            required: required,
            icon: Icons.groups_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _numberField(
            label: hoursLabel,
            controller: hoursController,
            required: required,
            icon: Icons.schedule_outlined,
          ),
        ),
      ],
    );
  }

  DateTime _dayAfter(DateTime date) =>
      FormDateTime.dateOnly(date).add(const Duration(days: 1));

  DateTime _farFuture() =>
      FormDateTime.dateOnly(DateTime.now()).add(const Duration(days: 365 * 2));

  Future<void> _pickDate({
    required DateTime? current,
    required DateTime firstDate,
    required DateTime lastDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    if (firstDate.isAfter(lastDate)) {
      if (!mounted) return;
      AppSnack.error(
        context,
        'Select the previous date first',
        title: 'Required',
      );
      return;
    }
    final initial = current ?? firstDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(firstDate)
          ? firstDate
          : (initial.isAfter(lastDate) ? lastDate : initial),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) onPicked(FormDateTime.dateOnly(picked));
  }

  void _onStartDatePicked(DateTime d) {
    setState(() {
      _form.issuedDate = d;
      if (!_form.assignDate.isAfter(d)) {
        _form.assignDate = _dayAfter(d);
      }
      if (_form.targetStartDate != null &&
          !_form.targetStartDate!.isAfter(d)) {
        _form.targetStartDate = null;
        _form.targetEndDate = null;
        _form.expectedClosureDate = null;
      } else {
        if (_form.targetEndDate != null &&
            _form.targetStartDate != null &&
            !_form.targetEndDate!.isAfter(_form.targetStartDate!)) {
          _form.targetEndDate = null;
          _form.expectedClosureDate = null;
        }
        if (_form.expectedClosureDate != null &&
            _form.targetEndDate != null &&
            !_form.expectedClosureDate!.isAfter(_form.targetEndDate!)) {
          _form.expectedClosureDate = null;
        }
      }
    });
  }

  void _onTargetStartPicked(DateTime d) {
    setState(() {
      _form.targetStartDate = d;
      if (_form.targetEndDate != null && !_form.targetEndDate!.isAfter(d)) {
        _form.targetEndDate = null;
        _form.expectedClosureDate = null;
      }
    });
  }

  void _onTargetEndPicked(DateTime d) {
    setState(() {
      _form.targetEndDate = d;
      if (_form.expectedClosureDate != null &&
          !_form.expectedClosureDate!.isAfter(d)) {
        _form.expectedClosureDate = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: _viewOnly
                ? 'View Walk & Talk'
                : (_form.id > 0 ? 'Edit Walk & Talk' : 'Create Walk & Talk'),
            onBack: _goBack,
          ),
          WorkPermitStepper(currentStep: _step, totalSteps: 3),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      _stepBanner(),
                      ...switch (_step) {
                        1 => _buildStep1(),
                        2 => _buildStep2(),
                        _ => _buildStep3(),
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
        1 => 'Walk & Talk',
        2 => _form.checklistLabel,
        _ => 'Attachment & Initials',
      };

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
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _submitting ? null : _goBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandBlack,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(_step == 1 ? (_viewOnly ? 'Close' : 'Cancel') : 'Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _submitting || _loading ? null : _goNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandYellow,
                  foregroundColor: AppColors.brandBlack,
                  minimumSize: const Size(0, 50),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(
                        _viewOnly
                            ? (_step == 3 ? 'Done' : 'Next')
                            : (_step == 3 ? 'Submit' : 'Next'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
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
      _sectionCard(
        icon: Icons.category_outlined,
        title: 'Activity setup',
        subtitle: 'Choose group, activity, and checklist type',
        children: [
          _hintBanner(
            'Select the checklist first — Observation Areas on the next step depend on it.',
          ),
          _selectField(
            label: 'Activity Group',
            required: true,
            value: _form.activityGroupId == 0 ? null : _form.activityGroupId,
            valueLabel: _existing?['activityGroupName']?.toString(),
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
            valueLabel: _existing?['activityName']?.toString(),
            options: activities
                .map(
                  (a) => AppSelectOption<int>(
                    value: _activityOptionId(a),
                    label: a['name']?.toString() ?? 'Activity',
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _form.activityId = v ?? 0),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppSelectField<String>(
              label: 'Checklist',
              required: !_viewOnly,
              enabled: !_viewOnly,
              value: _form.observationAction.isEmpty
                  ? null
                  : _form.observationAction,
              valueLabel: _form.checklistLabel,
              options: ChecklistConstants.walkAndTalkChecklists
                  .map(
                    (c) => AppSelectOption<String>(
                      value: c.value,
                      label: c.label,
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _form.observationAction = v ?? '';
                  _form.setObservationAreas(_observationAreasAll);
                  if (_existing != null) {
                    final map = _existing!['observationMap'];
                    _form.applyObservationMap(map is List ? map : null);
                  }
                });
              },
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildStep2() {
    final today = FormDateTime.dateOnly(DateTime.now());
    final minStart = today.subtract(const Duration(days: 3));
    final roles = _roles();
    final users = _usersForSelectedRole();
    final totalHours = (int.tryParse(_siemensHoursController.text) ?? 0) +
        (int.tryParse(_thirdPartyHoursController.text) ?? 0) +
        (int.tryParse(_contractorHoursController.text) ?? 0);

    return [
      _sectionCard(
        icon: Icons.apartment_outlined,
        title: 'Project scope',
        subtitle: 'Site and assignment',
        children: [
          _selectField(
            label: 'Project scope',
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
                _form.selectedUserId = 0;
                _form.assignTo = 0;
              });
            },
          ),
          _selectField(
            label: 'User Type',
            required: true,
            enabled: _form.projectId > 0,
            value: _form.selectedUserId == 0 ? null : _form.selectedUserId,
            valueLabel: _existing?['selectedUserName']?.toString() ??
                _existing?['designation']?.toString(),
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
                _form.selectedUserId = v ?? 0;
                _form.assignTo = 0;
              });
            },
          ),
          _selectField(
            label: 'Assign To',
            required: true,
            enabled: _form.selectedUserId > 0,
            value: _form.assignTo == 0 ? null : _form.assignTo,
            valueLabel: _existing?['assignToName']?.toString(),
            options: users
                .map(
                  (u) => AppSelectOption<int>(
                    value: ProjectUsers.asInt(u['id']),
                    label: ProjectUsers.userLabel(u),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _form.assignTo = v ?? 0),
          ),
        ],
      ),
      _sectionCard(
        icon: Icons.calendar_month_outlined,
        title: 'Contract period',
        subtitle: 'Start: today or previous 3 days · later dates must follow order',
        children: [
          _hintBanner(
            'End date after start · Target start after start · Target end after target start · Expected closure after target end',
          ),
          _dateButton(
            label: 'Start date',
            required: true,
            value: _form.issuedDate,
            onTap: () => _pickDate(
              current: _form.issuedDate,
              firstDate: minStart,
              lastDate: today,
              onPicked: _onStartDatePicked,
            ),
          ),
          _dateButton(
            label: 'End date',
            required: true,
            value: _form.assignDate,
            onTap: () => _pickDate(
              current: _form.assignDate.isAfter(_form.issuedDate)
                  ? _form.assignDate
                  : _dayAfter(_form.issuedDate),
              firstDate: _dayAfter(_form.issuedDate),
              lastDate: _farFuture(),
              onPicked: (d) => setState(() => _form.assignDate = d),
            ),
          ),
          _dateButton(
            label: 'Target start date',
            value: _form.targetStartDate,
            onTap: () => _pickDate(
              current: _form.targetStartDate,
              firstDate: _dayAfter(_form.issuedDate),
              lastDate: _farFuture(),
              onPicked: _onTargetStartPicked,
            ),
          ),
          _dateButton(
            label: 'Target end date',
            value: _form.targetEndDate,
            onTap: () {
              final targetStart = _form.targetStartDate;
              if (targetStart == null) {
                AppSnack.error(
                  context,
                  'Select target start date first',
                  title: 'Required',
                );
                return;
              }
              _pickDate(
                current: _form.targetEndDate,
                firstDate: _dayAfter(targetStart),
                lastDate: _farFuture(),
                onPicked: _onTargetEndPicked,
              );
            },
          ),
          _dateButton(
            label: 'Expected closure date',
            value: _form.expectedClosureDate,
            onTap: () {
              final targetEnd = _form.targetEndDate;
              if (targetEnd == null) {
                AppSnack.error(
                  context,
                  'Select target end date first',
                  title: 'Required',
                );
                return;
              }
              _pickDate(
                current: _form.expectedClosureDate,
                firstDate: _dayAfter(targetEnd),
                lastDate: _farFuture(),
                onPicked: (d) =>
                    setState(() => _form.expectedClosureDate = d),
              );
            },
          ),
        ],
      ),
      _sectionCard(
        icon: Icons.engineering_outlined,
        title: 'Manpower',
        subtitle: 'Total man hours: $totalHours',
        children: [
          _numberPair(
            countLabel: 'Inomotics count',
            countController: _siemensPersonsController,
            hoursLabel: 'Inomotics hours',
            hoursController: _siemensHoursController,
            required: true,
          ),
          _numberPair(
            countLabel: 'Third party count',
            countController: _thirdPartyPersonsController,
            hoursLabel: 'Third party hours',
            hoursController: _thirdPartyHoursController,
          ),
          _numberPair(
            countLabel: 'Contractor count',
            countController: _contractorPersonsController,
            hoursLabel: 'Contractor hours',
            hoursController: _contractorHoursController,
          ),
          _label('Summary'),
          TextField(
            controller: _summaryController,
            readOnly: _viewOnly,
            maxLines: 3,
            decoration: _inputDecoration(
              hint: 'Add a brief summary…',
              prefixIcon: const Icon(
                Icons.notes_outlined,
                color: AppColors.brandBlue,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
      _sectionCard(
        icon: Icons.checklist_rtl_outlined,
        title: 'Observation Area',
        subtitle: 'Points — ${_form.totalObservationScore}',
        accent: const Color(0xFF2E7D32),
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  'Total score: ${_form.totalObservationScore}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: WalkAndTalkFormState.statusOptions
                      .map(
                        (opt) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFF2E7D32)
                                  .withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            '${opt.label} — ${opt.score}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          if (_form.observationItems.isEmpty)
            _hintBanner(
              'No observation areas for the selected checklist.',
            )
          else
            ..._form.observationItems.asMap().entries.map(_observationTile),
        ],
      ),
    ];
  }

  Widget _observationTile(MapEntry<int, WalkTalkObservationItem> entry) {
    final index = entry.key;
    final item = entry.value;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.brandYellow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandBlack,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _label('Status'),
          Row(
            children: [
              for (var i = 0;
                  i < WalkAndTalkFormState.statusOptions.length;
                  i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final opt = WalkAndTalkFormState.statusOptions[i];
                      final selected = item.status == opt.value;
                      return Material(
                        color: selected
                            ? AppColors.brandBlue
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _viewOnly
                              ? null
                              : () => setState(() => item.status = opt.value),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected
                                    ? AppColors.brandBlue
                                    : AppColors.brandBlue
                                        .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  const Icon(
                                    Icons.check,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 2),
                                ],
                                Flexible(
                                  child: Text(
                                    '${opt.label} (${opt.score})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.brandBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Switch.adaptive(
                value: item.showRemark,
                activeThumbColor: AppColors.brandYellow,
                activeTrackColor:
                    AppColors.brandYellow.withValues(alpha: 0.55),
                onChanged: _viewOnly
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
          if (item.showRemark ||
              (_viewOnly && item.remark.trim().isNotEmpty)) ...[
            const SizedBox(height: 4),
            _label('Remarks'),
            TextFormField(
              key: ValueKey('remark_${item.id}'),
              initialValue: item.remark,
              enabled: !_viewOnly,
              maxLines: 2,
              onChanged: (v) => item.remark = v,
              decoration: _inputDecoration(hint: 'Enter remarks…'),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildStep3() {
    final hasImage = _form.issuedImage.trim().isNotEmpty;
    return [
      _sectionCard(
        icon: Icons.attach_file_rounded,
        title: 'Attachment',
        subtitle: 'Photo evidence for this walk & talk',
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _pickImage,
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                height: hasImage ? null : 120,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.brandBlue.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: hasImage
                    ? Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Builder(
                                builder: (context) {
                                  final bytes =
                                      Base64Image.decode(_form.issuedImage);
                                  if (bytes == null || bytes.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Image.memory(
                                    Uint8List.fromList(bytes),
                                    height: 160,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, error, stack) =>
                                        const SizedBox.shrink(),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF2E7D32),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _viewOnly
                                      ? 'Attachment on file'
                                      : 'Tap to replace attachment',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _viewOnly
                                ? Icons.hide_image_outlined
                                : Icons.add_a_photo_outlined,
                            size: 36,
                            color: AppColors.brandBlue,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _viewOnly
                                ? 'No attachment'
                                : 'Add attachment',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandBlue,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
      _sectionCard(
        icon: Icons.draw_outlined,
        title: 'Initials',
        subtitle: 'Sign to confirm this submission',
        children: [
          if (_viewOnly)
            (_form.signature.trim().isEmpty
                ? Text(
                    'No signature on file.',
                    style: TextStyle(color: Colors.grey.shade700),
                  )
                : Image.memory(
                    Uri.parse(_form.signature).data!.contentAsBytes(),
                    height: 100,
                    fit: BoxFit.contain,
                    errorBuilder: (_, error, stack) => Text(
                      'Signature on file',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ))
          else
            SignaturePadField(
              initialData: _form.signature.isEmpty ? null : _form.signature,
              onSignatureChanged: (v) => setState(() => _form.signature = v),
            ),
          const SizedBox(height: 4),
        ],
      ),
    ];
  }
}
