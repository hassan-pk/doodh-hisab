import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:doodh_hisab/app/app.dart';
import 'package:doodh_hisab/data/backup.dart';
import 'package:doodh_hisab/data/milk_repository.dart';
import 'package:doodh_hisab/features/backup/diary_files.dart';

class FakeFiles extends DiaryFiles {
  String? saved, toOpen;
  final shared = <String, Uint8List>{};
  @override
  Future<bool> save(String name, String text) async {
    saved = text;
    return true;
  }

  @override
  Future<String?> open() async => toOpen;
  @override
  Future<void> share(String name, Uint8List bytes, String mimeType) async {
    shared[name] = bytes;
  }
}

Future<MilkRepository> openDiary() async {
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: MilkRepository.createSchema,
      singleInstance: false,
    ),
  );
  return MilkRepository(db);
}

Finder byKey(String key) => find.byKey(ValueKey(key));

Future<void> open(
  WidgetTester tester,
  MilkRepository repository,
  FakeFiles files,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await repository.completeWalkthrough();
  await tester.pumpWidget(DoodhHisabApp(repository: repository, files: files));
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester, MilkRepository repository) async {
  await tester.pumpWidget(const SizedBox());
  await repository.db.close();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('a backup restores entries and paid snapshots exactly', () async {
    final source = await openDiary();
    await source.save(DateTime(2026, 3, 1), 1500);
    await source.close(DateTime(2026, 3, 1), 20000);
    await source.save(DateTime(2026, 3, 2), 0);
    final text = (await source.export()).encode();

    final other = await openDiary();
    await other.save(DateTime(2026, 1, 1), 250);
    await other.replace(Backup.decode(text));
    expect((await other.export()).milk, (await source.export()).milk);
    expect(
      (await other.export()).settlements,
      (await source.export()).settlements,
    );
    expect(await other.defaultRate(), 20000);
    expect(await other.walkthroughCompleted(), isTrue);
    await source.db.close();
    await other.db.close();
  });

  test('damaged or altered backups are refused', () async {
    final source = await openDiary();
    await source.save(DateTime(2026, 3, 1), 1500);
    await source.close(DateTime(2026, 3, 1), 20000);
    final text = (await source.export()).encode();
    void refused(void Function(Map<String, dynamic>) damage) {
      final data = jsonDecode(text) as Map<String, dynamic>;
      damage(data);
      expect(() => Backup.decode(jsonEncode(data)), throwsFormatException);
    }

    expect(() => Backup.decode('hello'), throwsFormatException);
    refused((d) => d['app'] = 'other');
    refused((d) => d['milk'][0]['ml'] = 333);
    refused((d) => d['milk'][0]['date'] = '2026-02-30');
    refused((d) => d['milk'].add(d['milk'][0]));
    refused((d) => d['settlements'][0]['amount'] = 1);
    refused((d) => d['settlements'][0]['rate'] = 0);
    refused((d) => d.remove('settlements'));
    await source.db.close();
  });

  test('only the newest Hisab can be reopened', () async {
    final repository = await openDiary();
    await repository.save(DateTime(2026, 3, 1), 1000);
    final first = await repository.close(DateTime(2026, 3, 1), 20000);
    await repository.save(DateTime(2026, 3, 2), 1000);
    final second = await repository.close(DateTime(2026, 3, 2), 20000);
    await expectLater(repository.reopen(first.id), throwsStateError);
    expect((await repository.settlements()).length, 2);
    await repository.reopen(second.id);
    expect((await repository.settlements()).single.id, first.id);
    expect((await repository.entries()).length, 2);
    await repository.db.close();
  });

  testWidgets('a backup is saved and restored after a warning', (tester) async {
    final repository = await openDiary();
    final files = FakeFiles();
    await repository.save(DateTime(2026, 3, 1), 1500);
    await open(tester, repository, files);
    await press(tester, byKey('backup'));
    await press(tester, byKey('backup-save'));
    expect(Backup.decode(files.saved!).milk.single['ml'], 1500);

    await repository.save(DateTime(2026, 3, 1), 250);
    files.toOpen = 'not a backup';
    await press(tester, byKey('backup-restore'));
    expect(find.text('That is not a Doodh Hisab backup'), findsOneWidget);

    files.toOpen = files.saved;
    await press(tester, byKey('backup-restore'));
    expect((await repository.entries()).single.millilitres, 250);
    await press(tester, find.text('Restore a backup').last);
    expect((await repository.entries()).single.millilitres, 1500);
    await close(tester, repository);
  });

  testWidgets('a receipt can be shared and a mistaken payment reopened', (
    tester,
  ) async {
    final repository = await openDiary();
    final files = FakeFiles();
    await repository.save(DateTime(2026, 3, 1), 1000);
    final paid = await repository.close(DateTime(2026, 3, 1), 20000);
    await open(tester, repository, files);
    await press(tester, byKey('nav-2'));
    await press(tester, byKey('hisab-${paid.id}'));

    await tester.runAsync(() async {
      await tester.tap(byKey('receipt-share'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(files.shared.keys.single, 'hisab-2026-03-01.png');
    expect(files.shared.values.single.sublist(1, 4), 'PNG'.codeUnits);

    await press(tester, byKey('receipt-reopen'));
    expect((await repository.settlements()).length, 1);
    await press(tester, find.text('Reopen').last);
    expect(await repository.settlements(), isEmpty);
    expect((await repository.entries()).single.millilitres, 1000);
    expect(byKey('hold-to-pay'), findsOneWidget);
    await close(tester, repository);
  });
}
