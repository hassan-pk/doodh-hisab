import 'package:flutter/material.dart';
import '../../core/values.dart';
import '../../shared/quantity_sheet.dart';
import '../../shared/truck_art.dart';

/// One-tap quantities for a chosen day, with the number pad for anything else.
/// Returns millilitres, or null when dismissed.
Future<int?> chooseDayQuantity(
  BuildContext context, {
  required DateTime day,
  required int? current,
}) async {
  const other = -1;
  final choice = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TruckColors.cream,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              dayLabel(day).split('\n').first,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: nastaliq(20, color: TruckColors.teal),
            ),
            Text(
              '${dayLabel(day).split('\n').last} · '
              '${current == null ? 'Not recorded' : litres(current, fractions: true)}',
              textAlign: TextAlign.center,
              style: baloo(15, color: TruckColors.teal, weight: 600),
            ),
            const SizedBox(height: 8),
            for (final row in const [
              [0, 500, 750, 1000],
              [1500, 2000, 2500, 3000],
            ])
              Row(
                textDirection: TextDirection.ltr,
                children: [
                  for (final ml in row)
                    Expanded(
                      child: _Choice(ml: ml, selected: ml == current),
                    ),
                ],
              ),
            const SizedBox(height: 8),
            FilledButton(
              key: const ValueKey('day-other'),
              style: FilledButton.styleFrom(
                backgroundColor: TruckColors.teal,
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () => Navigator.pop(context, other),
              child: Text(
                Words.other.split('\n').first,
                textDirection: TextDirection.rtl,
                style: nastaliq(18, color: TruckColors.gold),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (choice != other) return choice;
  if (!context.mounted) return null;
  return chooseQuantity(context, initial: current ?? 1000);
}

class _Choice extends StatelessWidget {
  const _Choice({required this.ml, required this.selected});
  final int ml;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: Pressable(
      child: Material(
        color: selected ? TruckColors.gold : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: TruckColors.gold, width: 3),
        ),
        child: InkWell(
          key: ValueKey('day-$ml'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.pop(context, ml),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ml == 0 ? '0 L' : litres(ml, fractions: true),
                  textDirection: TextDirection.ltr,
                  style: baloo(22, color: TruckColors.teal),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
