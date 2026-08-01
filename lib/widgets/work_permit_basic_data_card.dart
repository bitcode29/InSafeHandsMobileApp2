import 'package:flutter/material.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/work_permit_constants.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/utils/project_users.dart';
import 'package:insafehands/utils/work_permit_history.dart';
import 'package:insafehands/widgets/precaution_checklist.dart';
import 'package:intl/intl.dart';

/// Read-only Work Permit details — mirrors MobileWeb `show-basic-data-work-permit`.
/// Field block (subcontractor → dates) comes before Work Precautions.
class WorkPermitBasicDataCard extends StatelessWidget {
  const WorkPermitBasicDataCard({
    super.key,
    required this.permit,
    required this.precautionGroups,
    this.title,
    this.recordId,
    this.showHeader = true,
  });

  final Map<String, dynamic> permit;
  final List<PrecautionGroup> precautionGroups;
  final String? title;
  final int? recordId;
  final bool showHeader;

  InputDecoration _fieldDecoration() => InputDecoration(
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.brandBlack,
          ),
        ),
      );

  Widget _readOnlyField(String value, {int maxLines = 1}) => TextFormField(
        initialValue: value.isEmpty ? '-' : value,
        readOnly: true,
        maxLines: maxLines,
        decoration: _fieldDecoration(),
      );

  String _formatDisplayDate(dynamic raw) {
    final text = WorkPermitHistory.displayName(raw);
    if (text == '-' || text.isEmpty) return '-';
    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      return DateFormat('dd/MM/yyyy').format(parsed);
    }
    return text;
  }

  String _formatDisplayTime(dynamic raw) {
    final text = WorkPermitHistory.displayName(raw).trim();
    if (text == '-' || text.isEmpty) return '-';
    final parts = text.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
      if (hour != null && minute != null) {
        final tod = TimeOfDay(hour: hour % 24, minute: minute % 60);
        final hour12 = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
        final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
        return '${hour12.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')} $period';
      }
    }
    return text;
  }

  Widget _dateTimeRow({
    required String title,
    required String date,
    required String time,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(title),
        Row(
          children: [
            Expanded(child: _readOnlyField(date)),
            const SizedBox(width: 10),
            Expanded(child: _readOnlyField(time)),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final applicable = permit['isApplicableContractor'] == true ||
        permit['isApplicableContractor']?.toString().toLowerCase() == 'true';
    final instruments = (permit['instruments'] is List)
        ? (permit['instruments'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final ppeChecks = WorkPermitFormState.parsePpeProvided(permit['ppeProvided']);
    final isPpe = ProjectUsers.asBool(permit['isPPEs']) ||
        ppeChecks.values.any((checked) => checked);
    final id = recordId ?? ProjectUsers.asInt(permit['id']);
    final headerTitle = title ?? WorkPermitHistory.permitTitle(permit);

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
          if (showHeader) ...[
            Text(
              headerTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.brandBlue,
                fontSize: 16,
              ),
            ),
            if (id > 0) ...[
              const SizedBox(height: 4),
              Text(
                '#$id',
                style: TextStyle(
                  color: AppColors.brandBlue.withValues(alpha: 0.7),
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
          _fieldLabel('Subcontractor Details'),
          AbsorbPointer(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Applicable')),
                ButtonSegment(value: false, label: Text('Not Applicable')),
              ],
              selected: {applicable},
              onSelectionChanged: (_) {},
            ),
          ),
          if (applicable) ...[
            const SizedBox(height: 12),
            _fieldLabel('Subcontractor'),
            _readOnlyField(
              WorkPermitHistory.displayName(permit['subContractorName']),
            ),
            const SizedBox(height: 12),
            _fieldLabel('Reason'),
            _readOnlyField(
              WorkPermitHistory.displayName(permit['subContractorReason']),
              maxLines: 2,
            ),
          ],
          const SizedBox(height: 12),
          _fieldLabel('Project Name'),
          _readOnlyField(WorkPermitHistory.displayName(permit['projectName'])),
          const SizedBox(height: 12),
          _fieldLabel('Exact Location of Worksite'),
          _readOnlyField(WorkPermitHistory.displayName(permit['location'])),
          const SizedBox(height: 12),
          _fieldLabel('Working Agency'),
          _readOnlyField(WorkPermitHistory.displayName(permit['company'])),
          const SizedBox(height: 12),
          _fieldLabel('Description Of Work'),
          _readOnlyField(
            WorkPermitHistory.displayName(permit['description']),
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          _dateTimeRow(
            title: 'Start Date & Time',
            date: _formatDisplayDate(permit['startDate']),
            time: _formatDisplayTime(permit['startTime']),
          ),
          _dateTimeRow(
            title: 'End Date & Time',
            date: _formatDisplayDate(permit['endDate']),
            time: _formatDisplayTime(permit['endTime']),
          ),
          const Text(
            'Work Precautions',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.brandBlack,
            ),
          ),
          const SizedBox(height: 8),
          PrecautionChecklist(
            groups: precautionGroups,
            readOnly: true,
            onChanged: () {},
          ),
          const SizedBox(height: 16),
          _fieldLabel('Tools/Instruments to be used'),
          if (instruments.isEmpty)
            _readOnlyField('-')
          else
            ...instruments.map((item) {
              final name =
                  WorkPermitHistory.displayName(item['instrumentName']);
              final qty = ProjectUsers.asInt(item['qty']);
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(name)),
                    Text(
                      'Qty: $qty',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 12),
          _fieldLabel('No. of Persons Working for this work'),
          _readOnlyField('${ProjectUsers.asInt(permit['noOfWorkers'])}'),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'you want to add PPEs',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              AbsorbPointer(
                child: Switch.adaptive(
                  value: isPpe,
                  activeThumbColor: AppColors.brandBlue,
                  activeTrackColor: AppColors.brandBlue.withValues(alpha: 0.45),
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
          if (isPpe) ...[
            const SizedBox(height: 8),
            _fieldLabel('Safety precautions for any other activity'),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.inputFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  for (final ppe in WorkPermitConstants.ppeItems)
                    CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      dense: true,
                      controlAffinity: ListTileControlAffinity.trailing,
                      title: Text(
                        ppe.name,
                        style: TextStyle(
                          color: (ppeChecks[ppe.id] ?? false)
                              ? const Color(0xFF2E7D32)
                              : AppColors.brandBlack,
                          fontWeight: (ppeChecks[ppe.id] ?? false)
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      value: ppeChecks[ppe.id] ?? false,
                      onChanged: null,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _fieldLabel('Other PPE'),
            _readOnlyField(
              WorkPermitHistory.displayName(permit['otherPPE']),
              maxLines: 2,
            ),
          ],
          const SizedBox(height: 12),
          _fieldLabel('Area Incharge'),
          _readOnlyField(WorkPermitHistory.displayName(permit['siName'])),
          const SizedBox(height: 12),
          _fieldLabel('EHS Incharge'),
          _readOnlyField(
            WorkPermitHistory.displayName(permit['ehsInchargeName']),
          ),
        ],
      ),
    );
  }
}
