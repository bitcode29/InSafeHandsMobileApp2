import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/work_permit_constants.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/instruments_editor.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/precaution_checklist.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 4-step work permit wizard — mirrors MobileWeb Edit-work-permit.
class CreateWorkPermitScreen extends StatefulWidget {
  const CreateWorkPermitScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateWorkPermitScreen> createState() => _CreateWorkPermitScreenState();
}

class _CreateWorkPermitScreenState extends State<CreateWorkPermitScreen> {
  final _api = ApiService();
  final _form = WorkPermitFormState();
  final _locationController = TextEditingController();
  final _companyController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _workersController = TextEditingController();
  final _otherPpeController = TextEditingController();
  final _subReasonController = TextEditingController();
  final _commentController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _subcontractors = [];
  List<Map<String, dynamic>> _rawPrecautions = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    for (final ppe in WorkPermitConstants.ppeItems) {
      _form.ppeChecks[ppe.id] = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _locationController.dispose();
    _companyController.dispose();
    _descriptionController.dispose();
    _workersController.dispose();
    _otherPpeController.dispose();
    _subReasonController.dispose();
    _commentController.dispose();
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
      final subcontractors = await _api.getUsersByRole(10);
      final precautions = await _api.getPrecautions();

      Map<String, dynamic>? record;
      String? loadError;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          ModuleKind.workPermit.getByIdPath(initialId),
        );
        if (fetched.isSuccess && fetched.data != null) {
          record = fetched.data;
        } else {
          // History list items are sparse — do not bind them as full edit data.
          loadError = fetched.message ?? 'Unable to load work permit #$initialId';
        }
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _subcontractors = subcontractors.data ?? [];
        _rawPrecautions = precautions.data ?? [];
        _existing = record;
        if (record != null) {
          _applyRecord(record);
        }
        _loading = false;
      });
      _refreshPrecautions();
      if (loadError != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(loadError),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load work permit'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _applyRecord(Map<String, dynamic> record) {
    _form.loadFrom(record);
    _locationController.text = _form.location;
    _companyController.text = _form.company;
    _descriptionController.text = _form.description;
    _workersController.text =
        _form.noOfWorkers > 0 ? '${_form.noOfWorkers}' : '';
    _otherPpeController.text = _form.otherPPE;
    _subReasonController.text = _form.subContractorReason;
    _commentController.text = _form.seComment;

    // Keep saved checklist answers available even before master Precautions load.
    final existingMaps = record['precautionsMaps'];
    if (existingMaps is List) {
      final maps = existingMaps
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (maps.isNotEmpty) {
        _form.precautionGroups =
            WorkPermitFormState.groupsFromExistingMaps(maps);
      }
    }
  }

  List<Map<String, dynamic>> _existingPrecautionMaps() {
    final existingMaps = _existing?['precautionsMaps'];
    if (existingMaps is! List) return const [];
    return existingMaps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  void _refreshPrecautions() {
    final maps = _existingPrecautionMaps();
    List<PrecautionGroup> groups = const [];

    // Master Precautions list filtered by permit type (create + edit).
    if (_form.permitId > 0) {
      groups = WorkPermitFormState.groupsFromApi(
        _rawPrecautions,
        _form.permitId,
        existingMaps: maps,
      );
    }

    // Edit fallback: always show saved precautionsMaps if master list is empty
    // or permit type failed to bind (do not clear attached checklist answers).
    if (groups.isEmpty && maps.isNotEmpty) {
      groups = WorkPermitFormState.groupsFromExistingMaps(maps);
    }

    setState(() => _form.precautionGroups = groups);
  }

  List<Map<String, dynamic>> _usersForRole(int role) {
    return ProjectUsers.usersForRole(
      ProjectUsers.usersOf(_projects, _form.projectId),
      role,
    );
  }

  List<Map<String, dynamic>> _areaInchargeUsers() {
    return ProjectUsers.usersForAreaIncharge(
      ProjectUsers.usersOf(_projects, _form.projectId),
    );
  }

  Future<void> _pickImage(ValueChanged<String> onPicked) async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      onPicked(dataUrl);
      setState(() {});
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    }
  }

  void _syncControllersToForm() {
    _form.location = _locationController.text.trim();
    _form.company = _companyController.text.trim();
    _form.description = _descriptionController.text.trim();
    _form.noOfWorkers = int.tryParse(_workersController.text.trim()) ?? 0;
    _form.otherPPE = _otherPpeController.text.trim();
    _form.subContractorReason = _subReasonController.text.trim();
    _form.seComment = _commentController.text.trim();
  }

  void _goBack() {
    if (_step == 1) {
      context.go(ModuleKind.workPermit.postSaveRoute);
      return;
    }
    setState(() => _step--);
  }

  void _goNext() {
    _syncControllersToForm();
    final error = _form.validateStep(_step);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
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
      return 'Unable to save work permit';
    }
    if (text.toLowerCase().contains('something went wrong')) {
      return 'Upload failed. Please use a smaller photo or retake the attachment.';
    }
    return text;
  }

  Future<void> _submit() async {
    _syncControllersToForm();
    final error = _form.validateStep(4);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _submitting = true);
    final projectUsers = ProjectUsers.usersOf(_projects, _form.projectId);
    final seName = ProjectUsers.nameForId(projectUsers, user.id) ?? user.fullName;
    final siName = ProjectUsers.nameForId(projectUsers, _form.siId);
    final ehsInchargeName =
        ProjectUsers.nameForId(projectUsers, _form.ehsInchargeId);
    final payload = _form.buildPayload(
      userId: user.id,
      isDraft: false,
      existing: _existing,
      seName: seName,
      siName: siName,
      ehsInchargeName: ehsInchargeName,
    );

    try {
      final isEdit = _form.id > 0;
      final result = isEdit
          ? await _api.updateModule(
              apiBase: ModuleKind.workPermit.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.workPermit.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEdit ? 'Work Permit updated successfully' : 'Work Permit created successfully',
            ),
            backgroundColor: AppColors.brandBlue,
          ),
        );
        context.go(ModuleKind.workPermit.postSaveRoute);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_formatSaveError(result.message)),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network error. Please try again.'),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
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

  String _projectLabel(Map<String, dynamic> project) {
    final name = project['name']?.toString() ??
        project['projectName']?.toString() ??
        project['projectNo']?.toString();
    if (name != null && name.isNotEmpty) return name;
    return 'Project ${ProjectUsers.asInt(project['id'])}';
  }

  Widget _selectField({
    required String label,
    required int? value,
    required List<AppSelectOption<int>> options,
    required ValueChanged<int?> onChanged,
    bool required = false,
    bool enabled = true,
    String? placeholder,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSelectField<int>(
        label: label,
        required: required,
        placeholder: placeholder,
        value: value,
        options: options,
        onChanged: onChanged,
        enabled: enabled,
      ),
    );
  }

  String get _selectedPermitTitle => _form.permitId > 0
      ? WorkPermitConstants.titleForId(_form.permitId)
      : 'Work Permit';

  DateTime _combinedStart() =>
      FormDateTime.combine(_form.startDate, _form.startTime) ?? _form.startDate;

  DateTime _combinedEnd() =>
      FormDateTime.combine(_form.endDate, _form.endTime) ?? _form.endDate;

  DateTime get _maxEndDateTime => _combinedStart().add(const Duration(hours: 12));

  void _syncEndWithinWindow() {
    final start = _combinedStart();
    final maxEnd = _maxEndDateTime;
    var end = _combinedEnd();
    if (end.isBefore(start)) {
      _form.endDate = _form.startDate;
      _form.endTime = _form.startTime;
      return;
    }
    if (end.isAfter(maxEnd)) {
      _form.endDate = DateTime(maxEnd.year, maxEnd.month, maxEnd.day);
      _form.endTime = FormDateTime.formatTime(maxEnd);
    }
  }

  void _onStartDateTimeChanged() {
    if (FormDateTime.isFuture(_form.startDate, _form.startTime)) {
      final now = DateTime.now();
      _form.startDate = FormDateTime.dateOnly(now);
      _form.startTime = FormDateTime.formatTime(now);
    }
    _syncEndWithinWindow();
  }

  Widget _dateTimeRow({
    required String title,
    required bool isEnd,
  }) {
    final date = isEnd ? _form.endDate : _form.startDate;
    final time = isEnd ? _form.endTime : _form.startTime;
    final now = DateTime.now();
    final today = FormDateTime.dateOnly(now);
    final startMin = today.subtract(const Duration(days: 3));
    final maxEnd = _maxEndDateTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(title, required: true),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date.isAfter(isEnd ? maxEnd : today)
                        ? (isEnd ? maxEnd : today)
                        : date,
                    firstDate: isEnd ? FormDateTime.dateOnly(_form.startDate) : startMin,
                    lastDate: isEnd
                        ? FormDateTime.dateOnly(maxEnd)
                        : today,
                  );
                  if (picked == null) return;
                  setState(() {
                    if (isEnd) {
                      _form.endDate = picked;
                    } else {
                      _form.startDate = picked;
                      _onStartDateTimeChanged();
                    }
                    if (isEnd) {
                      _syncEndWithinWindow();
                    }
                  });
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final parts = time.split(':');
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
                    if (isEnd) {
                      _form.endTime = formatted;
                      _syncEndWithinWindow();
                    } else {
                      _form.startTime = formatted;
                      _onStartDateTimeChanged();
                    }
                  });
                },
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

  Widget _attachmentField({
    required String label,
    required String? data,
    required ValueChanged<String> onPicked,
    bool required = false,
  }) {
    final hasImage = Base64Image.hasData(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, required: required),
        Row(
          children: [
            IconButton.filled(
              onPressed: () => _pickImage(onPicked),
              style: IconButton.styleFrom(backgroundColor: AppColors.brandBlack),
              icon: const Icon(Icons.attach_file, color: Colors.white),
            ),
            if (hasImage)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Text('File uploaded', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
          ],
        ),
        if (hasImage) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              Uint8List.fromList(Base64Image.decode(data)!),
              height: 120,
              fit: BoxFit.contain,
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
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
    final permitTitle = _selectedPermitTitle;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader(permitTitle),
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
          options: _activitiesForGroup(_form.activityGroupId)
              .map(
                (a) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(a['id']),
                  label: a['name']?.toString() ?? 'Activity',
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.activityId = v ?? 0),
        ),
        _selectField(
          label: 'Work Permit',
          required: true,
          placeholder: 'Select Work Permit',
          value: _form.permitId == 0 ? null : _form.permitId,
          options: WorkPermitConstants.orderedPermitTypes
              .map(
                (p) => AppSelectOption<int>(value: p.id, label: p.name),
              )
              .toList(),
          onChanged: (v) {
            setState(() => _form.permitId = v ?? 0);
            _refreshPrecautions();
          },
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader('Location & Subcon/Workmen'),
        _label('Subcontractor Details', required: true),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Applicable')),
            ButtonSegment(value: false, label: Text('Not Applicable')),
          ],
          selected: {_form.isApplicableContractor},
          onSelectionChanged: (selection) {
            setState(() => _form.isApplicableContractor = selection.first);
          },
        ),
        const SizedBox(height: 8),
        if (_form.isApplicableContractor) ...[
          _selectField(
            label: 'Subcontractor',
            required: true,
            value: _form.subContractorId == 0 ? null : _form.subContractorId,
            options: _subcontractors
                .map(
                  (u) => AppSelectOption<int>(
                    value: ProjectUsers.asInt(u['id']),
                    label: ProjectUsers.userLabel(u),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _form.subContractorId = v ?? 0),
          ),
          _label('Reason'),
          TextField(
            controller: _subReasonController,
            maxLines: 2,
            decoration: _inputDecoration(hint: 'Reason'),
          ),
          const SizedBox(height: 12),
          _attachmentField(
            label: 'Attachment',
            data: _form.subContractorAttach,
            onPicked: (v) => _form.subContractorAttach = v,
          ),
        ],
      ],
    );
  }

  Widget _buildStep3() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader('Details'),
        _selectField(
          label: 'Project Name',
          required: true,
          value: _form.projectId == 0 ? null : _form.projectId,
          options: _projects
              .map(
                (p) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(p['id']),
                  label: _projectLabel(p),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() {
            _form.projectId = v ?? 0;
            _form.siId = 0;
            _form.ehsInchargeId = 0;
          }),
        ),
        _label('Exact Location of Worksite', required: true),
        TextField(
          controller: _locationController,
          decoration: _inputDecoration(hint: 'Exact Location of Worksite'),
        ),
        const SizedBox(height: 12),
        _label('Working Agency', required: true),
        TextField(
          controller: _companyController,
          decoration: _inputDecoration(hint: 'Working Agency'),
        ),
        const SizedBox(height: 12),
        _label('Description Of Work', required: true),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          decoration: _inputDecoration(hint: 'Description Of Work'),
        ),
        const SizedBox(height: 12),
        _dateTimeRow(title: 'Start Date & Time', isEnd: false),
        _dateTimeRow(title: 'End Date & Time', isEnd: true),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.softYellow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Work permit duration cannot exceed 12 hours.',
            style: TextStyle(fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        _label('Work Precautions', required: true),
        PrecautionChecklist(
          groups: _form.precautionGroups,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),
        _label('Tools/Instruments to be used', required: true),
        InstrumentsEditor(
          instruments: _form.instruments,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),
        _label('No. of Persons Working for this work', required: true),
        TextField(
          controller: _workersController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _inputDecoration(hint: 'No. of Persons Working for this work'),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Do you want to add PPEs',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.brandBlue),
          ),
          value: _form.isPPEs,
          onChanged: (v) => setState(() => _form.isPPEs = v),
        ),
        if (_form.isPPEs) ...[
          _label('Safety precautions for any other activity', required: true),
          ...WorkPermitConstants.ppeItems.map((ppe) {
            final checked = _form.ppeChecks[ppe.id] ?? false;
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                ppe.name,
                style: TextStyle(
                  color: checked ? const Color(0xFF2E7D32) : AppColors.brandBlack,
                ),
              ),
              value: checked,
              onChanged: (v) {
                setState(() => _form.ppeChecks[ppe.id] = v ?? false);
              },
            );
          }),
          _label('Other PPE'),
          TextField(
            controller: _otherPpeController,
            maxLines: 2,
            decoration: _inputDecoration(hint: 'Other PPE'),
          ),
          const SizedBox(height: 12),
        ],
        _selectField(
          label: 'Area Incharge',
          required: true,
          enabled: _form.projectId > 0,
          value: _form.siId == 0 ? null : _form.siId,
          options: _areaInchargeUsers()
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.siId = v ?? 0),
        ),
        _selectField(
          label: 'EHS Incharge',
          required: true,
          enabled: _form.projectId > 0,
          value: _form.ehsInchargeId == 0 ? null : _form.ehsInchargeId,
          options: _usersForRole(2)
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.ehsInchargeId = v ?? 0),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _stepHeader('Details'),
        _attachmentField(
          label: 'Attachment',
          required: true,
          data: _form.seImage,
          onPicked: (v) => _form.seImage = v,
        ),
        _label('Comment'),
        TextField(
          controller: _commentController,
          maxLines: 2,
          decoration: _inputDecoration(hint: 'Comment'),
        ),
        const SizedBox(height: 12),
        _label('Initials', required: true),
        SignaturePadField(
          initialData: _form.seSignature,
          onSignatureChanged: (v) => _form.seSignature = v,
        ),
      ],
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
            title: isEdit ? 'Edit Work Permit' : 'Create Work Permit',
            detail: _form.permitId > 0 ? _selectedPermitTitle : null,
            onBack: _goBack,
          ),
          WorkPermitStepper(currentStep: _step),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : switch (_step) {
                    1 => _buildStep1(),
                    2 => _buildStep2(),
                    3 => _buildStep3(),
                    4 => _buildStep4(),
                    _ => const SizedBox.shrink(),
                  },
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _goBack,
                    style: ElevatedButton.styleFrom(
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
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(_step == 4 ? 'Submit' : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
