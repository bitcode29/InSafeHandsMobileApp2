/// Shared date/time helpers for create forms.
class FormDateTime {
  FormDateTime._();

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime? combine(DateTime date, String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  static String formatTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  static bool isFuture(DateTime date, String time) {
    final combined = combine(date, time);
    return combined != null && combined.isAfter(DateTime.now());
  }

  static bool isBefore(DateTime date, String time, DateTime other) {
    final combined = combine(date, time);
    return combined != null && combined.isBefore(other);
  }

  static bool isAfter(DateTime date, String time, DateTime other) {
    final combined = combine(date, time);
    return combined != null && combined.isAfter(other);
  }
}
