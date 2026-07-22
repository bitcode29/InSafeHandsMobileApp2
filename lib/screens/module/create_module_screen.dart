import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/image_upload.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/widgets/module_extended_fields.dart';
import 'package:insafehands/widgets/page_sub_header.dart';
import 'package:insafehands/widgets/signature_pad_field.dart';
import 'package:insafehands/widgets/work_permit_stepper.dart';
import 'package:provider/provider.dart';

/// Create / edit form for checklist / incident / inspection modules.
class CreateModuleScreen extends StatefulWidget {
  const CreateModuleScreen({
    super.key,
    required this.kind,
    this.initialItem,
  });

  final ModuleKind kind;
  final Map<String, dynamic>? initialItem;

  @override
  State<CreateModuleScreen> createState() => _CreateModuleScreenState();
}

class _CreateModuleScreenState extends State<CreateModuleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _primaryController = TextEditingController();
  final _secondaryController = TextEditingController();
  final _api = ApiService();

  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _activityGroups = [];
  List<Map<String, dynamic>> _contractors = [];
  List<Map<String, dynamic>> _supervisors = [];
  Map<String, dynamic>? _existingItem;
  final _extendedForm = ModuleFormState();
  int? _projectId;
  bool _loadingProjects = true;
  bool _loadingLookups = false;
  bool _loadingRecord = false;
  bool _submitting = false;
  int _suggestionStep = 1;

  bool get _isSuggestionWizard => widget.kind == ModuleKind.suggestion;

  bool get _isEditMode => _recordId > 0;

  int get _recordId {
    final value = _existingItem?['id'] ?? widget.initialItem?['id'];
    return _asInt(value);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadProjects();
      await _loadLookups();
      await _loadExistingRecord();
    });
  }

  @override
  void dispose() {
    _locationController.dispose();
    _primaryController.dispose();
    _secondaryController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingRecord() async {
    final initial = widget.initialItem;
    final initialId = _asInt(initial?['id']);

    if (initialId <= 0) return;

    if (widget.kind.fetchRecordOnOpen) {
      setState(() => _loadingRecord = true);
      try {
        final result =
            await _api.getModuleById(widget.kind.getByIdPath(initialId));
        if (!mounted) return;
        if (result.isSuccess && result.data != null) {
          _applyItemToForm(result.data!);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message ?? 'Unable to load record'),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load record'),
            backgroundColor: AppColors.danger,
          ),
        );
      } finally {
        if (mounted) setState(() => _loadingRecord = false);
      }
      return;
    }

    if (initial != null) {
      _applyItemToForm(initial);
    }
  }

  void _applyItemToForm(Map<String, dynamic> item) {
    setState(() {
      _existingItem = Map<String, dynamic>.from(item);
      _projectId = widget.kind.projectIdFromItem(item);
      _locationController.text = item['location']?.toString() ?? '';
      _primaryController.text = widget.kind.primaryValueFromItem(item);
      _secondaryController.text = widget.kind.secondaryValueFromItem(item);
      _extendedForm.loadFrom(item, widget.kind);
    });
  }

  Future<void> _loadLookups() async {
    if (!widget.kind.usesExtendedCreateForm) return;

    setState(() => _loadingLookups = true);
    try {
      final groups = await _api.getActivityGroups();
      List<Map<String, dynamic>> contractors = const [];
      List<Map<String, dynamic>> supervisors = const [];

      if (widget.kind == ModuleKind.toolboxTalk) {
        final contractorResult = await _api.getUsersByRole(10);
        final supervisorResult = await _api.getUsersByRole(11);
        contractors = contractorResult.data ?? const [];
        supervisors = supervisorResult.data ?? const [];
      }

      if (!mounted) return;
      setState(() {
        _activityGroups = groups.data ?? const [];
        _contractors = contractors;
        _supervisors = supervisors;
        _loadingLookups = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingLookups = false);
    }
  }

  Future<void> _loadProjects() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      setState(() => _loadingProjects = false);
      return;
    }

    try {
      final result = await _api.getProjectsByUser(user.id);
      if (!mounted) return;
      setState(() {
        _projects = result.data ?? [];
        if (_projectId == null || _projectId == 0) {
          if (_projects.isNotEmpty) {
            _projectId = _asInt(_projects.first['id']);
          } else if (user.projectIds.isNotEmpty) {
            _projectId = _asInt(user.projectIds.first);
            _projects = user.projectIds
                .map(
                  (id) => {
                    'id': id,
                    'name': 'Project $id',
                  },
                )
                .toList();
          }
        }
        _loadingProjects = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProjects = false);
    }
  }

  Future<void> _pickSuggestionImage() async {
    try {
      final dataUrl = await pickCompressedImageDataUrl();
      if (dataUrl == null) return;
      setState(() => _extendedForm.issuedImage = dataUrl);
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.danger),
      );
    }
  }

  bool _validateSuggestionDateTime() {
    if (FormDateTime.isFuture(_extendedForm.date, _extendedForm.time)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Date and time cannot be in the future')),
      );
      return false;
    }
    return true;
  }

  bool _validateSuggestionStep1() {
    if (!_formKey.currentState!.validate()) return false;
    if (_projectId == null || _projectId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return false;
    }
    if (!_validateSuggestionDateTime()) return false;
    if (_extendedForm.selectedRole <= 0 || _extendedForm.assignToId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select user type and assign to')),
      );
      return false;
    }
    return true;
  }

  bool _validateSuggestionStep2() {
    if (_extendedForm.issuedImage.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attachment is required')),
      );
      return false;
    }
    if (_extendedForm.issuedSignature.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Initials are required')),
      );
      return false;
    }
    return true;
  }

  void _goSuggestionNext() {
    if (!_validateSuggestionStep1()) return;
    setState(() => _suggestionStep = 2);
  }

  void _goSuggestionBack() {
    if (_suggestionStep == 2) {
      setState(() => _suggestionStep = 1);
      return;
    }
    context.go(widget.kind.postSaveRoute);
  }

  void _exitCreateForm() {
    context.go(widget.kind.postSaveRoute);
  }

  String _formatSaveError(String? message) {
    final text = message?.trim();
    if (text == null || text.isEmpty) {
      return 'Unable to save. Please try again.';
    }
    if (text.toLowerCase().contains('something went wrong')) {
      return 'Upload failed. Please use a smaller photo or retake the attachment.';
    }
    return text;
  }

  Future<void> _submit({required bool isDraft}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null || _projectId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return;
    }

    if (_isSuggestionWizard) {
      if (!_validateSuggestionDateTime()) return;
      if (_extendedForm.selectedRole <= 0 || _extendedForm.assignToId <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select user type and assign to')),
        );
        return;
      }
      if (!isDraft && !_validateSuggestionStep2()) return;
      if (!isDraft) {
        if (isUploadDataUrlTooLarge(_extendedForm.issuedImage)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(uploadTooLargeMessage('Attachment')),
              backgroundColor: AppColors.danger,
            ),
          );
          return;
        }
        if (isUploadDataUrlTooLarge(_extendedForm.issuedSignature)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(uploadTooLargeMessage('Initials')),
              backgroundColor: AppColors.danger,
            ),
          );
          return;
        }
      }
    }

    if (widget.kind.usesExtendedCreateForm && !isDraft && !_isSuggestionWizard) {
      if (widget.kind == ModuleKind.workPermit) {
        if (_extendedForm.activityGroupId <= 0 ||
            _extendedForm.activityId <= 0 ||
            _extendedForm.permitId <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please select activity group, activity, and permit type'),
            ),
          );
          return;
        }
      } else if (widget.kind == ModuleKind.suggestion ||
          widget.kind == ModuleKind.toolboxTalk ||
          widget.kind == ModuleKind.walkAndTalk) {
        final role = widget.kind == ModuleKind.suggestion
            ? _extendedForm.selectedRole
            : _extendedForm.assignUserRoleId;
        if (role <= 0 || _extendedForm.assignToId <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select user type and assign to')),
          );
          return;
        }
        if (widget.kind == ModuleKind.toolboxTalk ||
            widget.kind == ModuleKind.walkAndTalk) {
          if (_extendedForm.activityGroupId <= 0 ||
              _extendedForm.activityId <= 0 ||
              _extendedForm.checklistValue.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please complete activity and checklist')),
            );
            return;
          }
        }
        if (widget.kind == ModuleKind.toolboxTalk) {
          if (_extendedForm.workPermitNo.trim().isEmpty ||
              _extendedForm.company.trim().isEmpty ||
              _extendedForm.contractorId <= 0 ||
              _extendedForm.supervisorId <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please complete work details')),
            );
            return;
          }
        }
      }
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    setState(() => _submitting = true);

    final payload = widget.kind.mergePayload(
      existing: _existingItem ?? widget.initialItem,
      userId: user.id,
      projectId: _projectId!,
      location: _locationController.text.trim(),
      primary: _primaryController.text.trim(),
      secondary: _secondaryController.text.trim(),
      isDraft: isDraft,
    );
    _extendedForm.applyTo(payload, widget.kind);

    try {
      final result = _isEditMode
          ? await _api.updateModule(
              apiBase: widget.kind.apiBase,
              payload: payload,
            )
          : await _api.createModule(
              apiBase: widget.kind.apiBase,
              payload: payload,
            );
      if (!mounted) return;

      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? (isDraft
                      ? '${widget.kind.title} draft updated'
                      : '${widget.kind.title} updated successfully')
                  : (isDraft
                      ? '${widget.kind.title} saved as draft'
                      : '${widget.kind.title} created successfully'),
            ),
            backgroundColor: AppColors.brandBlue,
          ),
        );
        context.go(widget.kind.postSaveRoute);
      } else {
        final message = _formatSaveError(result.message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.danger,
        ),
      );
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

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _projectLabel(Map<String, dynamic> project) {
    final name = project['name']?.toString() ??
        project['projectName']?.toString() ??
        project['projectNo']?.toString();
    if (name != null && name.isNotEmpty) return name;
    return 'Project ${_asInt(project['id'])}';
  }

  List<Map<String, dynamic>> get _projectsForDropdown {
    if (_projectId == null || _projectId == 0) return _projects;
    final exists = _projects.any((p) => _asInt(p['id']) == _projectId);
    if (exists) return _projects;

    final item = _existingItem ?? widget.initialItem;
    return [
      ..._projects,
      {
        'id': _projectId,
        'name': item?['projectName']?.toString() ?? 'Project $_projectId',
        'usersLst': item?['usersLst'] ?? const [],
      },
    ];
  }

  int? get _validProjectId {
    final ids = _projectsForDropdown.map((p) => _asInt(p['id']));
    return ProjectUsers.dropdownValue(_projectId, ids);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final loading = _loadingProjects || _loadingRecord || _loadingLookups;

    return ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          PageSubHeader(
            title: _isEditMode ? 'Edit ${kind.title}' : 'Create ${kind.title}',
            onBack: _isSuggestionWizard ? _goSuggestionBack : _exitCreateForm,
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        if (_isSuggestionWizard) ...[
                          WorkPermitStepper(
                            currentStep: _suggestionStep,
                            totalSteps: 2,
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (!_isSuggestionWizard || _suggestionStep == 1)
                          Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  AppColors.brandBlue.withValues(alpha: 0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.brandBlue
                                    .withValues(alpha: 0.06),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.softYellow,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      kind.icon,
                                      color: AppColors.brandBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      kind.subtitle,
                                      style: TextStyle(
                                        color: AppColors.brandBlue
                                            .withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Project *',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brandBlue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<int>(
                                key: ValueKey(
                                  'project_${_validProjectId}_${_projectsForDropdown.length}',
                                ),
                                initialValue: _validProjectId,
                                isExpanded: true,
                                decoration: AppFieldDecorations.dropdown(),
                                hint: const Text('Select project'),
                                items: _projectsForDropdown.map((project) {
                                  final id = _asInt(project['id']);
                                  return DropdownMenuItem<int>(
                                    value: id,
                                    child: Text(
                                      _projectLabel(project),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _projectId = value;
                                    _extendedForm.assignToId = 0;
                                    _extendedForm.selectedRole = 0;
                                    _extendedForm.assignUserRoleId = 0;
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value == 0) {
                                    return 'Project is required';
                                  }
                                  return null;
                                },
                              ),
                              if (_projects.isEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'No projects found for your account.',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              if (!_isSuggestionWizard) ...[
                                const SizedBox(height: 16),
                                const Text(
                                  'Location *',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandBlue,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _locationController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter location',
                                    filled: true,
                                    fillColor: AppColors.inputFill,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Location is required';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 16),
                              Text(
                                '${kind.primaryFieldLabel} *',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brandBlue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _primaryController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText: 'Enter ${kind.primaryFieldLabel}',
                                  filled: true,
                                  fillColor: AppColors.inputFill,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return '${kind.primaryFieldLabel} is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              Text(
                                kind.secondaryFieldLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.brandBlue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _secondaryController,
                                maxLines: 3,
                                decoration: InputDecoration(
                                  hintText: 'Enter ${kind.secondaryFieldLabel}',
                                  filled: true,
                                  fillColor: AppColors.inputFill,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                              if (kind.usesExtendedCreateForm)
                                ModuleExtendedFields(
                                  kind: kind,
                                  formState: _extendedForm,
                                  projects: _projectsForDropdown,
                                  projectId: _projectId,
                                  activityGroups: _activityGroups,
                                  contractors: _contractors,
                                  supervisors: _supervisors,
                                  existingItem: _existingItem,
                                  onChanged: () => setState(() {}),
                                ),
                            ],
                          ),
                        ),
                        if (_isSuggestionWizard && _suggestionStep == 2)
                          _buildSuggestionStep2(),
                        const SizedBox(height: 20),
                        if (_isSuggestionWizard)
                          _buildSuggestionActions()
                        else
                          Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _submitting
                                    ? null
                                    : () => _submit(isDraft: true),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.brandBlue,
                                  side: const BorderSide(
                                    color: AppColors.brandBlue,
                                  ),
                                  minimumSize: const Size(0, 48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(_isEditMode ? 'Update Draft' : 'Save Draft'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _submitting
                                    ? null
                                    : () => _submit(isDraft: false),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                ),
                                child: _submitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.brandBlack,
                                        ),
                                      )
                                    : Text(_isEditMode ? 'Update' : 'Submit'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionStep2() {
    final imageBytes = Base64Image.decode(_extendedForm.issuedImage);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.brandBlue.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Image *',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickSuggestionImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _extendedForm.issuedImage.isEmpty ? 'Choose image' : 'Change image',
            ),
          ),
          if (imageBytes != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                Uint8List.fromList(imageBytes),
                height: 160,
                width: double.infinity,
                fit: BoxFit.contain,
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Add Initials *',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 8),
          SignaturePadField(
            initialData: _extendedForm.issuedSignature.isEmpty
                ? null
                : _extendedForm.issuedSignature,
            onSignatureChanged: (value) {
              setState(() => _extendedForm.issuedSignature = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionActions() {
    if (_suggestionStep == 1) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _submitting ? null : () => _submit(isDraft: true),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brandBlue,
                side: const BorderSide(color: AppColors.brandBlue),
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(_isEditMode ? 'Update Draft' : 'Save Draft'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _submitting ? null : _goSuggestionNext,
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
              child: const Text('Next'),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: _submitting ? null : _goSuggestionBack,
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Back'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _submitting ? null : () => _submit(isDraft: false),
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.brandBlack,
                    ),
                  )
                : Text(_isEditMode ? 'Update' : 'Submit'),
          ),
        ),
      ],
    );
  }
}
