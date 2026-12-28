import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import '../core/values.dart';
import 'models.dart';

class MilkRepository {
  MilkRepository(this.db, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;
  final Database db;
  final DateTime Function() clock;
  static Future<MilkRepository> open() async {
    final db = await openDatabase(
      path.join(await getDatabasesPath(), 'doodh_hisab.db'),
      version: 1,
      onCreate: createSchema,
    );
    return MilkRepository(db);
  }

  static Future<void> createSchema(Database db, int version) async {
    await db.execute(
      'CREATE TABLE milk (id INTEGER PRIMARY KEY, date TEXT NOT NULL UNIQUE, ml INTEGER NOT NULL CHECK(ml >= 0 AND ml <= 100000 AND ml % 250 = 0), created TEXT NOT NULL, updated TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE settlements (id INTEGER PRIMARY KEY, start TEXT NOT NULL, end TEXT NOT NULL UNIQUE, ml INTEGER NOT NULL, rate INTEGER NOT NULL CHECK(rate > 0), amount INTEGER NOT NULL, created TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
  }

  Future<List<MilkEntry>> entries() async => (await db.query(
    'milk',
    orderBy: 'date DESC',
  )).map(MilkEntry.fromMap).toList();
  Future<List<Settlement>> settlements() async => (await db.query(
    'settlements',
    orderBy: 'end DESC',
  )).map(Settlement.fromMap).toList();
  Future<int?> defaultRate() async {
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['rate'],
    );
    return rows.isEmpty ? null : int.tryParse(rows.first['value'] as String);
  }

  Future<bool> walkthroughCompleted() async {
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['walkthrough_completed'],
    );
    return rows.isNotEmpty && rows.first['value'] == '1';
  }

  Future<void> completeWalkthrough() async {
    await db.insert('settings', {
      'key': 'walkthrough_completed',
      'value': '1',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> save(DateTime date, int ml, {bool allowClosed = false}) async {
    if (ml < 0 ||
        ml > 100000 ||
        ml % 250 != 0 ||
        calendarDate(date).isAfter(calendarDate(clock()))) {
      throw ArgumentError('Invalid milk entry');
    }
    await db.transaction((tx) async {
      final closed = await tx.query(
        'settlements',
        where: 'end >= ?',
        whereArgs: [dateKey(date)],
        limit: 1,
      );
      if (closed.isNotEmpty && !allowClosed) throw ClosedPeriodException();
      final key = dateKey(date);
      final now = clock().toIso8601String();
      final changed = await tx.update(
        'milk',
        {'ml': ml, 'updated': now},
        where: 'date = ?',
        whereArgs: [key],
      );
      if (changed == 0) {
        await tx.insert('milk', {
          'date': key,
          'ml': ml,
          'created': now,
          'updated': now,
        });
      }
    });
  }

  /// Returns a day to "unrecorded", for undoing its first entry.
  Future<void> remove(DateTime date, {bool allowClosed = false}) async {
    await db.transaction((tx) async {
      final closed = await tx.query(
        'settlements',
        where: 'end >= ?',
        whereArgs: [dateKey(date)],
        limit: 1,
      );
      if (closed.isNotEmpty && !allowClosed) throw ClosedPeriodException();
      await tx.delete('milk', where: 'date = ?', whereArgs: [dateKey(date)]);
    });
  }

  Future<Settlement> close(DateTime end, int ratePaisa) async {
    if (ratePaisa <= 0 ||
        ratePaisa > 99999999 ||
        calendarDate(end).isAfter(calendarDate(clock()))) {
      throw ArgumentError('Invalid settlement');
    }
    return db.transaction((tx) async {
      final entries = (await tx.query('milk')).map(MilkEntry.fromMap).toList();
      final previous = (await tx.query(
        'settlements',
      )).map(Settlement.fromMap).toList();
      final bill = calculateBill(entries, previous, end);
      if (bill.start.isAfter(bill.end) || bill.entryCount == 0) {
        throw StateError('No open period');
      }
      final created = clock();
      final map = <String, Object?>{
        'start': dateKey(bill.start),
        'end': dateKey(bill.end),
        'ml': bill.millilitres,
        'rate': ratePaisa,
        'amount': bill.amount(ratePaisa),
        'created': created.toIso8601String(),
      };
      final id = await tx.insert('settlements', map);
      await tx.insert('settings', {
        'key': 'rate',
        'value': ratePaisa.toString(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return Settlement.fromMap({...map, 'id': id});
    });
  }
}
