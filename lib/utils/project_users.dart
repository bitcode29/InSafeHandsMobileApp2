import 'dart:convert';

/// Helpers for roles/users embedded on project mapping records.
class ProjectUsers {
  static int asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return 0;
    return int.tryParse(text) ?? double.tryParse(text)?.round() ?? 0;
  }

  /// True for bool true, 1, "1", "true", "yes", "y".
  static bool asBool(dynamic value) {
    if (value == true) return true;
    if (value == false || value == null) return false;
    if (value is num) return value != 0;
    final text = value.toString().trim().toLowerCase();
    return text == 'true' || text == '1' || text == 'yes' || text == 'y';
  }

  static List<Map<String, dynamic>> usersOf(
    List<Map<String, dynamic>> projects,
    int projectId,
  ) {
    for (final project in projects) {
      if (asInt(project['id']) != projectId) continue;
      final users = project['usersLst'];
      if (users is List) {
        return users
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  /// Unique role rows for dropdown (role + designation).
  static List<Map<String, dynamic>> rolesFromUsers(
    List<Map<String, dynamic>> users,
  ) {
    final seen = <int>{};
    final roles = <Map<String, dynamic>>[];
    for (final user in users) {
      final role = asInt(user['role']);
      if (role <= 0 || seen.contains(role)) continue;
      seen.add(role);
      roles.add({
        'role': role,
        'designation': user['designation']?.toString() ?? 'Role $role',
      });
    }
    return roles;
  }

  static int roleOf(Map<String, dynamic> user) {
    final role = asInt(user['role']);
    if (role > 0) return role;
    return asInt(user['roleId']);
  }

  static List<Map<String, dynamic>> usersForRole(
    List<Map<String, dynamic>> users,
    int roleId,
  ) {
    return users.where((u) => roleOf(u) == roleId).toList();
  }

  /// Area Incharge (role 6), falling back to Site Engineer (role 7) when needed.
  static List<Map<String, dynamic>> usersForAreaIncharge(
    List<Map<String, dynamic>> users,
  ) {
    final areaIncharge = usersForRole(users, 6);
    if (areaIncharge.isNotEmpty) return areaIncharge;
    return usersForRole(users, 7);
  }

  static List<Map<String, dynamic>> usersForRoles(
    List<Map<String, dynamic>> users,
    List<int> roleIds,
  ) {
    final wanted = roleIds.toSet();
    return users.where((u) => wanted.contains(roleOf(u))).toList();
  }

  static String userLabel(Map<String, dynamic> user) {
    final first = user['firstName']?.toString() ?? '';
    final last = user['lastName']?.toString() ?? '';
    final name = '$first $last'.trim();
    return name.isEmpty ? 'User ${asInt(user['id'])}' : name;
  }

  static String? nameForId(List<Map<String, dynamic>> users, int userId) {
    if (userId <= 0) return null;
    for (final user in users) {
      if (asInt(user['id']) == userId) return userLabel(user);
    }
    return null;
  }

  /// Returns [value] only when exactly one dropdown item matches it.
  static T? dropdownValue<T>(T? value, Iterable<T> options) {
    if (value == null) return null;
    final matches = options.where((option) => option == value);
    return matches.length == 1 ? value : null;
  }
}

class Base64Image {
  static bool hasData(String? value) =>
      value != null && value.trim().isNotEmpty;

  static List<int>? decode(String? value) {
    if (!hasData(value)) return null;
    try {
      var raw = value!.trim();
      if (raw.contains(',')) {
        raw = raw.split(',').last;
      }
      raw = raw.replaceAll(RegExp(r'\s+'), '');
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }
}

/// Shared attachment value helpers for create/view screens.
class AttachmentMedia {
  AttachmentMedia._();

  static bool hasData(String? value) {
    final text = value?.trim() ?? '';
    return text.isNotEmpty &&
        text != '-' &&
        text.toLowerCase() != 'abcd' &&
        text.toLowerCase() != 'null';
  }

  static bool isNetworkUrl(String? value) {
    if (!hasData(value)) return false;
    final lower = value!.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  /// Resolve first usable media string from a raw API value (string / list / map).
  static String? resolveValue(dynamic raw) {
    if (raw == null) return null;
    if (raw is String) {
      return hasData(raw) ? raw.trim() : null;
    }
    if (raw is List) {
      for (final item in raw) {
        final resolved = resolveValue(item);
        if (resolved != null) return resolved;
      }
      return null;
    }
    if (raw is Map) {
      for (final key in const [
        'url',
        'image',
        'imageUrl',
        'src',
        'data',
        'base64',
        'file',
        'path',
        'seImage',
        'issuedImage',
        'issuedImages',
        'attach',
        'images',
      ]) {
        final resolved = resolveValue(raw[key]);
        if (resolved != null) return resolved;
      }
      for (final value in raw.values) {
        final resolved = resolveValue(value);
        if (resolved != null) return resolved;
      }
    }
    final asText = raw.toString();
    return hasData(asText) ? asText.trim() : null;
  }

  static String? firstFrom(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final resolved = resolveValue(item[key]);
      if (resolved != null) return resolved;
    }
    return null;
  }

  static const commonKeys = [
    'images',
    'seImage',
    'issuedImage',
    'issuedImages',
    'attach',
    'userImage',
    'approverdImage',
    'approvedImage',
    'siImage',
    'actionAttach',
    'subContractorAttach',
    'subContractorAttachment',
    'workerAttachment',
  ];
}

