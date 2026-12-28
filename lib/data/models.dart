import '../core/calculations.dart';

class MilkEntry {
  const MilkEntry({required this.date, required this.millilitres});
  final DateTime date;
  final int millilitres;
  factory MilkEntry.fromMap(Map<String, Object?> m) => MilkEntry(
    date: DateTime.parse(m['date'] as String),
    millilitres: m['ml'] as int,
  );
}

class Settlement {
  const Settlement({
    required this.id,
    required this.start,
    required this.end,
    required this.millilitres,
    required this.ratePaisa,
    required this.amountPaisa,
    required this.createdAt,
  });
  final int id;
  final DateTime start, end, createdAt;
  final int millilitres, ratePaisa, amountPaisa;
  factory Settlement.fromMap(Map<String, Object?> m) => Settlement(
    id: m['id'] as int,
    start: DateTime.parse(m['start'] as String),
    end: DateTime.parse(m['end'] as String),
    millilitres: m['ml'] as int,
    ratePaisa: m['rate'] as int,
    amountPaisa: m['amount'] as int,
    createdAt: DateTime.parse(m['created'] as String),
  );
}

class Bill {
  const Bill({
    required this.start,
    required this.end,
    required this.millilitres,
    required this.milkDays,
    required this.entryCount,
  });
  final DateTime start, end;
  final int millilitres, milkDays, entryCount;
  int amount(int ratePaisa) => payable(millilitres, ratePaisa);
}

class ClosedPeriodException implements Exception {}

/// Unpaid days before [today] with nothing recorded, not even "no milk".
List<DateTime> missedDays(
  List<MilkEntry> entries,
  List<Settlement> settlements,
  DateTime today,
) {
  if (entries.isEmpty && settlements.isEmpty) return const [];
  final DateTime first;
  if (settlements.isEmpty) {
    first = entries.map((e) => e.date).reduce((a, b) => a.isBefore(b) ? a : b);
  } else {
    first = nextDay(
      settlements.map((s) => s.end).reduce((a, b) => a.isAfter(b) ? a : b),
    );
  }
  final recorded = {for (final e in entries) dateKey(e.date)};
  return [
    for (var day = first; day.isBefore(calendarDate(today)); day = nextDay(day))
      if (!recorded.contains(dateKey(day))) day,
  ];
}

Bill calculateBill(
  List<MilkEntry> entries,
  List<Settlement> settlements,
  DateTime end,
) {
  final cutoff = calendarDate(end);
  final latest = settlements.isEmpty
      ? null
      : settlements.reduce((a, b) => a.end.isAfter(b.end) ? a : b);
  final eligible =
      entries
          .where(
            (e) =>
                !e.date.isAfter(cutoff) &&
                (latest == null || e.date.isAfter(latest.end)),
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
  final start = latest != null
      ? nextDay(latest.end)
      : (eligible.isEmpty ? cutoff : eligible.first.date);
  return Bill(
    start: start,
    end: cutoff,
    millilitres: eligible.fold(0, (sum, e) => sum + e.millilitres),
    milkDays: eligible.where((e) => e.millilitres > 0).length,
    entryCount: eligible.length,
  );
}
