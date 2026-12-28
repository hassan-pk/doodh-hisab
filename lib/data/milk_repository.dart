import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import '../core/values.dart';
import 'backup.dart';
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
    _check(date, ml);
    await db.transaction((tx) async {
      final closed = await tx.query(
        'settlements',
        where: 'end >= ?',
        whereArgs: [dateKey(date)],
        limit: 1,
      );
      if (closed.isNotEmpty && !allowClosed) throw ClosedPeriodException();
      await _write(tx, date, ml);
    });
  }

  void _check(DateTime date, int ml) {
    if (ml < 0 ||
        ml > 100000 ||
        ml % 250 != 0 ||
        calendarDate(date).isAfter(calendarDate(clock()))) {
      throw ArgumentError('Invalid milk entry');
    }
  }

  /// Keeps the first-recorded time of an entry that is only being changed.
  Future<void> _write(Transaction tx, DateTime date, int ml) async {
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
  }

  /// Records [ml] on each of [days] that has nothing yet, never overwriting.
  /// Returns the days that were added.
  Future<List<DateTime>> fill(List<DateTime> days, int ml) async {
    for (final day in days) {
      _check(day, ml);
    }
    return db.transaction((tx) async {
      final added = <DateTime>[];
      for (final day in days) {
        final closed = await tx.query(
          'settlements',
          where: 'end >= ?',
          whereArgs: [dateKey(day)],
          limit: 1,
        );
        if (closed.isNotEmpty) throw ClosedPeriodException();
        final present = await tx.query(
          'milk',
          where: 'date = ?',
          whereArgs: [dateKey(day)],
          limit: 1,
        );
        if (present.isNotEmpty) continue;
        await _write(tx, day, ml);
        added.add(day);
      }
      return added;
    });
  }

  /// Puts several days back as they were, all or none. Null removes the entry.
  Future<void> revert(
    Map<DateTime, int?> previous, {
    bool allowClosed = false,
  }) async {
    for (final MapEntry(key: day, value: ml) in previous.entries) {
      if (ml != null) _check(day, ml);
    }
    await db.transaction((tx) async {
      for (final MapEntry(key: day, value: ml) in previous.entries) {
        final closed = await tx.query(
          'settlements',
          where: 'end >= ?',
          whereArgs: [dateKey(day)],
          limit: 1,
        );
        if (closed.isNotEmpty && !allowClosed) throw ClosedPeriodException();
        if (ml == null) {
          await tx.delete('milk', where: 'date = ?', whereArgs: [dateKey(day)]);
        } else {
          await _write(tx, day, ml);
        }
      }
    });
  }

  /// Takes back the newest Hisab only, so earlier paid periods stay fixed.
  /// The milk entries are kept and become unpaid again.
  Future<void> reopen(int id) async {
    await db.transaction((tx) async {
      final latest = await tx.query(
        'settlements',
        orderBy: 'end DESC',
        limit: 1,
      );
      if (latest.isEmpty || latest.first['id'] != id) {
        throw StateError('Only the newest Hisab can be reopened');
      }
      await tx.delete('settlements', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<Backup> export() => db.transaction((tx) async {
    return Backup(
      milk: [
        for (final row in await tx.query('milk', orderBy: 'date'))
          {...row}..remove('id'),
      ],
      settlements: [
        for (final row in await tx.query('settlements', orderBy: 'end'))
          {...row}..remove('id'),
      ],
      settings: {
        for (final row in await tx.query('settings'))
          if (Backup.keptSettings.contains(row['key']))
            row['key'] as String: row['value'] as String,
      },
    );
  });

  /// Replaces the whole diary with [backup], or changes nothing.
  Future<void> replace(Backup backup) async {
    await db.transaction((tx) async {
      await tx.delete('milk');
      await tx.delete('settlements');
      await tx.delete('settings');
      for (final row in backup.milk) {
        await tx.insert('milk', row);
      }
      for (final row in backup.settlements) {
        await tx.insert('settlements', row);
      }
      for (final MapEntry(:key, :value) in backup.settings.entries) {
        await tx.insert('settings', {'key': key, 'value': value});
      }
      // Someone restoring a diary has already been shown around.
      await tx.insert('settings', {
        'key': 'walkthrough_completed',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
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
