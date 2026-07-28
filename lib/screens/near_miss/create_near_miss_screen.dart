import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/near_miss_form_state.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/app_select_field.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// 4-step Near Miss wizard — mirrors MobileWeb `edit-incident` / near-miss.
class CreateNearMissScreen extends StatefulWidget {
  const CreateNearMissScreen({super.key, this.initialItem});

  final Map<String, dynamic>? initialItem;

  @override
  State<CreateNearMissScreen> createState() => _CreateNearMissScreenState();
}

class _CreateNearMissScreenState extends State<CreateNearMissScreen> {
  final _api = ApiService();
  final _form = NearMissFormState();

  final _locationController = TextEditingController();
  final _issueController = TextEditingController();
  final _concernController = TextEditingController();
  final _improvementController = TextEditingController();
  final _subReasonController = TextEditingController();
  final _workerReasonController = TextEditingController();

  int _step = 1;
  bool _loading = true;
  bool _submitting = false;

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _subcontractors = [];
  List<Map<String, dynamic>> _workmen = [];
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _locationController.dispose();
    _issueController.dispose();
    _concernController.dispose();
    _improvementController.dispose();
    _subReasonController.dispose();
    _workerReasonController.dispose();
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
      final workmen = await _api.getUsersByRole(13);

      Map<String, dynamic>? record;
      final initialId = ProjectUsers.asInt(widget.initialItem?['id']);
      if (initialId > 0) {
        final fetched = await _api.getModuleById(
          ModuleKind.nearMiss.getByIdPath(initialId),
        );
        record = fetched.isSuccess && fetched.data != null
            ? fetched.data
            : widget.initialItem;
      }

      if (!mounted) return;
      setState(() {
        _projects = projects.data ?? [];
        _activityGroups = groups.data ?? [];
        _subcontractors = subcontractors.data ?? [];
        _workmen = workmen.data ?? [];
        _existing = record;
        if (record != null) {
          _form.loadFrom(record);
          _locationController.text = _form.location;
          _issueController.text = _form.issue;
          _concernController.text = _form.concern;
          _improvementController.text = _form.improvement;
          _subReasonController.text = _form.subContractorReason;
          _workerReasonController.text = _form.workerReason;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _syncControllers() {
    _form.location = _locationController.text.trim();
    _form.issue = _issueController.text.trim();
    _form.concern = _concernController.text.trim();
    _form.improvement = _improvementController.text.trim();
    _form.subContractorReason = _subReasonController.text.trim();
    _form.workerReason = _workerReasonController.text.trim();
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

  int _activityOptionId(Map<String, dynamic> activity) {
    final id = ProjectUsers.asInt(activity['id']);
    if (id > 0) return id;
    return ProjectUsers.asInt(activity['Id']);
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

  void _goBack() {
    if (_step == 1) {
      context.go(ModuleKind.nearMiss.postSaveRoute);
      return;
    }
    setState(() => _step--);
  }

  void _goNext() {
    _syncControllers();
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
      return 'Unable to save near miss';
    }
    if (text.toLowerCase().contains('something went wrong')) {
      return 'Upload failed. Please use a smaller photo or retake the attachment.';
    }
    return text;
  }

  Future<void> _submit() async {
    _syncControllers();
    final error = _form.validateStep(4);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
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
              apiBase: ModuleKind.nearMiss.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: ModuleKind.nearMiss.apiBase,
              payload: payload,
            );
      if (!mounted) return;
      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEdit
                  ? 'Near Miss updated successfully'
                  : 'Near Miss created successfully',
            ),
            backgroundColor: AppColors.brandBlue,
          ),
        );
        context.go(ModuleKind.nearMiss.postSaveRoute);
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
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: _form.id > 0 ? 'Edit Near Miss' : 'Create Near Miss',
            onBack: _goBack,
          ),
          WorkPermitStepper(currentStep: _step),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Text(
                        _stepTitle,
                        textAlign: TextAlign.center,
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
        1 => 'EHS Incident',
        2 => 'Location & Subcon/Workmen',
        3 => 'Details',
        _ => 'Attachment & Initials',
      };

  Widget _footer() {
    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        color: Colors.white,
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
                onPressed: _submitting || _loading ? null : _goNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandYellow,
                  foregroundColor: AppColors.brandBlack,
                  minimumSize: const Size(0, 48),
                ),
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
                value: _activityOptionId(a),
                label: a['name']?.toString() ?? 'Activity',
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.activityId = v ?? 0),
      ),
      _selectField(
        label: 'Select Incident',
        required: true,
        value: NearMissFormState.incidentOptions
                .contains(_form.incidentAction)
            ? NearMissFormState.incidentOptions
                .indexOf(_form.incidentAction)
            : 0,
        options: [
          for (var i = 0; i < NearMissFormState.incidentOptions.length; i++)
            AppSelectOption<int>(
              value: i,
              label: NearMissFormState.incidentOptions[i],
            ),
        ],
        onChanged: (v) {
          if (v == null) return;
          setState(() {
            _form.incidentAction = NearMissFormState.incidentOptions[v];
          });
        },
      ),
    ];
  }

  List<Widget> _buildStep2() {
    return [
      _label('Subcontractor Details', required: true),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Applicable')),
          ButtonSegment(value: false, label: Text('Not Applicable')),
        ],
        selected: {_form.isApplicableSubContractor},
        onSelectionChanged: (selection) {
          setState(() {
            _form.isApplicableSubContractor = selection.first;
            if (!_form.isApplicableSubContractor) {
              _form.subContractorId = 0;
            }
          });
        },
      ),
      const SizedBox(height: 12),
      if (_form.isApplicableSubContractor)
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
      _label('Reason', required: true),
      TextField(
        controller: _subReasonController,
        maxLines: 2,
        decoration: _inputDecoration(hint: 'Reason'),
      ),
      const SizedBox(height: 16),
      _label('Workmen', required: true),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Applicable')),
          ButtonSegment(value: false, label: Text('Not Applicable')),
        ],
        selected: {_form.isApplicableWorker},
        onSelectionChanged: (selection) {
          setState(() {
            _form.isApplicableWorker = selection.first;
            if (!_form.isApplicableWorker) {
              _form.workerId = 0;
            }
          });
        },
      ),
      const SizedBox(height: 12),
      if (_form.isApplicableWorker)
        _selectField(
          label: 'Select Workmen',
          required: true,
          value: _form.workerId == 0 ? null : _form.workerId,
          options: _workmen
              .map(
                (u) => AppSelectOption<int>(
                  value: ProjectUsers.asInt(u['id']),
                  label: ProjectUsers.userLabel(u),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _form.workerId = v ?? 0),
        ),
      _label('Reason', required: true),
      TextField(
        controller: _workerReasonController,
        maxLines: 2,
        decoration: _inputDecoration(hint: 'Reason'),
      ),
    ];
  }

  List<Widget> _buildStep3() {
    final today = FormDateTime.dateOnly(DateTime.now());
    final minDate = today.subtract(const Duration(days: 3));
    final roles = _roles();
    final users = _usersForSelectedRole();

    return [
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
        onChanged: (v) {
          setState(() {
            _form.projectId = v ?? 0;
            _form.selectedUserId = 0;
            _form.assignToId = 0;
          });
        },
      ),
      _selectField(
        label: 'Issued To',
        required: true,
        enabled: _form.projectId > 0,
        value: _form.selectedUserId == 0 ? null : _form.selectedUserId,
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
            _form.assignToId = 0;
          });
        },
      ),
      _selectField(
        label: 'Choose User',
        required: true,
        enabled: _form.selectedUserId > 0,
        value: _form.assignToId == 0 ? null : _form.assignToId,
        options: users
            .map(
              (u) => AppSelectOption<int>(
                value: ProjectUsers.asInt(u['id']),
                label: ProjectUsers.userLabel(u),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _form.assignToId = v ?? 0),
      ),
      _label('Location', required: true),
      TextField(
        controller: _locationController,
        decoration: _inputDecoration(hint: 'Location'),
      ),
      const SizedBox(height: 12),
      _label('Date', required: true),
      OutlinedButton.icon(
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
      const SizedBox(height: 12),
      _label('Time', required: true),
      OutlinedButton.icon(
        onPressed: () async {
          final parts = _form.time.split(':');
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay(
              hour: int.tryParse(parts.first) ?? 0,
              minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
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
      const SizedBox(height: 12),
      _label('What Happened', required: true),
      TextField(
        controller: _issueController,
        maxLines: 3,
        decoration: _inputDecoration(hint: 'What Happened'),
      ),
      const SizedBox(height: 12),
      _label('What I have done', required: true),
      TextField(
        controller: _concernController,
        maxLines: 3,
        decoration: _inputDecoration(hint: 'What I have done'),
      ),
      const SizedBox(height: 12),
      _label('Suggestion for improvement', required: true),
      TextField(
        controller: _improvementController,
        maxLines: 3,
        decoration: _inputDecoration(hint: 'Suggestion for improvement'),
      ),
    ];
  }

  List<Widget> _buildStep4() {
    final hasImage = AttachmentPreview.hasData(_form.images);
    return [
      AttachmentPreview(
        label: 'Attachment *',
        data: hasImage ? _form.images : null,
        height: 160,
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _pickImage((v) => setState(() => _form.images = v)),
        icon: Icon(hasImage ? Icons.check_circle : Icons.attach_file),
        label: Text(hasImage ? 'Change attachment' : 'Add attachment'),
      ),
      const SizedBox(height: 16),
      _label('Initials', required: true),
      SignaturePadField(
        initialData: _form.signature.isEmpty ? null : _form.signature,
        onSignatureChanged: (v) => setState(() => _form.signature = v),
      ),
    ];
  }
}
