import 'package:insafehands/models/work_permit_constants.dart';
import 'package:insafehands/utils/project_users.dart';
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
    final status = ProjectUsers.asInt(item['status']);
    if (status == 1) return 1;
    if (status == 3) return 2;
    if (status == 5) return 3;
    if (status == 6 || status == 7) return 4;
    if (status == 8) return 3;
    return 0;
  }

  /// Mirrors MobileWeb `getCircleSegments` — each segment is 0 or 90 degrees.
  static List<double> circleSegmentDegrees(Map<String, dynamic> item) {
    final status = ProjectUsers.asInt(item['status']);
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

  /// Footer button label — mirrors MobileWeb work-permit.component.html ~99–118.
  static String actionLabel(Map<String, dynamic> item, int userId) {
    final status = ProjectUsers.asInt(item['status']);
    final seId = ProjectUsers.asInt(item['seId']);
    final siId = ProjectUsers.asInt(item['siId']);
    final ehsId = ProjectUsers.asInt(item['ehsInchargeId']);
    final siStatus = ProjectUsers.asInt(item['siStatus']);
    final ehsStatus = ProjectUsers.asInt(item['ehsInchargeStatus']);
    final closerSeStatus = ProjectUsers.asInt(item['closerSEStatus']);
    final closerEhsStatus = ProjectUsers.asInt(item['closerEHSInchargeStatus']);

    if (status <= 1 && seId == userId) return 'Modify';
    if (status == 5) return 'Pending For Closure';
    if (status == 2 || status == 4 || status == 8) return 'Rejected';
    if (status <= 1 && siStatus != 2 && siId == userId) {
      return 'Pending For Approval';
    }
    if ((status == 3 || status == 1) &&
        siStatus == 2 &&
        (ehsStatus == 0 || ehsStatus == 3) &&
        ehsId == userId) {
      return 'Pending For Approval';
    }
    if (status == 6 &&
        closerEhsStatus != 2 &&
        closerSeStatus == 1 &&
        ehsId == userId) {
      return 'Closure Submitted for Approval';
    }
    if (status == 7) return 'Closure is approved';
    return 'View';
  }

  /// SE can open the edit wizard — MobileWeb `onEdit` navigation rule.
  static bool opensEdit(Map<String, dynamic> item, int userId) {
    final seId = ProjectUsers.asInt(item['seId']);
    final status = ProjectUsers.asInt(item['status']);
    return seId == userId && (status <= 2 || status == 4);
  }

  /// Area In-charge (SI) pending approval — MobileWeb phase 1.
  static bool isSiApprovalPending(Map<String, dynamic> item, int userId) {
    final status = ProjectUsers.asInt(item['status']);
    final siStatus = ProjectUsers.asInt(item['siStatus']);
    final siId = ProjectUsers.asInt(item['siId']);
    return status <= 1 && siStatus != 2 && siId == userId;
  }

  /// EHS Incharge pending approval — MobileWeb phase 2.
  static bool isEhsApprovalPending(Map<String, dynamic> item, int userId) {
    final status = ProjectUsers.asInt(item['status']);
    final siStatus = ProjectUsers.asInt(item['siStatus']);
    final ehsStatus = ProjectUsers.asInt(item['ehsInchargeStatus']);
    final ehsId = ProjectUsers.asInt(item['ehsInchargeId']);
    return (status == 3 || status == 1) &&
        siStatus == 2 &&
        (ehsStatus == 0 || ehsStatus == 3) &&
        ehsId == userId;
  }

  /// Closer SE submit — MobileWeb phase 3 (`Cancel` / `Submit`).
  static bool isCloserSePending(Map<String, dynamic> item, int userId) {
    final status = ProjectUsers.asInt(item['status']);
    final closerSeStatus = ProjectUsers.asInt(item['closerSEStatus']);
    final ehsStatus = ProjectUsers.asInt(item['ehsInchargeStatus']);
    final seId = ProjectUsers.asInt(item['seId']);
    return ((status > 4 && status <= 6) || status == 8) &&
        closerSeStatus != 2 &&
        ehsStatus == 2 &&
        seId == userId;
  }

  /// Closer EHS approval — MobileWeb phase 4.
  static bool isCloserEhsPending(Map<String, dynamic> item, int userId) {
    final status = ProjectUsers.asInt(item['status']);
    final closerEhsStatus = ProjectUsers.asInt(item['closerEHSInchargeStatus']);
    final closerSeStatus = ProjectUsers.asInt(item['closerSEStatus']);
    final ehsId = ProjectUsers.asInt(item['ehsInchargeId']);
    return status == 6 &&
        closerEhsStatus != 2 &&
        closerSeStatus == 1 &&
        ehsId == userId;
  }

  /// Any role that should open the approve/action screen (MobileWeb `isEditApproval`).
  static bool opensApproval(Map<String, dynamic> item, int userId) {
    return isSiApprovalPending(item, userId) ||
        isEhsApprovalPending(item, userId) ||
        isCloserSePending(item, userId) ||
        isCloserEhsPending(item, userId);
  }

  /// Approval phase for ChangeStatus (1=SI, 2=EHS, 3=Closer SE, 4=Closer EHS).
  static int approvalPhase(Map<String, dynamic> item, int userId) {
    if (isSiApprovalPending(item, userId)) return 1;
    if (isEhsApprovalPending(item, userId)) return 2;
    if (isCloserSePending(item, userId)) return 3;
    if (isCloserEhsPending(item, userId)) return 4;
    return 0;
  }
}
