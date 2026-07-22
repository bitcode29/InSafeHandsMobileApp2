import 'package:insafehands/models/work_permit_constants.dart';
import 'package:intl/intl.dart';

/// Display helpers for work-permit submission history — mirrors MobileWeb list.
class WorkPermitHistory {
  WorkPermitHistory._();

  static final _dateFormat = DateFormat('M/d/yy');

  static String dateLabel(Map<String, dynamic> item) {
    const keys = [
      'creatdDate',
      'createdDate',
      'seDate',
      'issuedDate',
      'updatedDate',
    ];
    for (final key in keys) {
      final raw = item[key];
      if (raw == null || raw.toString().trim().isEmpty) continue;
      final parsed = DateTime.tryParse(raw.toString());
      if (parsed != null && parsed.year >= 1900) {
        return _dateFormat.format(parsed);
      }
    }
    return '-';
  }

  /// Mirrors MobileWeb `getPhaseNo`.
  static int phaseNo(Map<String, dynamic> item) {
    final status = int.tryParse(item['status']?.toString() ?? '') ?? 0;
    if (status == 1) return 1;
    if (status == 3) return 2;
    if (status == 5) return 3;
    if (status == 6 || status == 7) return 4;
    if (status == 8) return 3;
    return 0;
  }

  /// Mirrors MobileWeb `getCircleSegments` — each segment is 0 or 90 degrees.
  static List<double> circleSegmentDegrees(Map<String, dynamic> item) {
    final status = int.tryParse(item['status']?.toString() ?? '') ?? 0;
    return [
      status >= 3 ? 90.0 : 0.0, // SI
      status >= 5 ? 90.0 : 0.0, // EHS
      (status == 6 || status == 7) ? 90.0 : 0.0, // closer SE
      status == 7 ? 90.0 : 0.0, // closer EHS
    ];
  }

  static String permitTitle(Map<String, dynamic> item) {
    final permitName = item['permitName']?.toString().trim();
    if (permitName != null && permitName.isNotEmpty) {
      if (permitName.toLowerCase().contains('permit')) return permitName;
      return '$permitName work permit';
    }
    final fromId = WorkPermitConstants.nameForId(item['permitId']);
    if (fromId != '0' && fromId != '-') return fromId;
    return 'Work Permit';
  }

  static String displayName(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? '-' : text;
  }

  /// Area In-charge (SI) pending approval — MobileWeb `isEditApproval` phase 1.
  static bool isSiApprovalPending(Map<String, dynamic> item, int userId) {
    final status = int.tryParse(item['status']?.toString() ?? '') ?? 0;
    final siStatus = int.tryParse(item['siStatus']?.toString() ?? '') ?? 0;
    final siId = int.tryParse(item['siId']?.toString() ?? '') ?? 0;
    return status <= 1 && siStatus != 2 && siId == userId;
  }

  /// Approval phase number for ChangeStatus (1 = SI / Area In-charge).
  static int approvalPhase(Map<String, dynamic> item, int userId) {
    if (isSiApprovalPending(item, userId)) return 1;
    return 0;
  }
}
