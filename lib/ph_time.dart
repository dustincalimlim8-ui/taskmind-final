/// Philippine Time (UTC+8) helpers. Deadlines are stored as real instants
/// (Firestore Timestamp); these helpers only convert for entry and display.
class Ph {
  Ph._();

  static const Duration offset = Duration(hours: 8);
  static const List<String> _m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime toPh(DateTime t) => t.toUtc().add(offset);

  /// Builds the real instant for a wall-clock time typed in Philippine Time.
  static DateTime fromPh(int y, int mo, int d, int h, int mi) =>
      DateTime.utc(y, mo, d, h, mi).subtract(offset);

  static DateTime now() => toPh(DateTime.now());

  static String date(DateTime t) {
    final p = toPh(t);
    return '${_m[p.month - 1]} ${p.day}, ${p.year}';
  }

  static String time(DateTime t) {
    final p = toPh(t);
    final h12 = p.hour % 12 == 0 ? 12 : p.hour % 12;
    final mm = p.minute.toString().padLeft(2, '0');
    return '$h12:$mm ${p.hour >= 12 ? 'PM' : 'AM'}';
  }

  static String dateTime(DateTime t) => '${date(t)}, ${time(t)}';
}
