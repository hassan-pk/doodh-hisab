import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/app/app.dart';
import 'package:doodh_hisab/data/milk_repository.dart';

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

Future<void> openHisab(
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
  await tester.tap(byKey('nav-2'));
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester, MilkRepository repository) async {
  await tester.pumpWidget(const SizedBox());
  await repository.db.close();
}

String rate(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

DateTime daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days);
}

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('the price steps by five rupees and never reaches zero', (
    tester,
  ) async {
    final repository = await openDiary();
    await repository.save(daysAgo(0), 1000);
    await openHisab(tester, repository);
    await tester.enterText(find.byType(TextField), '7');
    await tester.pump();
    await tester.tap(byKey('rate-up'));
    await tester.pump();
    expect(rate(tester), '12');
    await tester.tap(byKey('rate-down'));
    await tester.tap(byKey('rate-down'));
    await tester.pump();
    await tester.tap(byKey('rate-down'));
    await tester.pumpAndSettle();
    expect(rate(tester), '2');
    await close(tester, repository);
  });

  testWidgets('a screen reader pays through a confirmation', (tester) async {
    final semantics = tester.ensureSemantics();
    final repository = await openDiary();
    await repository.save(daysAgo(0), 1000);
    await openHisab(tester, repository);
    await tester.enterText(find.byType(TextField), '200');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(byKey('hold-to-pay'));
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel(RegExp('Hold to mark paid')));
    await tester.pumpAndSettle();
    expect(find.text('حساب بند کریں؟'), findsOneWidget);
    expect(await repository.settlements(), isEmpty);
    semantics.dispose();
    await close(tester, repository);
  });

  testWidgets('missed days are flagged before paying', (tester) async {
    final repository = await openDiary();
    await repository.save(daysAgo(3), 1000);
    await openHisab(tester, repository);
    expect(find.text('Check first: 2 days not recorded  →'), findsOneWidget);
    await tester.ensureVisible(byKey('check-missed'));
    await tester.tap(byKey('check-missed'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await close(tester, repository);
  });

  testWidgets('a past Hisab opens its receipt on a small phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repository = await openDiary();
    await repository.save(daysAgo(1), 100000);
    final paid = await repository.close(daysAgo(1), 99999999);
    await openHisab(tester, repository, size: const Size(320, 640));
    await tester.scrollUntilVisible(
      byKey('hisab-${paid.id}'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(byKey('hisab-${paid.id}'));
    await tester.pumpAndSettle();
    await tester.tap(byKey('hisab-${paid.id}'));
    await tester.pumpAndSettle();
    expect(byKey('receipt-amount'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester, repository);
  });
}
