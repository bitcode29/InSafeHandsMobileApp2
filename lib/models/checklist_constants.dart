/// Static checklist options — mirrors MobileWeb [WrokPermitDocsService].
class ChecklistOption {
  const ChecklistOption({required this.label, required this.value});

  final String label;
  final String value;
}

class ChecklistConstants {
  ChecklistConstants._();

  static const toolboxTalkChecklists = [
    ChecklistOption(label: 'Electrical work safety', value: '1'),
    ChecklistOption(label: 'Gas cutting safety', value: '2'),
    ChecklistOption(label: 'Grinding work safety', value: '3'),
    ChecklistOption(label: 'Height work safety', value: '4'),
    ChecklistOption(label: 'Hot work safety', value: '5'),
  ];

  static const walkAndTalkChecklists = [
    ChecklistOption(label: 'Walk & talk', value: '1'),
    ChecklistOption(label: 'Areas', value: '0'),
  ];

  static String labelForValue(List<ChecklistOption> options, dynamic value) {
    final key = value?.toString() ?? '';
    return options
        .where((o) => o.value == key)
        .map((o) => o.label)
        .firstOrNull ?? key;
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) return iterator.current;
    return null;
  }
}
