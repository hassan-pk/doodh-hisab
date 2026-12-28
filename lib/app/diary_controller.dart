import 'package:flutter/foundation.dart';
import '../core/values.dart';
import '../data/backup.dart';
import '../data/milk_repository.dart';
import '../data/models.dart';
import '../data/models.dart' as models;

class DiaryController extends ChangeNotifier {
  DiaryController(this.repository);
  final MilkRepository repository;
  bool _disposed = false;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<MilkEntry> entries = [];
  List<Settlement> settlements = [];
  int? defaultRate;
  bool walkthroughCompleted = false;
  bool loading = true, busy = false;
  String? error;
  Future<void> load() async {
    loading = true;
    error = null;
    _emit();
    try {
      await refresh();
    } catch (_) {
      error = Words.loadError;
    }
    loading = false;
    _emit();
  }

  Future<void> refresh() async {
    final e = await repository.entries();
    final s = await repository.settlements();
    final r = await repository.defaultRate();
    final walkthrough = await repository.walkthroughCompleted();
    entries = e;
    settlements = s;
    defaultRate = r;
    walkthroughCompleted = walkthrough;
  }

  MilkEntry? entry(DateTime day) {
    for (final e in entries) {
      if (dateKey(e.date) == dateKey(day)) return e;
    }
    return null;
  }

  bool isClosed(DateTime day) => settlements.any((s) => !day.isAfter(s.end));
  Bill bill(DateTime end) => calculateBill(entries, settlements, end);
  Future<bool> save(DateTime day, int ml, {bool allowClosed = false}) async =>
      _mutate(() => repository.save(day, ml, allowClosed: allowClosed));
  List<DateTime> missedDays(DateTime today) =>
      models.missedDays(entries, settlements, today);
  Future<bool> revert(
    Map<DateTime, int?> previous, {
    bool allowClosed = false,
  }) async =>
      _mutate(() => repository.revert(previous, allowClosed: allowClosed));

  /// The days that were added, or null if nothing could be saved.
  Future<List<DateTime>?> fill(List<DateTime> days, int ml) async {
    var added = <DateTime>[];
    final done = await _mutate(() async {
      added = await repository.fill(days, ml);
    });
    return done ? added : null;
  }

  Future<bool> close(DateTime end, int rate) async =>
      _mutate(() => repository.close(end, rate));
  Future<bool> reopen(int id) => _mutate(() => repository.reopen(id));
  Future<String> exportBackup() async => (await repository.export()).encode();
  Future<bool> importBackup(Backup backup) =>
      _mutate(() => repository.replace(backup));
  Future<bool> completeWalkthrough() => _mutate(repository.completeWalkthrough);
  Future<bool> _mutate(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    _emit();
    try {
      await action();
      await refresh();
      return true;
    } catch (_) {
      error = Words.error;
      return false;
    } finally {
      busy = false;
      _emit();
    }
  }
}
