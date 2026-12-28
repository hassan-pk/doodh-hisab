import 'dart:convert';
import '../core/values.dart';

/// The whole diary as plain rows, checked before anything is replaced.
class Backup {
  const Backup({
    required this.milk,
    required this.settlements,
    required this.settings,
  });
  final List<Map<String, Object?>> milk, settlements;
  final Map<String, String> settings;

  static const _app = 'doodh_hisab';
  static const version = 1;

  /// Settings worth carrying to another phone.
  static const keptSettings = {'rate', 'walkthrough_completed'};

  String encode() => jsonEncode({
    'app': _app,
    'version': version,
    'milk': milk,
    'settlements': settlements,
    'settings': settings,
  });

  /// Throws [FormatException] unless [text] is a complete, consistent diary.
  factory Backup.decode(String text) {
    final root = _map(jsonDecode(text));
    if (root['app'] != _app || root['version'] != version) {
      throw const FormatException('Not a Doodh Hisab backup');
    }
    final dates = <String>{};
    final milk = [
      for (final item in _list(root['milk']))
        () {
          final row = _map(item);
          final date = _date(row['date']);
          final ml = _int(row['ml']);
          if (!dates.add(date) || ml < 0 || ml > 100000 || ml % 250 != 0) {
            throw const FormatException('Bad milk entry');
          }
          return <String, Object?>{
            'date': date,
            'ml': ml,
            'created': _time(row['created']),
            'updated': _time(row['updated']),
          };
        }(),
    ];
    final ends = <String>{};
    final settlements = [
      for (final item in _list(root['settlements']))
        () {
          final row = _map(item);
          final start = _date(row['start']), end = _date(row['end']);
          final ml = _int(row['ml']);
          final rate = _int(row['rate']);
          final amount = _int(row['amount']);
          if (!ends.add(end) ||
              start.compareTo(end) > 0 ||
              ml < 0 ||
              rate <= 0 ||
              rate > 99999999 ||
              amount != payable(ml, rate)) {
            throw const FormatException('Bad settlement');
          }
          return <String, Object?>{
            'start': start,
            'end': end,
            'ml': ml,
            'rate': rate,
            'amount': amount,
            'created': _time(row['created']),
          };
        }(),
    ];
    final settings = <String, String>{};
    for (final MapEntry(:key, :value) in _map(root['settings']).entries) {
      if (keptSettings.contains(key) && value is String) settings[key] = value;
    }
    return Backup(milk: milk, settlements: settlements, settings: settings);
  }

  static Map<String, Object?> _map(Object? value) => value is Map
      ? value.cast<String, Object?>()
      : throw const FormatException('Expected an object');
  static List<Object?> _list(Object? value) =>
      value is List ? value : throw const FormatException('Expected a list');
  static int _int(Object? value) =>
      value is int ? value : throw const FormatException('Expected a number');
  static String _time(Object? value) =>
      value is String && DateTime.tryParse(value) != null
      ? value
      : throw const FormatException('Bad time');

  /// A real calendar date written as yyyy-mm-dd.
  static String _date(Object? value) {
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null || dateKey(parsed) != value) {
      throw const FormatException('Bad date');
    }
    return value as String;
  }
}
