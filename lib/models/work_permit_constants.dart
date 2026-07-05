/// Work permit type options — mirrors MobileWeb ObservationData.
class WorkPermitConstants {
  WorkPermitConstants._();

  static const permitTypes = [
    (id: 1, name: 'General work permit'),
    (id: 2, name: 'Electrical work permit'),
    (id: 3, name: 'Height work permit'),
    (id: 4, name: 'Hot work permit'),
  ];

  static String nameForId(dynamic id) {
    final key = int.tryParse(id?.toString() ?? '') ?? 0;
    return permitTypes
        .where((p) => p.id == key)
        .map((p) => p.name)
        .firstOrNull ?? id?.toString() ?? '-';
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) return iterator.current;
    return null;
  }
}
