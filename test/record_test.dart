import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/app/app.dart';
import 'package:doodh_hisab/core/values.dart';
import 'package:doodh_hisab/data/milk_repository.dart';
import 'package:doodh_hisab/data/models.dart';

Future<MilkRepository> openDiary() async {
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: MilkRepository.createSchema,
    ),
  );
  final repository = MilkRepository(db);
  await repository.completeWalkthrough();
  return repository;
}

Finder byKey(String key) => find.byKey(ValueKey(key));

Future<void> openRecord(
  WidgetTester tester,
  MilkRepository repository, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(DoodhHisabApp(repository: repository));
  await tester.pumpAndSettle();
  await tester.tap(byKey('nav-1'));
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester, MilkRepository repository) async {
  await tester.pumpWidget(const SizedBox());
  await repository.db.close();
}

Future<void> settleSave(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<Map<String, int>> diary(MilkRepository repository) async => {
  for (final e in await repository.entries()) dateKey(e.date): e.millilitres,
};

/// A day of the month before this one, which is always wholly in the past.
DateTime lastMonth(int day) {
  final now = DateTime.now();
  return DateTime(now.year, now.month - 1, day);
}

Future<void> showLastMonth(WidgetTester tester) async {
  await tester.tap(find.byTooltip(Words.previousMonth));
  await tester.pumpAndSettle();
}

Future<void> tapDay(WidgetTester tester, DateTime day) async {
  final cell = byKey('day-cell-${dateKey(day)}');
  await tester.ensureVisible(cell);
  await tester.pumpAndSettle();
  await tester.tap(cell);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('a day is changed in one tap and can be undone', (tester) async {
    final repository = await openDiary();
    await repository.save(lastMonth(3), 1000);
    await openRecord(tester, repository);
    await showLastMonth(tester);

    await tapDay(tester, lastMonth(3));
    await tester.tap(byKey('day-2500'));
    await settleSave(tester);
    expect(await diary(repository), {dateKey(lastMonth(3)): 2500});
    await tester.tap(byKey('undo'));
    await settleSave(tester);
    expect(await diary(repository), {dateKey(lastMonth(3)): 1000});

    await tapDay(tester, lastMonth(4));
    await tester.tap(byKey('day-other'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('pad-7'));
    await tester.ensureVisible(byKey('pad-save'));
    await tester.tap(byKey('pad-save'));
    await settleSave(tester);
    expect((await diary(repository))[dateKey(lastMonth(4))], 7000);
    await tester.tap(byKey('undo'));
    await settleSave(tester);
    expect(await diary(repository), {dateKey(lastMonth(3)): 1000});
    await close(tester, repository);
  });

  testWidgets('filling missed days keeps what is recorded and can be undone', (
    tester,
  ) async {
    final repository = await openDiary();
    await repository.save(lastMonth(1), 500);
    await repository.save(lastMonth(3), 0);
    await openRecord(tester, repository);
    await showLastMonth(tester);
    final length = DateTime(lastMonth(1).year, lastMonth(1).month + 1, 0).day;

    await tester.ensureVisible(byKey('fill-missed'));
    await tester.tap(byKey('fill-missed'));
    await settleSave(tester);
    var saved = await diary(repository);
    expect(saved.length, length);
    expect(saved[dateKey(lastMonth(1))], 500);
    expect(saved[dateKey(lastMonth(2))], 1000);
    expect(saved[dateKey(lastMonth(3))], 0);
    expect(byKey('fill-missed'), findsNothing);

    await tester.tap(byKey('undo'));
    await settleSave(tester);
    saved = await diary(repository);
    expect(saved, {dateKey(lastMonth(1)): 500, dateKey(lastMonth(3)): 0});
    await close(tester, repository);
  });

  testWidgets('a paid day warns before it can be changed', (tester) async {
    final repository = await openDiary();
    await repository.save(lastMonth(3), 1000);
    await repository.close(lastMonth(3), 20000);
    await openRecord(tester, repository);
    await showLastMonth(tester);
    await tapDay(tester, lastMonth(3));
    expect(byKey('day-2000'), findsNothing);
    await close(tester, repository);
  });

  testWidgets('the calendar fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = await openDiary();
    await repository.save(lastMonth(2), 100000);
    await openRecord(tester, repository, size: const Size(320, 640));
    await showLastMonth(tester);
    expect(tester.takeException(), isNull);
    await tapDay(tester, lastMonth(2));
    expect(tester.takeException(), isNull);
    await close(tester, repository);
  });

  test('filling and reverting never cross into a paid period', () async {
    final repository = await openDiary();
    final paid = DateTime(2026, 3, 1), open = DateTime(2026, 3, 2);
    await repository.save(paid, 1000);
    await repository.close(paid, 20000);
    // One paid day in the list stops the whole fill.
    await expectLater(
      repository.fill([open, paid], 1000),
      throwsA(isA<ClosedPeriodException>()),
    );
    expect(await diary(repository), {dateKey(paid): 1000});
    await expectLater(
      repository.revert({open: 500, paid: null}),
      throwsA(isA<ClosedPeriodException>()),
    );
    expect(await diary(repository), {dateKey(paid): 1000});
    expect(await repository.fill([open], 1000), [open]);
    expect(await repository.fill([open], 2000), isEmpty);
    await repository.db.close();
  });
}
