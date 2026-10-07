import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/core/values.dart';
import 'package:doodh_hisab/data/milk_repository.dart';
import 'package:doodh_hisab/data/models.dart';

void main() {
  late MilkRepository repository;
  final today = DateTime(2026, 10, 7);
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: MilkRepository.createSchema,
      ),
    );
    repository = MilkRepository(db, clock: () => today);
  });
  tearDown(() => repository.db.close());
  test('adds today using a local calendar date', () async {
    await repository.save(today, 1000);
    final e = await repository.entries();
    expect(e.length, 1);
    expect(dateKey(e.single.date), '2026-10-07');
    expect(e.single.millilitres, 1000);
  });
  test('changing today updates one row and preserves creation time', () async {
    await repository.save(today, 1000);
    final before = (await repository.db.query('milk')).single;
    await repository.save(today, 500);
    final after = (await repository.db.query('milk')).single;
    expect((await repository.entries()).length, 1);
    expect(after['id'], before['id']);
    expect(after['created'], before['created']);
    expect(after['ml'], 500);
  });
  test('totals milk and counts only milk days', () async {
    await repository.save(DateTime(2026, 10, 5), 1000);
    await repository.save(DateTime(2026, 10, 6), 0);
    await repository.save(today, 500);
    final b = calculateBill(await repository.entries(), [], today);
    expect(b.millilitres, 1500);
    expect(b.milkDays, 2);
    expect(b.entryCount, 3);
  });
  test('integer rate times quantity handles decimal paisa', () {
    expect(payable(25500, 20000), 510000);
    expect(payable(250, 19050), 4763);
    expect(parseRate('200.25'), 20025);
    expect(parseRate('1.234'), isNull);
    expect(parseRate('0'), isNull);
  });
  test(
    'settlement persists immutable snapshot and keeps milk records',
    () async {
      await repository.save(DateTime(2026, 10, 1), 1000);
      await repository.save(today, 500);
      final s = await repository.close(today, 20000);
      expect(s.start, DateTime(2026, 10, 1));
      expect(s.end, today);
      expect(s.millilitres, 1500);
      expect(s.amountPaisa, 30000);
      expect((await repository.entries()).length, 2);
      expect((await repository.settlements()).length, 1);
      expect(await repository.defaultRate(), 20000);
    },
  );
  test('next period starts next calendar day, regardless of month', () async {
    await repository.save(DateTime(2026, 9, 18), 1000);
    await repository.close(DateTime(2026, 9, 18), 20000);
    await repository.save(DateTime(2026, 9, 20), 750);
    final b = calculateBill(
      await repository.entries(),
      await repository.settlements(),
      today,
    );
    expect(b.start, DateTime(2026, 9, 19));
    expect(b.millilitres, 750);
  });
  test('quarter litre quantities are exact', () async {
    await repository.save(today, 1750);
    expect(litres((await repository.entries()).single.millilitres), '1.75 L');
    expect(litres(1500, fractions: true), '1½ L');
    expect(payable(1750, 20000), 35000);
    expect(() => repository.save(today, 333), throwsArgumentError);
  });
  test(
    'closed corrections need explicit approval and preserve snapshot',
    () async {
      await repository.save(today, 1000);
      await repository.close(today, 20000);
      await expectLater(
        repository.save(today, 500),
        throwsA(isA<ClosedPeriodException>()),
      );
      await repository.save(today, 500, allowClosed: true);
      expect((await repository.entries()).single.millilitres, 500);
      expect((await repository.settlements()).single.millilitres, 1000);
      expect(
        calculateBill(
          await repository.entries(),
          await repository.settlements(),
          today,
        ).millilitres,
        0,
      );
    },
  );
  test('duplicate settlement fails and does not change history', () async {
    await repository.save(today, 1000);
    await repository.close(today, 20000);
    await expectLater(repository.close(today, 20000), throwsStateError);
    expect((await repository.settlements()).length, 1);
  });
  test('selected closing date excludes later milk', () async {
    await repository.save(DateTime(2026, 10, 5), 500);
    await repository.save(today, 2000);
    final s = await repository.close(DateTime(2026, 10, 5), 20000);
    expect(s.millilitres, 500);
    expect(
      calculateBill(
        await repository.entries(),
        await repository.settlements(),
        today,
      ).millilitres,
      2000,
    );
  });
  test('zero-milk period can close and future dates are rejected', () async {
    await repository.save(today, 0);
    expect((await repository.close(today, 20000)).amountPaisa, 0);
    await expectLater(
      repository.save(nextDay(today), 1000),
      throwsArgumentError,
    );
  });
}
