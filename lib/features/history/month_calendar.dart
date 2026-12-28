import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/values.dart';
import '../../shared/truck_art.dart';

const _empty = Color(0xFF3A5C62);

/// What one day of the calendar shows.
typedef DayInfo = ({int? ml, bool missed, bool paid});

/// Fill colour by quantity, so the month reads at a glance.
Color dayColor(DayInfo day) => switch (day.ml) {
  null => day.missed ? TruckColors.gold : Colors.transparent,
  0 => _empty,
  <= 1000 => TruckColors.aqua,
  < 2000 => TruckColors.orange,
  _ => TruckColors.pink,
};

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.info,
    required this.entrance,
    required this.onDay,
  });
  final DateTime month, today;
  final DayInfo Function(DateTime) info;

  /// Runs from 0 to 1 while the days flip into place.
  final Animation<double> entrance;
  final ValueChanged<DateTime>? onDay;

  @override
  Widget build(BuildContext context) {
    final last = DateTime(month.year, month.month + 1, 0).day;
    final lead = DateTime(month.year, month.month).weekday - 1;
    final cells = lead + last;
    final height =
        50 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: TruckColors.deep,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: TruckColors.pink, width: 2),
        ),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final name in const [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ])
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          style: baloo(12, color: TruckColors.gold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (var start = 0; start < cells; start += 7)
              Row(
                children: [
                  for (var i = start; i < start + 7; i++)
                    Expanded(
                      child: SizedBox(
                        height: height,
                        child: i < lead || i >= cells
                            ? null
                            : _day(i - lead + 1),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(int number) {
    final day = DateTime(month.year, month.month, number);
    final future = day.isAfter(today);
    final data = future ? (ml: null, missed: false, paid: false) : info(day);
    final isToday = dateKey(day) == dateKey(today);
    final color = dayColor(data);
    final ink = data.ml == null && !data.missed || data.ml == 0
        ? TruckColors.cream
        : TruckColors.teal;
    final quantity = data.ml == null
        ? (future ? '' : '+')
        : data.ml == 0
        ? '0'
        : litres(data.ml!, fractions: true).replaceAll(' L', '');
    final tap = future || onDay == null ? null : () => onDay!(day);
    final cell = Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isToday
              ? const BorderSide(color: Colors.white, width: 2.5)
              : BorderSide.none,
        ),
        child: InkWell(
          key: ValueKey('day-cell-${dateKey(day)}'),
          borderRadius: BorderRadius.circular(12),
          onTap: tap,
          child: Stack(
            children: [
              if (data.paid)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(Icons.lock, size: 9, color: ink),
                ),
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$number',
                          style: baloo(
                            11,
                            color: future ? const Color(0xFF7FA3A8) : ink,
                            weight: 600,
                            height: 1,
                          ),
                        ),
                        if (!future)
                          Text(
                            quantity,
                            style: baloo(17, color: ink, height: 1.15),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final status = data.ml != null
        ? litres(data.ml!)
        : future
        ? ''
        : Words.unrecorded;
    // Cells flip in one after another.
    final begin = (number - 1) / 31 * .6;
    final flip = Interval(begin, begin + .4, curve: Curves.easeOutBack);
    return Semantics(
      button: tap != null,
      label: '${dayLabel(day)} $status ${data.paid ? Words.closed : ''}',
      onTap: tap,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: entrance,
        builder: (_, child) {
          final t = flip.transform(entrance.value);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .002)
              ..rotateX((1 - t) * math.pi / 2),
            child: child,
          );
        },
        child: cell,
      ),
    );
  }
}
