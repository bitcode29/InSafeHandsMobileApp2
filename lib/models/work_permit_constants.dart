import 'package:insafehands/utils/project_users.dart';

/// Work permit type options and PPE list — mirrors MobileWeb wrok-permit-docs.service.
class WorkPermitConstants {
  WorkPermitConstants._();

  /// Stored [permitId] values — matches MobileWeb ObservationData / API permit types.
  static const permitTypes = [
    (id: 1, name: 'General work permit'),
    (id: 2, name: 'Electrical work permit'),
    (id: 3, name: 'Height work permit'),
    (id: 4, name: 'Hot work permit'),
    (id: 5, name: 'Customers work permit'),
    (id: 6, name: 'Isolation work permit'),
  ];

  /// Display order in pickers — matches MobileWeb create-popup checklist, plus API types.
  static const permitTypeDisplayOrder = [2, 1, 3, 4, 5, 6];

  static List<({int id, String name})> get orderedPermitTypes => [
        for (final id in permitTypeDisplayOrder)
          permitTypes.firstWhere((p) => p.id == id),
      ];

  static const ppeItems = [
    (id: 1, name: 'Electrical insultation gloves'),
    (id: 2, name: 'Safety googles'),
    (id: 3, name: 'Safety shoes'),
    (id: 4, name: 'Full body harness'),
    (id: 5, name: 'Face shield'),
    (id: 6, name: 'Helmet'),
    (id: 7, name: 'Chemical gloves'),
    (id: 8, name: 'PVC Apron'),
    (id: 9, name: 'Hand gloves'),
    (id: 10, name: 'Cut resistant gloves'),
  ];

  static const _roman = [
    'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X',
    'XI', 'XII', 'XIII', 'XIV', 'XV',
  ];

  static String romanNumeral(int index) {
    if (index >= 0 && index < _roman.length) return _roman[index];
    return '${index + 1}';
  }

  static String nameForId(dynamic id) {
    final key = ProjectUsers.asInt(id);
    return permitTypes
        .where((p) => p.id == key)
        .map((p) => p.name)
        .firstOrNull ?? id?.toString() ?? '-';
  }

  static String titleForId(int id) => nameForId(id);
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) return iterator.current;
    return null;
  }
}
