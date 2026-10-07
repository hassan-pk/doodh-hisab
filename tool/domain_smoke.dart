import 'dart:io';
import 'package:doodh_hisab/core/calculations.dart';
import 'package:doodh_hisab/data/models.dart';

void check(bool ok, String name) {
  if (!ok) throw StateError(name);
  stdout.writeln('PASS: $name');
}

void main() {
  final today = DateTime(2026, 10, 7);
  final entries = [
    MilkEntry(date: DateTime(2026, 9, 18), millilitres: 1000),
    MilkEntry(date: DateTime(2026, 9, 19), millilitres: 750),
    MilkEntry(date: today, millilitres: 250),
  ];
  final s = Settlement(
    id: 1,
    start: DateTime(2026, 9, 1),
    end: DateTime(2026, 9, 18),
    millilitres: 18500,
    ratePaisa: 20000,
    amountPaisa: 370000,
    createdAt: today,
  );
  final b = calculateBill(entries, [s], today);
  check(dateKey(b.start) == '2026-09-19', 'next period starts after closing');
  check(b.millilitres == 1000, 'closed milk excluded from total');
  check(b.milkDays == 2, 'milk days count');
  check(b.amount(20000) == 20000, 'integer rate calculation');
  check(payable(250, 19050) == 4763, 'quarter litres and paisa rounding');
  check(
    parseRate('200.25') == 20025 && parseRate('1.234') == null,
    'decimal price parsing',
  );
  check(
    dateKey(nextDay(DateTime(2026, 12, 31))) == '2027-01-01',
    'calendar year rollover',
  );
  check(
    calculateBill(entries, [], today).start == DateTime(2026, 9, 18),
    'first period starts earliest entry',
  );
  check(
    calculateBill(entries, [s], DateTime(2026, 9, 19)).millilitres == 750,
    'selected closing date excludes future milk',
  );
  check(
    calculateBill(
          [MilkEntry(date: today, millilitres: 0)],
          [],
          today,
        ).entryCount ==
        1,
    'no milk differs from unrecorded',
  );
}
