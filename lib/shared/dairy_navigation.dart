import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../core/values.dart';
import 'components.dart';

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
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  button: true,
                  label: [Words.today, Words.record, Words.hisab][i],
                  child: InkWell(
                    key: ValueKey('nav-$i'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onChanged(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: motionDuration(context),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selected == i
                                  ? DairyColors.sage
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              [
                                Icons.wb_sunny_outlined,
                                Icons.calendar_month_outlined,
                                Icons.account_balance_wallet_outlined,
                              ][i],
                              size: 24,
                              color: DairyColors.green,
                            ),
                          ),
                          const SizedBox(height: 3),
                          BilingualText(
                            [Words.today, Words.record, Words.hisab][i],
                            centered: true,
                            urduSize: 16,
                            englishSize: 11,
                            bold: selected == i,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
