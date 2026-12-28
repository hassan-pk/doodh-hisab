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

Future<void> open(WidgetTester tester, MilkRepository repository) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(DoodhHisabApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester, MilkRepository repository) async {
  await tester.pumpWidget(const SizedBox());
  await repository.db.close();
}

Finder byKey(String key) => find.byKey(ValueKey(key));

/// Lets a save finish without waiting out the undo countdown.
Future<void> settleSave(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<List<int>> quantities(MilkRepository repository) async => [
  for (final entry in await repository.entries()) entry.millilitres,
];

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('number pad saves a typed quantity', (tester) async {
    final repository = await openDiary();
    await open(tester, repository);
    await tester.tap(byKey('other-quantity'));
    await tester.pumpAndSettle();
    for (final key in ['pad-1', 'pad-2', 'pad-fraction-750']) {
      await tester.tap(byKey(key));
    }
    await tester.pump();
    expect(tester.widget<Text>(byKey('pad-value')).data, '12¾ L');
    // Three more zeros would pass the 100 litre limit, so only one is taken.
    await tester.tap(byKey('pad-delete'));
    await tester.tap(byKey('pad-delete'));
    for (final key in ['pad-3', 'pad-0', 'pad-0']) {
      await tester.tap(byKey(key));
    }
    await tester.pump();
    expect(tester.widget<Text>(byKey('pad-value')).data, '30¾ L');
    await tester.tap(byKey('pad-save'));
    await tester.pumpAndSettle();
    expect(await quantities(repository), [30750]);
    await close(tester, repository);
  });

  testWidgets('turning the knob saves where the finger lifts', (tester) async {
    final repository = await openDiary();
    await open(tester, repository);
    final dial = tester.getRect(byKey('quantity-dial'));
    final ring = dial.width * 148 / 340;
    final top = dial.center + Offset(0, -ring);
    // Touching the knob alone records nothing.
    await tester.tapAt(top);
    await settleSave(tester);
    expect(await quantities(repository), isEmpty);
    // A quarter turn is ¾ L, half a turn 1½ L.
    final drag = await tester.startGesture(top);
    await tester.pump();
    await drag.moveTo(dial.center + Offset(ring, 0));
    await drag.moveTo(dial.center + Offset(0, ring));
    await tester.pump();
    expect(await quantities(repository), isEmpty);
    await drag.up();
    await settleSave(tester);
    expect(await quantities(repository), [1500]);
    await close(tester, repository);
  });

  testWidgets('swiping across the rest of the ring saves nothing', (
    tester,
  ) async {
    final repository = await openDiary();
    await open(tester, repository);
    final dial = tester.getRect(byKey('quantity-dial'));
    final bottom = dial.center + Offset(0, dial.width * 148 / 340);
    await tester.dragFrom(bottom, const Offset(0, -200));
    await settleSave(tester);
    await tester.tapAt(bottom);
    await settleSave(tester);
    expect(await quantities(repository), isEmpty);
    await close(tester, repository);
  });

  testWidgets('undo restores the earlier quantity or none', (tester) async {
    final repository = await openDiary();
    await open(tester, repository);
    await tester.tap(byKey('more-milk'));
    await settleSave(tester);
    await tester.tap(byKey('more-milk'));
    await settleSave(tester);
    expect(await quantities(repository), [500]);
    await tester.tap(byKey('undo'));
    await settleSave(tester);
    expect(await quantities(repository), [250]);

    await tester.tap(byKey('no-milk'));
    await settleSave(tester);
    expect(await quantities(repository), [0]);
    await tester.pumpAndSettle();
    // The offer to undo expires.
    expect(byKey('undo'), findsNothing);
    await close(tester, repository);
  });

  testWidgets('undoing a first entry leaves the day unrecorded', (
    tester,
  ) async {
    final repository = await openDiary();
    await open(tester, repository);
    await tester.tap(byKey('no-milk'));
    await settleSave(tester);
    await tester.tap(byKey('undo'));
    await settleSave(tester);
    expect(await quantities(repository), isEmpty);
    await close(tester, repository);
  });

  testWidgets('missed days are offered and open the record', (tester) async {
    final repository = await openDiary();
    final now = calendarDate(DateTime.now());
    await repository.save(DateTime(now.year, now.month, now.day - 3), 1000);
    await open(tester, repository);
    expect(find.text('2 days not recorded  →'), findsOneWidget);
    await tester.ensureVisible(byKey('missed-days'));
    await tester.tap(byKey('missed-days'));
    await tester.pumpAndSettle();
    expect(find.byTooltip(Words.previousMonth), findsOneWidget);
    await close(tester, repository);
  });

  test('removing a day respects a paid Hisab', () async {
    final repository = await openDiary();
    final paidDay = DateTime(2026, 3, 1);
    await repository.save(paidDay, 1000);
    await repository.close(paidDay, 20000);
    await expectLater(
      repository.revert({paidDay: null}),
      throwsA(isA<ClosedPeriodException>()),
    );
    expect(await quantities(repository), [1000]);
    // An explicit correction removes the entry but not the paid snapshot.
    await repository.revert({paidDay: null}, allowClosed: true);
    expect(await quantities(repository), isEmpty);
    expect((await repository.settlements()).single.amountPaisa, 20000);
    await repository.db.close();
  });

  test('missed days start after the last payment and count zero milk', () {
    MilkEntry milk(int day, int ml) =>
        MilkEntry(date: DateTime(2026, 3, day), millilitres: ml);
    final paid = Settlement(
      id: 1,
      start: DateTime(2026, 3),
      end: DateTime(2026, 3, 3),
      millilitres: 0,
      ratePaisa: 1,
      amountPaisa: 0,
      createdAt: DateTime(2026, 3, 3),
    );
    final today = DateTime(2026, 3, 8);
    expect(missedDays(const [], const [], today), isEmpty);
    expect(missedDays([milk(5, 0), milk(6, 500)], [paid], today), [
      DateTime(2026, 3, 4),
      DateTime(2026, 3, 7),
    ]);
  });
}
