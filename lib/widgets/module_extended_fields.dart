import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/module_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/work_permit_constants.dart';
import 'package:insafehands/utils/form_date_time.dart';
import 'package:insafehands/utils/project_users.dart';

/// Extra MobileWeb-aligned fields for Suggestion, TBT, and Walk & Talk.
class ModuleExtendedFields extends StatelessWidget {
  const ModuleExtendedFields({
    super.key,
    required this.kind,
    required this.formState,
    required this.projects,
    required this.projectId,
    required this.activityGroups,
    required this.contractors,
    required this.supervisors,
    required this.existingItem,
    required this.onChanged,
  });

  final ModuleKind kind;
  final ModuleFormState formState;
  final List<Map<String, dynamic>> projects;
  final int? projectId;
  final List<Map<String, dynamic>> activityGroups;
  final List<Map<String, dynamic>> contractors;
  final List<Map<String, dynamic>> supervisors;
  final Map<String, dynamic>? existingItem;
  final VoidCallback onChanged;

  List<Map<String, dynamic>> get _projectUsers =>
      ProjectUsers.usersOf(projects, projectId ?? 0);

  List<Map<String, dynamic>> _activitiesForGroup(int groupId) {
    for (final group in activityGroups) {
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

  List<ChecklistOption> get _checklistOptions => switch (kind) {
        ModuleKind.toolboxTalk => ChecklistConstants.toolboxTalkChecklists,
        ModuleKind.walkAndTalk => ChecklistConstants.walkAndTalkChecklists,
        _ => const [],
      };

  @override
  Widget build(BuildContext context) {
    if (!kind.usesExtendedCreateForm) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (kind == ModuleKind.workPermit) ...[
          const SizedBox(height: 16),
          _sectionTitle('Permit Details'),
          const SizedBox(height: 8),
          _buildActivityFields(context),
          const SizedBox(height: 12),
          _dropdown<int>(
            label: 'Permit Type *',
            value: formState.permitId == 0 ? null : formState.permitId,
            items: WorkPermitConstants.orderedPermitTypes
                .map(
                  (p) => DropdownMenuItem<int>(
                    value: p.id,
                    child: Text(p.name),
                  ),
                )
                .toList(),
            onChanged: (value) {
              formState.permitId = value ?? 0;
              onChanged();
            },
          ),
          const SizedBox(height: 12),
          _sectionTitle('Start'),
          const SizedBox(height: 8),
          _buildDateTimeRow(context, isEnd: false),
          const SizedBox(height: 12),
          _sectionTitle('End'),
          const SizedBox(height: 8),
          _buildDateTimeRow(context, isEnd: true),
        ] else ...[
          const SizedBox(height: 16),
          _sectionTitle('Date & Time'),
          const SizedBox(height: 8),
          _buildDateTimeRow(context, isEnd: false),
        ],
        if (kind == ModuleKind.toolboxTalk || kind == ModuleKind.walkAndTalk) ...[
          const SizedBox(height: 20),
          _sectionTitle('Activity'),
          const SizedBox(height: 8),
          _buildActivityFields(context),
          const SizedBox(height: 12),
          _dropdown<String>(
            label: 'Checklist *',
            value: formState.checklistValue.isEmpty ? null : formState.checklistValue,
            items: _checklistOptions
                .map(
                  (c) => DropdownMenuItem<String>(
                    value: c.value,
                    child: Text(c.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              formState.checklistValue = value ?? '';
              onChanged();
            },
          ),
        ],
        if (kind != ModuleKind.workPermit) ...[
          const SizedBox(height: 20),
          _sectionTitle('Assignment'),
          const SizedBox(height: 8),
          _buildAssignmentFields(),
        ],
        if (kind == ModuleKind.toolboxTalk) ...[
          const SizedBox(height: 20),
          _sectionTitle('Work Details'),
          const SizedBox(height: 8),
          _textField(
            label: 'Work Permit Number *',
            initialValue: formState.workPermitNo,
            onChanged: (v) => formState.workPermitNo = v,
          ),
          const SizedBox(height: 12),
          _textField(
            label: 'Name of Company *',
            initialValue: formState.company,
            onChanged: (v) => formState.company = v,
          ),
          const SizedBox(height: 12),
          _dropdown<int>(
            label: 'Contractor *',
            value: formState.contractorId == 0 ? null : formState.contractorId,
            items: contractors
                .map(
                  (u) => DropdownMenuItem<int>(
                    value: ProjectUsers.asInt(u['id']),
                    child: Text(ProjectUsers.userLabel(u)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              formState.contractorId = value ?? 0;
              onChanged();
            },
          ),
          const SizedBox(height: 12),
          _dropdown<int>(
            label: 'Supervisor *',
            value: formState.supervisorId == 0 ? null : formState.supervisorId,
            items: supervisors
                .map(
                  (u) => DropdownMenuItem<int>(
                    value: ProjectUsers.asInt(u['id']),
                    child: Text(ProjectUsers.userLabel(u)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              formState.supervisorId = value ?? 0;
              onChanged();
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: formState.workDate,
                      firstDate: DateTime.now().subtract(const Duration(days: 3)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      formState.workDate = picked;
                      onChanged();
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text('Work date'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final parts = formState.workTime.split(':');
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: int.tryParse(parts.first) ?? 0,
                        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                      ),
                    );
                    if (picked != null) {
                      formState.workTime =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                      onChanged();
                    }
                  },
                  icon: const Icon(Icons.access_time, size: 18),
                  label: Text(formState.workTime),
                ),
              ),
            ],
          ),
        ],
        if (kind == ModuleKind.walkAndTalk) ...[
          const SizedBox(height: 12),
          _textField(
            label: 'Summary',
            initialValue: formState.summary,
            maxLines: 3,
            onChanged: (v) => formState.summary = v,
          ),
        ],
        if (existingItem != null &&
            kind != ModuleKind.suggestion &&
            (kind == ModuleKind.toolboxTalk ||
                kind == ModuleKind.walkAndTalk)) ...[
          const SizedBox(height: 20),
          _sectionTitle('Attachment & Initials'),
          const SizedBox(height: 8),
          _mediaPreview(
            title: 'Attachment',
            data: existingItem!['issuedImage']?.toString(),
          ),
          const SizedBox(height: 12),
          _mediaPreview(
            title: 'Initials',
            data: (existingItem!['issuedSignature'] ?? existingItem!['signature'])
                ?.toString(),
          ),
        ],
      ],
    );
  }

  Widget _buildActivityFields(BuildContext context) {
    return Column(
      children: [
        _dropdown<int>(
          label: 'Activity Group *',
          value: formState.activityGroupId == 0 ? null : formState.activityGroupId,
          items: activityGroups
              .map(
                (g) => DropdownMenuItem<int>(
                  value: ProjectUsers.asInt(g['id']),
                  child: Text(g['name']?.toString() ?? 'Group'),
                ),
              )
              .toList(),
          onChanged: (value) {
            formState.activityGroupId = value ?? 0;
            formState.activityId = 0;
            onChanged();
          },
        ),
        const SizedBox(height: 12),
        _dropdown<int>(
          label: 'Activity *',
          value: formState.activityId == 0 ? null : formState.activityId,
          items: _activitiesForGroup(formState.activityGroupId)
              .map(
                (a) => DropdownMenuItem<int>(
                  value: ProjectUsers.asInt(a['id']),
                  child: Text(a['name']?.toString() ?? 'Activity'),
                ),
              )
              .toList(),
          onChanged: (value) {
            formState.activityId = value ?? 0;
            onChanged();
          },
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _rolesForAssignment() {
    final roles = ProjectUsers.rolesFromUsers(_projectUsers);
    final savedRole = _roleValue();
    if (savedRole > 0 &&
        !roles.any((r) => ProjectUsers.asInt(r['role']) == savedRole)) {
      roles.add({
        'role': savedRole,
        'designation': existingItem?['assignUserRoleName']?.toString() ??
            existingItem?['designation']?.toString() ??
            'Role $savedRole',
      });
    }
    return roles;
  }

  List<Map<String, dynamic>> _assigneesForRole() {
    final users = ProjectUsers.usersForRole(_projectUsers, _roleValue());
    final savedId = formState.assignToId;
    if (savedId > 0 &&
        !users.any((u) => ProjectUsers.asInt(u['id']) == savedId)) {
      final fullName = existingItem?['assignToName']?.toString() ??
          existingItem?['assignUserName']?.toString() ??
          '';
      final parts = fullName.trim().split(RegExp(r'\s+'));
      users.insert(0, {
        'id': savedId,
        'firstName': parts.isNotEmpty ? parts.first : 'User',
        'lastName': parts.length > 1 ? parts.sublist(1).join(' ') : '$savedId',
      });
    }
    return users;
  }

  Widget _buildAssignmentFields() {
    final roleItems = _rolesForAssignment()
        .map(
          (r) => DropdownMenuItem<int>(
            value: ProjectUsers.asInt(r['role']),
            child: Text(r['designation']?.toString() ?? 'Role'),
          ),
        )
        .toList();
    final roleValues = roleItems.map((item) => item.value).whereType<int>();
    final selectedRole = ProjectUsers.dropdownValue(
      _roleValue() == 0 ? null : _roleValue(),
      roleValues,
    );

    final assigneeItems = _assigneesForRole()
        .map(
          (u) => DropdownMenuItem<int>(
            value: ProjectUsers.asInt(u['id']),
            child: Text(ProjectUsers.userLabel(u)),
          ),
        )
        .toList();
    final assigneeValues =
        assigneeItems.map((item) => item.value).whereType<int>();
    final selectedAssignee = ProjectUsers.dropdownValue(
      formState.assignToId == 0 ? null : formState.assignToId,
      assigneeValues,
    );

    return Column(
      children: [
        _dropdown<int>(
          label: 'Assign to User Type *',
          value: selectedRole,
          items: roleItems,
          onChanged: (value) {
            if (kind == ModuleKind.toolboxTalk || kind == ModuleKind.walkAndTalk) {
              formState.assignUserRoleId = value ?? 0;
            } else {
              formState.selectedRole = value ?? 0;
            }
            formState.assignToId = 0;
            onChanged();
          },
        ),
        const SizedBox(height: 12),
        _dropdown<int>(
          label: 'Assign To *',
          value: selectedAssignee,
          items: assigneeItems,
          onChanged: (value) {
            formState.assignToId = value ?? 0;
            onChanged();
          },
        ),
      ],
    );
  }

  Widget _buildDateTimeRow(BuildContext context, {required bool isEnd}) {
    final date = isEnd ? formState.endDate : formState.date;
    final time = isEnd ? formState.endTime : formState.time;
    final now = DateTime.now();
    final today = FormDateTime.dateOnly(now);
    final minDate = today.subtract(const Duration(days: 3));

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date.isAfter(today) ? today : date,
                firstDate: kind == ModuleKind.suggestion ? minDate : minDate,
                lastDate: kind == ModuleKind.suggestion
                    ? today
                    : today.add(const Duration(days: 30)),
              );
              if (picked == null) return;
              if (isEnd) {
                formState.endDate = picked;
              } else {
                formState.date = picked;
                if (FormDateTime.isFuture(formState.date, formState.time)) {
                  formState.time = FormDateTime.formatTime(now);
                }
              }
              onChanged();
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
              if (isEnd) {
                formState.endTime = formatted;
              } else {
                formState.time = formatted;
                if (kind == ModuleKind.suggestion &&
                    FormDateTime.isFuture(formState.date, formatted)) {
                  formState.time = FormDateTime.formatTime(now);
                }
              }
              onChanged();
            },
            icon: const Icon(Icons.access_time, size: 18),
            label: Text(time),
          ),
        ),
      ],
    );
  }

  int _roleValue() {
    if (kind == ModuleKind.toolboxTalk || kind == ModuleKind.walkAndTalk) {
      return formState.assignUserRoleId;
    }
    return formState.selectedRole;
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.brandBlue,
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    final seen = <T>{};
    final uniqueItems = <DropdownMenuItem<T>>[];
    for (final item in items) {
      if (item.value == null) continue;
      if (seen.add(item.value as T)) {
        uniqueItems.add(item);
      }
    }

    final optionValues = uniqueItems.map((item) => item.value).whereType<T>();
    final safeValue = ProjectUsers.dropdownValue(value, optionValues);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          key: ValueKey('$label-$safeValue-${uniqueItems.length}'),
          initialValue: safeValue,
          isExpanded: true,
          decoration: AppFieldDecorations.dropdown(),
          hint: Text('Select ${label.replaceAll(' *', '')}'),
          items: uniqueItems,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _textField({
    required String label,
    required String initialValue,
    int maxLines = 1,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: initialValue,
          maxLines: maxLines,
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.inputFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _mediaPreview({required String title, required String? data}) {
    final bytes = Base64Image.decode(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.brandBlue,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: bytes == null
              ? Text(
                  'No $title on file',
                  style: TextStyle(color: Colors.grey.shade700),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    Uint8List.fromList(bytes),
                    height: 120,
                    fit: BoxFit.contain,
                  ),
                ),
        ),
      ],
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
