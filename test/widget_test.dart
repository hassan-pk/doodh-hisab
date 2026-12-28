import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/app/app.dart';
import 'package:doodh_hisab/core/values.dart';
import 'package:doodh_hisab/data/milk_repository.dart';
import 'package:doodh_hisab/features/home/home_screen.dart';

void main() {
  setUpAll(sqfliteFfiInit);
  testWidgets(
    'first-launch walkthrough completes once and stays hidden on relaunch',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: MilkRepository.createSchema,
        ),
      );
      final repository = MilkRepository(db);
      await tester.pumpWidget(DoodhHisabApp(repository: repository));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('walkthrough-next')), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const ValueKey('walkthrough-next')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('walkthrough-next')));
      await tester.pumpAndSettle();
      expect(await repository.walkthroughCompleted(), isTrue);
      expect(find.byKey(const ValueKey('nav-0')), findsOneWidget);
      expect(await repository.entries(), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(DoodhHisabApp(repository: repository));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('walkthrough-next')), findsNothing);
      expect(find.byKey(const ValueKey('nav-0')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
  testWidgets('home saves in one tap and another quantity replaces it', (
    tester,
  ) async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: MilkRepository.createSchema,
      ),
    );
    final repository = MilkRepository(db);
    await repository.completeWalkthrough();
    await tester.pumpWidget(DoodhHisabApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('دودھ حساب'), findsOneWidget);
    expect(find.byKey(const ValueKey('quantity-dial')), findsOneWidget);
    await tester.ensureVisible(find.text('1 L').first);
    await tester.tap(find.text('1 L').first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('saved-quantity'))).data,
      '1',
    );
    expect((await repository.entries()).single.millilitres, 1000);
    await tester.ensureVisible(find.text('½ L').first);
    await tester.tap(find.text('½ L').first);
    await tester.pumpAndSettle();
    expect((await repository.entries()).single.millilitres, 500);
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('saved-quantity'))).data,
      '½',
    );
    expect((await repository.entries()).length, 1);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
  testWidgets('small phone at large text scale scrolls without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: MilkRepository.createSchema,
      ),
    );
    final repository = MilkRepository(db);
    await repository.completeWalkthrough();
    await repository.save(DateTime.now(), 1000);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: DoodhHisabApp(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) => widget is QuantityButton && widget.ml == 1000,
      ),
      150,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('nav-1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getTopLeft(find.byTooltip(Words.previousMonth)).dy,
      greaterThanOrEqualTo(0),
    );
    await tester.tap(find.byKey(const ValueKey('nav-2')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(find.byType(TextField), '200');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('hold-to-pay')),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });

  testWidgets('Urdu custom quantity controls work with reduced motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: MilkRepository.createSchema,
      ),
    );
    final repository = MilkRepository(db);
    await repository.completeWalkthrough();
    await tester.pumpWidget(DoodhHisabApp(repository: repository));
    await tester.pumpAndSettle();
    final other = find.byKey(const ValueKey('other-quantity'));
    await tester.scrollUntilVisible(other, 150);
    await tester.tap(other);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pad-fraction-250')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('pad-value'))).data,
      '1¼ L',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('pad-save')));
    await tester.tap(find.byKey(const ValueKey('pad-save')));
    await tester.pumpAndSettle();
    expect((await repository.entries()).single.millilitres, 1250);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });

  testWidgets('a Hisab closes only after the button is held', (tester) async {
    final db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: MilkRepository.createSchema,
      ),
    );
    final repository = MilkRepository(db);
    await repository.completeWalkthrough();
    await repository.save(DateTime.now(), 1750);
    await tester.pumpWidget(DoodhHisabApp(repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-2')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(TextField),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(find.byType(TextField), '200');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    final hold = find.byKey(const ValueKey('hold-to-pay'));
    await tester.scrollUntilVisible(
      hold,
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    // A tap, or letting go early, pays nothing.
    await tester.tap(hold);
    await tester.pumpAndSettle();
    final early = await tester.startGesture(tester.getCenter(hold));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await early.up();
    await tester.pumpAndSettle();
    expect(await repository.settlements(), isEmpty);
    // Sliding away while holding abandons it.
    final slide = await tester.startGesture(tester.getCenter(hold));
    await tester.pump(const Duration(milliseconds: 300));
    await slide.moveBy(const Offset(0, -60));
    await tester.pump(const Duration(seconds: 2));
    await slide.up();
    await tester.pumpAndSettle();
    expect(await repository.settlements(), isEmpty);

    await tester.ensureVisible(hold);
    await tester.pumpAndSettle();
    final full = await tester.startGesture(tester.getCenter(hold));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await full.up();
    await tester.pumpAndSettle();
    expect((await repository.settlements()).single.amountPaisa, 35000);
    expect((await repository.entries()).single.millilitres, 1750);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('receipt-amount'))).data,
      'Rs. 350',
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('receipt-done')));
    await tester.tap(find.byKey(const ValueKey('receipt-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hold-to-pay')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
