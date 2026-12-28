import 'package:flutter/material.dart';
import '../core/values.dart';
import 'components.dart';
import 'truck_art.dart';

class DairyNavigation extends StatelessWidget {
  const DairyNavigation({
    super.key,
    required this.selected,
    required this.onChanged,
  });
  final int selected;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Material(
    color: TruckColors.teal,
    child: SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: TruckColors.deep,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: TruckColors.gold, width: 2),
        ),
        child: Stack(
          children: [
            // The painted marker springs across to the chosen tab.
            Positioned.fill(
              child: AnimatedAlign(
                duration: motionDuration(context, 500),
                curve: Curves.easeOutBack,
                alignment: Alignment(selected - 1.0, 0),
                child: const FractionallySizedBox(
                  widthFactor: 1 / 3,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: TruckColors.gold,
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              textDirection: TextDirection.ltr,
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: _tab([Words.today, Words.record, Words.hisab][i], i),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _tab(String label, int index) {
    final [urdu, english] = label.split('\n');
    final color = selected == index ? TruckColors.teal : TruckColors.cream;
    return Semantics(
      selected: selected == index,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => onChanged(index),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('nav-$index'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => onChanged(index),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  urdu,
                  textDirection: TextDirection.rtl,
                  style: nastaliq(14, color: color),
                ),
                Text(english, style: baloo(12, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
