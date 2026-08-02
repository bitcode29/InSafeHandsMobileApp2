// Loto permit helpers — mirrors MobileWeb `loto-permit.util.ts`.

const lotoEditWindow = Duration(hours: 24);

enum LotoPermitStatus {
  open(1),
  closed(2),
  expired(3);

  const LotoPermitStatus(this.code);
  final int code;

  static LotoPermitStatus fromCode(int? status) {
    return switch (status) {
      2 => LotoPermitStatus.closed,
      3 => LotoPermitStatus.expired,
      _ => LotoPermitStatus.open,
    };
  }
}

DateTime? parseLotoDate(dynamic value) {
  if (value == null || value == '') return null;
  if (value is DateTime) {
    if (value.year < 2000) return null;
    return value;
  }
  var raw = value.toString().trim();
  if (raw.isEmpty) return null;

  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
    final d = DateTime.tryParse('${raw}T00:00:00');
    if (d == null || d.year < 2000) return null;
    return d;
  }

  if (RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}').hasMatch(raw)) {
    raw = raw.replaceFirst(' ', 'T');
  }

  final hasZone =
      RegExp(r'[zZ]$').hasMatch(raw) || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
  if (RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}').hasMatch(raw) && !hasZone) {
    raw = '${raw.replaceFirst(RegExp(r'\.\d+$'), '')}Z';
  }

  final d = DateTime.tryParse(raw);
  if (d == null || d.year < 2000) return null;
  return d.toLocal();
}

DateTime? lotoWindowStart(dynamic creatdDate, [dynamic updatedDate]) {
  return parseLotoDate(creatdDate) ?? parseLotoDate(updatedDate);
}

bool isLotoInitialEditAllowed(dynamic creatdDate, [dynamic updatedDate]) {
  final anchor = lotoWindowStart(creatdDate, updatedDate);
  if (anchor == null) return true;
  return DateTime.now().difference(anchor) <= lotoEditWindow;
}

LotoPermitStatus resolveLotoPermitStatus(
  dynamic creatdDate, {
  int? status,
  dynamic updatedDate,
}) {
  final normalized = LotoPermitStatus.fromCode(status);
  if (normalized == LotoPermitStatus.closed) return LotoPermitStatus.closed;
  final anchor = lotoWindowStart(creatdDate, updatedDate);
  if (anchor == null) {
    return normalized == LotoPermitStatus.expired
        ? LotoPermitStatus.expired
        : LotoPermitStatus.open;
  }
  if (DateTime.now().difference(anchor) <= lotoEditWindow) {
    return LotoPermitStatus.open;
  }
  return LotoPermitStatus.expired;
}

bool isLotoLifecycleUpdateAllowed({
  required dynamic creatdDate,
  int? status,
  int? createdUserId,
  int? currentUserId,
  dynamic updatedDate,
}) {
  final normalized = LotoPermitStatus.fromCode(status);
  if (normalized == LotoPermitStatus.closed) return false;
  if (createdUserId != null &&
      currentUserId != null &&
      createdUserId > 0 &&
      createdUserId != currentUserId) {
    return false;
  }
  return !isLotoInitialEditAllowed(creatdDate, updatedDate) &&
      normalized != LotoPermitStatus.closed;
}

String lotoStatusLabel(
  dynamic creatdDate, {
  int? status,
  dynamic updatedDate,
}) {
  return switch (resolveLotoPermitStatus(
    creatdDate,
    status: status,
    updatedDate: updatedDate,
  )) {
    LotoPermitStatus.closed => 'Closed',
    LotoPermitStatus.expired => 'Expired',
    LotoPermitStatus.open => 'Open',
  };
}

/// Whether the current user can open LOTO in editable lifecycle mode.
bool canEditLotoPermit({
  required Map<String, dynamic> item,
  required int currentUserId,
}) {
  final status = int.tryParse(item['status']?.toString() ?? '') ?? 1;
  if (status == LotoPermitStatus.closed.code) return false;
  final creator = int.tryParse(
        (item['createdUserId'] ?? item['createdBy'] ?? item['issuedBy'])
            ?.toString() ??
            '',
      ) ??
      0;
  if (creator > 0 && creator != currentUserId) return false;

  final creatd = item['creatdDate'];
  final updated = item['updatedDate'];
  final closed = status == LotoPermitStatus.closed.code;
  final canInitial = isLotoInitialEditAllowed(creatd, updated) && !closed;
  final canLifecycle = isLotoLifecycleUpdateAllowed(
    creatdDate: creatd,
    status: status,
    createdUserId: creator,
    currentUserId: currentUserId,
    updatedDate: updated,
  );
  return canInitial || canLifecycle;
}
