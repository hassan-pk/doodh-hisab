import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/app/app.dart';
import 'package:doodh_hisab/core/values.dart';
import 'package:doodh_hisab/data/milk_repository.dart';
import 'package:doodh_hisab/shared/components.dart';

Future<MilkRepository> openDiary({bool walkthrough = true}) async {
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: MilkRepository.createSchema,
    ),
  );
  final repository = MilkRepository(db);
  if (walkthrough) await repository.completeWalkthrough();
  return repository;
}

Future<void> close(WidgetTester tester, MilkRepository repository) async {
  await tester.pumpWidget(const SizedBox());
  await repository.db.close();
}

void phone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder tab(int index) => find.byKey(ValueKey('nav-$index'));

Finder card(int ml) => find.byWidgetPredicate(
  (widget) => widget is MilkQuantityCard && widget.ml == ml,
);

/// Progress of every check-mark burst and poured bottle still in the tree.
Iterable<int> pours(WidgetTester tester) => tester
    .widgetList<MilkQuantityCard>(
      find.byType(MilkQuantityCard, skipOffstage: false),
    )
    .map((card) => card.pour);

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('a tab keeps its month and typed price while switching', (
    tester,
  ) async {
    phone(tester, const Size(390, 844));
    final repository = await openDiary();
    await repository.save(DateTime.now(), 1000);
    await tester.pumpWidget(DoodhHisabApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Words.previousMonth));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final earlier = monthLabel(
      DateTime(now.year, now.month - 1),
    ).split('\n').last;

    await tester.tap(tab(2));
    await tester.pump(const Duration(milliseconds: 60));
    // Still fading out, and still showing the month that was chosen.
    expect(find.text(earlier), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '250');
    await tester.pump();

    await tester.tap(tab(1));
    await tester.pump(const Duration(milliseconds: 60));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '250',
    );
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.pumpAndSettle();
    expect(find.text(earlier), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await close(tester, repository);
  });

  testWidgets('only a real save celebrates, and returning does not replay', (
    tester,
  ) async {
    phone(tester, const Size(390, 844));
    final repository = await openDiary();
    await repository.save(DateTime.now(), 500);
    await tester.pumpWidget(DoodhHisabApp(repository: repository));
    await tester.pumpAndSettle();
    expect(pours(tester), everyElement(0));
    expect(
      tester.widget<SuccessBurst>(find.byType(SuccessBurst)).play,
      isFalse,
    );

    await tester.tap(card(1000));
    await tester.pumpAndSettle();
    expect(pours(tester).where((pour) => pour > 0), [1]);
    final burst = tester.state(find.byType(SuccessBurst));

    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    await tester.tap(tab(0));
    await tester.pump();
    expect(identical(tester.state(find.byType(SuccessBurst)), burst), isTrue);
    expect(pours(tester).where((pour) => pour > 0), [1]);
    await tester.pumpAndSettle();
    await close(tester, repository);
  });

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 640), 1.6),
  ]) {
    testWidgets('saving never moves the quantity cards ($size at $scale)', (
      tester,
    ) async {
      phone(tester, size);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repository = await openDiary();
      await tester.pumpWidget(DoodhHisabApp(repository: repository));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(card(1000), 100);
      await tester.pumpAndSettle();
      final before = tester.getRect(card(1000));

      for (final ml in [1000, 500, 1000]) {
        await tester.ensureVisible(card(ml));
        await tester.pumpAndSettle();
        final top = tester.getRect(card(ml));
        await tester.tap(card(ml));
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.getRect(card(ml)), top);
        }
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(card(1000));
      await tester.pumpAndSettle();
      expect(tester.getSize(card(1000)), before.size);
      expect(tester.takeException(), isNull);
      await close(tester, repository);
    });
  }

  for (final walkthrough in [true, false]) {
    testWidgets('launch shows no shell or spinner early ($walkthrough)', (
      tester,
    ) async {
      final repository = await openDiary(walkthrough: walkthrough);
      await tester.pumpWidget(DoodhHisabApp(repository: repository));
      // The very first frame, before the diary has loaded.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppBar), findsNothing);
      expect(tab(0), findsNothing);
      await tester.pumpAndSettle();
      expect(tab(0), walkthrough ? findsOneWidget : findsNothing);
      await close(tester, repository);
    });
  }
}
