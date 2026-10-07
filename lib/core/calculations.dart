DateTime calendarDate(DateTime d) => DateTime(d.year, d.month, d.day);
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime nextDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);
int? parseRate(String value) {
  final normalized = value.trim();
  if (!RegExp(r'^[0-9]{1,6}([.][0-9]{1,2})?$').hasMatch(normalized)) {
    return null;
  }
  final parts = normalized.split('.');
  final rate =
      int.parse(parts[0]) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
  return rate > 0 ? rate : null;
}

// Round once to the nearest paisa using only integer arithmetic.
int payable(int ml, int ratePaisa) => (ml * ratePaisa + 500) ~/ 1000;
