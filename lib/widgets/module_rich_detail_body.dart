import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/models/checklist_constants.dart';
import 'package:insafehands/models/loto_form_state.dart';
import 'package:insafehands/models/module_kind.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/attachment_preview.dart';
import 'package:insafehands/widgets/work_permit_attachment_panels.dart';
import 'package:insafehands/widgets/work_permit_basic_data_card.dart';
import 'package:intl/intl.dart';

/// Rich read-only module detail — shared by view + action screens.
class ModuleRichDetailBody extends StatelessWidget {
  const ModuleRichDetailBody({
    super.key,
    required this.kind,
    required this.item,
    this.recordId,
    this.precautionGroups = const [],
    this.toolboxTalkTypes = const [],
  });

  final ModuleKind kind;
  final Map<String, dynamic> item;
  final int? recordId;
  final List<PrecautionGroup> precautionGroups;
  final List<Map<String, dynamic>> toolboxTalkTypes;

  static final _dateFormat = DateFormat('MMM d, yyyy');

  String _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  String _dateLabel(dynamic raw) {
    if (raw == null || raw.toString().trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    return _dateFormat.format(parsed);
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('approv') || s == 'closed') {
      return const Color(0xFF2E7D32);
    }
    if (s.contains('reject')) return AppColors.danger;
    if (s.contains('pending') || s.contains('escalat')) {
      return const Color(0xFFC48400);
    }
    if (s == 'new') return AppColors.brandBlue;
    return AppColors.brandBlue;
  }

  IconData _iconForLabel(String label) {
    final key = label.toLowerCase();
    if (key.contains('location')) return Icons.location_on_outlined;
    if (key.contains('project')) return Icons.apartment_outlined;
    if (key.contains('date') || key.contains('time')) {
      return Icons.schedule_outlined;
    }
    if (key.contains('status')) return Icons.flag_outlined;
    if (key.contains('risk')) return Icons.warning_amber_rounded;
    if (key.contains('hazard')) return Icons.report_gmailerrorred_outlined;
    if (key.contains('activit')) return Icons.category_outlined;
    if (key.contains('observation') || key.contains('description')) {
      return Icons.visibility_outlined;
    }
    if (key.contains('action')) return Icons.task_alt_outlined;
    if (key.contains('initiated by')) return Icons.verified_user_outlined;
    if (key.contains('assign') ||
        key.contains('engineer') ||
        key.contains('incharge') ||
        key.contains('initiated')) {
      return Icons.person_outline;
    }
    if (key.contains('checklist') ||
        key.contains('inspection type') ||
        key == 'type') {
      return Icons.checklist_outlined;
    }
    if (key.contains('subcontractor') || key.contains('company')) {
      return Icons.business_outlined;
    }
    if (key.contains('condition') || key.contains('unsafe')) {
      return Icons.gpp_maybe_outlined;
    }
    return Icons.info_outline;
  }

  bool _isEmphasisField(String label) {
    final key = label.toLowerCase();
    return key.contains('observation') ||
        key.contains('action') ||
        key.contains('concern') ||
        key.contains('description') ||
        key.contains('improvement') ||
        key.contains('safety issue') ||
        key.contains('summary') ||
        key.contains('key points') ||
        key.contains('remarks');
  }

  bool _isRiskField(String label) => label.toLowerCase().contains('risk');

  List<Map<String, dynamic>> _toolboxTalkTypesFor(Map<String, dynamic> item) {
    final talkType = ProjectUsers.asInt(item['talkType']);
    final talkTypeRaw = item['talkType']?.toString().trim() ?? '';
    if (talkType <= 0 && talkTypeRaw.isEmpty) return const [];

    return toolboxTalkTypes.where((row) {
      final rowType = ProjectUsers.asInt(row['talkType']);
      if (talkType > 0 && rowType == talkType) return true;
      final rowRaw = row['talkType']?.toString().trim() ?? '';
      return talkTypeRaw.isNotEmpty && rowRaw == talkTypeRaw;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final status = _text(item['status']);
    final id = _text(item['id']);
    final date =
        _dateLabel(item['date'] ?? item['creatdDate'] ?? item['issuedDate']);
    final time = _text(item['time']);
    final fields = kind.viewDetailFields(item);
    final isSis = kind == ModuleKind.safetyImprovement;
    final overviewKeys = {
      'ID',
      'Location',
      'Project',
      'Type',
      'Initiated for',
      'Initiated for Area Incharge',
      'Initiated for Ehs Incharge',
      'Initiated by',
      'Initiated By',
      'Date',
      'Status',
      'Time',
    };
    // SIS Take Action mirrors MobileWeb show form — keep Details full (not hero-only).
    final overview = isSis
        ? <MapEntry<String, String>>[]
        : fields
            .where((f) => overviewKeys.contains(f.key))
            .where(
              (f) =>
                  f.key != 'ID' &&
                  f.key != 'Status' &&
                  f.key != 'Date' &&
                  f.key != 'Time' &&
                  f.key != 'Location' &&
                  f.key != 'Project' &&
                  !(kind == ModuleKind.toolboxTalk && f.key == 'Type'),
            )
            .toList();
    final details = isSis
        ? fields
            .where((f) => f.key != 'ID' && f.key != 'Status')
            .toList()
        : fields.where((f) => !overviewKeys.contains(f.key)).toList();
    final riskFields = details.where((f) => _isRiskField(f.key)).toList();
    final otherDetails =
        details.where((f) => !_isRiskField(f.key)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heroCard(
          kind: kind,
          id: id,
          status: status,
          date: date,
          time: time,
          location: _text(item['location']),
          project: _text(item['projectName']),
          toolboxType: kind == ModuleKind.toolboxTalk
              ? ChecklistConstants.labelForValue(
                  ChecklistConstants.toolboxTalkChecklists,
                  ProjectUsers.asInt(item['talkType']),
                )
              : null,
          group: kind == ModuleKind.toolboxTalk
              ? _text(item['activityGroupName'])
              : null,
        ),
        if (overview.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionCard(
            title: 'Overview',
            child: Column(
              children: [
                for (final field in overview)
                  _detailTile(
                    icon: _iconForLabel(field.key),
                    label: field.key,
                    value: field.value,
                  ),
              ],
            ),
          ),
        ],
        if (otherDetails.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionCard(
            title: 'Details',
            child: Column(
              children: [
                for (final field in otherDetails)
                  _isEmphasisField(field.key)
                      ? _narrativeBlock(
                          icon: _iconForLabel(field.key),
                          label: field.key,
                          value: field.value,
                        )
                      : _detailTile(
                          icon: _iconForLabel(field.key),
                          label: field.key,
                          value: field.value,
                        ),
              ],
            ),
          ),
        ],
        if (kind == ModuleKind.workPermit) ...[
          const SizedBox(height: 12),
          WorkPermitBasicDataCard(
            permit: item,
            precautionGroups: precautionGroups,
            title: WorkPermitHistory.permitTitle(item),
            recordId: recordId ?? ProjectUsers.asInt(item['id']),
          ),
        ],
        if (kind == ModuleKind.toolboxTalk) ...[
          const SizedBox(height: 12),
          _toolboxTalkTypeSections(context, item),
        ],
        if (riskFields.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionCard(
            title: 'Risk Assessment',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final field in riskFields)
                  _riskChip(label: field.key, value: field.value),
              ],
            ),
          ),
        ],
        if (kind == ModuleKind.fieldService) ...[
          const SizedBox(height: 12),
          if (LotoFormState.isLotoRecord(item))
            _lotoCheckPoints(item)
          else
            _fieldServiceCheckPoints(item),
        ],
        if (kind == ModuleKind.safetyImprovement) ...[
          const SizedBox(height: 12),
          _sisHazardConditions(item),
        ],
        const SizedBox(height: 12),
        if (kind == ModuleKind.workPermit)
          WorkPermitAttachmentPanels(permit: item)
        else if (kind == ModuleKind.toolboxTalk)
          _sectionCard(
            title: 'Attachments',
            child: _mediaBlock(
              'Initials',
              _firstMedia(
                item,
                const [
                  'issuedSignature',
                  'seSignature',
                  'signature',
                ],
              ),
              emptyText: 'No initials',
            ),
          )
        else if (kind == ModuleKind.safetyImprovement)
          _sectionCard(
            title: 'Attachments',
            child: Column(
              children: [
                _mediaBlock(
                  'Attachment',
                  _firstMedia(
                    item,
                    const [
                      'assuedImages',
                      'issuedImage',
                      'issuedImages',
                      'attach',
                      'images',
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _mediaBlock(
                  'Initial Of',
                  _firstMedia(
                    item,
                    const [
                      'assuedSignature',
                      'issuedSignature',
                      'signature',
                    ],
                  ),
                  emptyText: 'No initials',
                ),
                if (_hasMedia(item['assignImages'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Action attachment',
                    AttachmentMedia.resolveValue(item['assignImages']),
                  ),
                ],
                if (_hasMedia(item['assignSignature'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Action initials',
                    AttachmentMedia.resolveValue(item['assignSignature']),
                    emptyText: 'No initials',
                  ),
                ],
              ],
            ),
          )
        else if (kind == ModuleKind.fieldService &&
            LotoFormState.isLotoRecord(item))
          _sectionCard(
            title: 'Attachments',
            child: Column(
              children: [
                _mediaBlock(
                  'Attachment',
                  _firstMedia(
                    item,
                    const ['attachment', 'issuedImage', 'attach', 'images'],
                  ),
                ),
                const SizedBox(height: 12),
                _mediaBlock(
                  'Permit Acceptor signature',
                  _firstMedia(
                    item,
                    const ['section2AcceptorSignature'],
                  ),
                  emptyText: 'No signature',
                ),
                if (_hasMedia(item['issuerSignature'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Permit Issuer signature',
                    AttachmentMedia.resolveValue(item['issuerSignature']),
                  ),
                ],
              ],
            ),
          )
        else if (kind == ModuleKind.fieldService)
          _sectionCard(
            title: 'Attachments',
            child: Column(
              children: [
                _mediaBlock(
                  'Attachment',
                  _firstMedia(
                    item,
                    const [
                      'issuedImage',
                      'issuedImages',
                      'attach',
                      'images',
                      'seImage',
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _mediaBlock(
                  'Initial',
                  _firstMedia(
                    item,
                    const [
                      'issuedSignature',
                      'seSignature',
                      'signature',
                    ],
                  ),
                  emptyText: 'No initials',
                ),
              ],
            ),
          )
        else
          _sectionCard(
            title: 'Attachments',
            child: Column(
              children: [
                _mediaBlock(
                  'Photo / Attachment',
                  _firstMedia(item, AttachmentMedia.commonKeys),
                ),
                const SizedBox(height: 12),
                _mediaBlock(
                  'Initials',
                  _firstMedia(
                    item,
                    const [
                      'seSignature',
                      'issuedSignature',
                      'signature',
                    ],
                  ),
                  emptyText: 'No initials',
                ),
                if (_hasMedia(item['subContractorAttach'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Subcontractor attachment',
                    AttachmentMedia.resolveValue(item['subContractorAttach']),
                  ),
                ],
                if (_hasMedia(item['siImage'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Area Incharge attachment',
                    AttachmentMedia.resolveValue(item['siImage']),
                  ),
                ],
                if (_hasMedia(item['actionAttach'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Action attachment',
                    AttachmentMedia.resolveValue(item['actionAttach']),
                  ),
                ],
                if (_hasMedia(item['siSignature']) ||
                    _hasMedia(item['approvedSignature'])) ...[
                  const SizedBox(height: 12),
                  _mediaBlock(
                    'Approval initials',
                    _firstMedia(
                      item,
                      const ['siSignature', 'approvedSignature'],
                    ),
                    emptyText: 'No initials',
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _toolboxTalkTypeSections(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final sections = _toolboxTalkTypesFor(item);
    if (sections.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var s = 0; s < sections.length; s++) ...[
          if (s > 0) const SizedBox(height: 12),
          _toolboxTalkCollapsibleSection(
            context,
            sections[s],
            initiallyExpanded: true,
          ),
        ],
      ],
    );
  }

  Widget _toolboxTalkCollapsibleSection(
    BuildContext context,
    Map<String, dynamic> content, {
    required bool initiallyExpanded,
  }) {
    final talks = content['talks'];
    final items =
        talks is List ? talks.whereType<Map>().toList() : const <Map>[];
    if (items.isEmpty) return const SizedBox.shrink();

    final title = content['typeName']?.toString().trim();
    final heading = (title == null || title.isEmpty)
        ? 'Following precautions need to be taken'
        : (title.endsWith(':') ? title.substring(0, title.length - 1) : title);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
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
                  padding:
                      EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 8),
                  child: Text(
                    '${i + 1}. ${items[i]['name']?.toString() ?? ''}',
                    style: TextStyle(
                      color: Colors.grey.shade800,
                      height: 1.4,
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

  Widget _heroCard({
    required ModuleKind kind,
    required String id,
    required String status,
    required String date,
    required String time,
    required String location,
    required String project,
    String? toolboxType,
    String? group,
  }) {
    final statusColor = _statusColor(status);
    final typeLabel = toolboxType?.trim() ?? '';
    final groupLabel = group?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            AppColors.brandBlue.withValues(alpha: 0.05),
            AppColors.softYellow.withValues(alpha: 0.55),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.brandYellow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(kind.icon, color: AppColors.brandBlue, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.title,
                      style: AppTypography.cardTitleStyle(
                        color: AppColors.brandBlue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#$id',
                      style: AppTypography.labelStyle(
                        color: Colors.grey.shade700,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (status != '-')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    status,
                    style: AppTypography.captionStyle(color: statusColor)
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _metaPill(Icons.calendar_today_outlined, date),
              if (time != '-') _metaPill(Icons.access_time, time),
              if (location != '-')
                _metaPill(Icons.location_on_outlined, location),
              if (project != '-')
                _metaPill(Icons.apartment_outlined, project),
              if (typeLabel.isNotEmpty && typeLabel != '-')
                _metaPill(Icons.checklist_outlined, typeLabel),
              if (groupLabel.isNotEmpty && groupLabel != '-')
                _metaPill(Icons.category_outlined, groupLabel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.brandBlue),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTypography.captionStyle(color: AppColors.brandBlack)
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.brandBlue.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.sectionTitleStyle(color: AppColors.brandBlue)
                .copyWith(fontSize: 16),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.softYellow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.brandBlue),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.captionStyle(color: Colors.grey.shade600)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? '-' : value,
                  style: AppTypography.labelStyle(
                    color: AppColors.brandBlack,
                    weight: FontWeight.w600,
                  ).copyWith(fontSize: 14, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _narrativeBlock({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.brandBlue.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AppColors.brandBlue),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.captionStyle(color: Colors.grey.shade700)
                      .copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value.isEmpty ? '-' : value,
              style: AppTypography.labelStyle(
                color: AppColors.brandBlack,
                weight: FontWeight.w500,
              ).copyWith(fontSize: 14, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _riskChip({required String label, required String value}) {
    final tone = value.toLowerCase().contains('unaccept') ||
            value.toLowerCase().contains('fatal') ||
            value.toLowerCase().contains('high')
        ? AppColors.danger
        : const Color(0xFFC48400);
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.captionStyle(color: Colors.grey.shade700)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.labelStyle(
              color: tone,
              weight: FontWeight.w800,
            ).copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _sisHazardConditions(Map<String, dynamic> item) {
    final rows = _sisHazardRows(item);
    if (rows.isEmpty) return const SizedBox.shrink();

    return _sectionCard(
      title: 'Hazard (Unsafe Act/Unsafe Condition)',
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _sisHazardRow(row: rows[i]),
          ],
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _sisHazardRows(Map<String, dynamic> item) {
    dynamic maps = item['safetyImprovmentMaps'] ??
        item['safetyImprovementMaps'] ??
        item['SafetyImprovmentMaps'];

    if (maps is String && maps.trim().isNotEmpty) {
      try {
        maps = jsonDecode(maps);
      } catch (_) {}
    }
    if (maps is! List) return const [];

    return maps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) {
          final name = (e['conditionName'] ??
                  e['condition'] ??
                  e['name'] ??
                  '')
              .toString()
              .trim();
          if (name.isEmpty) return false;
          // MobileWeb show only lists issuer-selected hazards (isCheck).
          return _asBool(e['isCheck']) || _asBool(e['IsCheck']);
        })
        .toList();
  }

  bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text == 'true' || text == '1' || text == 'yes';
  }

  Widget _sisHazardRow({required Map<String, dynamic> row}) {
    final name = (row['conditionName'] ??
            row['condition'] ??
            row['name'] ??
            '')
        .toString();
    final userChecked =
        _asBool(row['userIsCheck']) || _asBool(row['UserIsCheck']);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            name,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: userChecked
                  ? const Color(0xFF1B7A3D)
                  : const Color(0xFFB42318),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          userChecked
              ? Icons.check_box
              : Icons.check_box_outline_blank,
          size: 22,
          color: userChecked
              ? const Color(0xFF1B7A3D)
              : AppColors.brandBlue.withValues(alpha: 0.45),
        ),
      ],
    );
  }

  Widget _fieldServiceCheckPoints(Map<String, dynamic> item) {
    final rows = _fieldServiceCheckRows(item);
    if (rows.isEmpty) return const SizedBox.shrink();

    return _sectionCard(
      title: 'Check Points',
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _fieldServiceCheckRow(index: i, row: rows[i]),
          ],
        ],
      ),
    );
  }

  Widget _lotoCheckPoints(Map<String, dynamic> item) {
    final rows = _fieldServiceCheckRows(item);
    if (rows.isEmpty) return const SizedBox.shrink();

    return _sectionCard(
      title: 'Isolations Checklist',
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _fieldServiceCheckRow(index: i, row: rows[i]),
          ],
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _fieldServiceCheckRows(Map<String, dynamic> item) {
    dynamic maps = item['checkListMaps'] ??
        item['CheckListMaps'] ??
        item['checklistMaps'] ??
        item['checkLists'];

    if (maps is String && maps.trim().isNotEmpty) {
      try {
        maps = jsonDecode(maps);
      } catch (_) {}
    }
    if (maps is! List) return const [];

    return maps
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) {
          final point = (e['checkPoint'] ?? e['CheckPoint'] ?? e['name'])
              ?.toString()
              .trim();
          return point != null && point.isNotEmpty;
        })
        .toList();
  }

  Widget _fieldServiceCheckRow({
    required int index,
    required Map<String, dynamic> row,
  }) {
    final status = ProjectUsers.asInt(row['status'] ?? row['Status']);
    final remark =
        (row['remark'] ?? row['Remark'] ?? row['remarks'])?.toString().trim() ??
            '';
    final point =
        (row['checkPoint'] ?? row['CheckPoint'] ?? row['name'])?.toString() ??
            '';

    Widget choice(String label, Color color, bool selected) {
      return Row(
        mainAxisSize: MainAxisSize.min,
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
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.brandBlue.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${index + 1}. $point',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              choice('Yes', const Color(0xFF2E7D32), status == 1),
              choice('No', AppColors.danger, status == 2),
              choice('N/A', AppColors.brandBlack, status != 1 && status != 2),
            ],
          ),
          if (remark.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Remark',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.cream.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.brandBlue.withValues(alpha: 0.06),
                ),
              ),
              child: Text(
                remark,
                style: TextStyle(
                  color: Colors.grey.shade900,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _hasMedia(dynamic value) =>
      AttachmentMedia.hasData(AttachmentMedia.resolveValue(value));

  String? _firstMedia(Map<String, dynamic> item, List<String> keys) =>
      AttachmentMedia.firstFrom(item, keys);

  Widget _mediaBlock(
    String title,
    String? data, {
    String emptyText = 'No attachment',
  }) {
    return AttachmentPreview(
      label: title,
      data: data,
      emptyText: emptyText,
    );
  }
}
