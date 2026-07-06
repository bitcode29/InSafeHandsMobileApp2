import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/module_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/services/api_service.dart';
import 'package:insafehands/widgets/module_extended_fields.dart';
import 'package:insafehands/utils/project_users.dart';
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

  Future<void> _submit({required bool isDraft}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null || _projectId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return;
    }

    if (widget.kind.usesExtendedCreateForm && !isDraft) {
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
        context.go('/home/checklist');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Unable to save. Please try again.'),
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.brandYellow,
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandBlue.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.brandBlue,
                  ),
                ),
                Expanded(
                  child: Text(
                    _isEditMode ? 'Edit ${kind.title}' : 'Create ${kind.title}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppColors.brandBlue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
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
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: AppColors.inputFill,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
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
                        const SizedBox(height: 20),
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
}
