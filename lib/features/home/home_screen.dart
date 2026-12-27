import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../app/diary_controller.dart';
import '../../app/theme.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/quantity_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.diary, required this.today});
  final DiaryController diary;
  final DateTime today;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DiaryController get diary => widget.diary;
  DateTime get today => widget.today;

  // Saves made on this screen; only these are celebrated.
  int saves = 0;
  int? savedHere;

  Future<void> record(BuildContext context, int ml) async {
    var allowed = false;
    if (diary.isClosed(today)) {
      allowed = await confirmSheet(
        context,
        title: Words.closed,
        summary: const BilingualText(
          Words.closedWarning,
          centered: true,
          urduSize: 18,
        ),
        action: Words.editAnyway,
      );
      if (!allowed || !context.mounted) return;
    }
    final saved = await diary.save(today, ml, allowClosed: allowed);
    if (saved) {
      if (mounted) {
        setState(() {
          saves++;
          savedHere = ml;
        });
      }
      await HapticFeedback.lightImpact();
    }
    if (!saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: BilingualText(
            Words.error,
            color: Colors.white,
            urduSize: 17,
          ),
        ),
      );
    }
  }

  Future<void> custom(BuildContext context) async {
    final ml = await chooseQuantity(
      context,
      initial: diary.entry(today)?.millilitres ?? 1000,
    );
    if (ml != null && context.mounted) await record(context, ml);
  }

  /// A null quantity builds the invisible placeholder that reserves the height.
  Widget savedCard(BuildContext context, int? ml) {
    final celebrate = ml != null && ml == savedHere;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DairyColors.sage,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SuccessBurst(
                key: ValueKey(celebrate ? saves : 0),
                play: celebrate,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BilingualText(
                      Words.saved,
                      urduSize: 15,
                      englishSize: 11,
                    ),
                    Text(
                      litres(ml ?? 1750, fractions: true),
                      key: ml == null ? null : const ValueKey('saved-quantity'),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: diary.busy ? null : () => custom(context),
            child: const BilingualText(
              Words.change,
              urduSize: 17,
              englishSize: 12,
              centered: true,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = diary.entry(today);
    final bill = diary.bill(today);
    return ListView(
      key: PageStorageKey('today-${dateKey(today)}'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BilingualText(
                    Words.heading,
                    urduSize: 27,
                    englishSize: 14,
                    bold: true,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('EEE, d MMM').format(today),
                    style: const TextStyle(
                      fontSize: 13,
                      color: DairyColors.green,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const SizedBox(width: 100, child: MilkIllustration(height: 78)),
          ],
        ),
        const SizedBox(height: 18),
        // Both states share one height, so the cards below never move.
        AnimatedSwitcher(
          duration: motionDuration(context),
          child: entry == null
              ? Stack(
                  key: const ValueKey('empty'),
                  children: [
                    Visibility(
                      visible: false,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: savedCard(context, null),
                    ),
                    const Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: BilingualText(
                            Words.tap,
                            urduSize: 20,
                            englishSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : KeyedSubtree(
                  key: ValueKey(entry.millilitres),
                  child: savedCard(context, entry.millilitres),
                ),
        ),
        const SizedBox(height: 12),
        for (final row in [
          [500, 1000],
          [1500, 2000],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final ml in row)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: ml == row.first ? 6 : 0,
                        left: ml == row.last ? 6 : 0,
                      ),
                      child: MilkQuantityCard(
                        ml: ml,
                        selected: entry?.millilitres == ml,
                        pour: entry?.millilitres == ml && savedHere == ml
                            ? saves
                            : 0,
                        onTap: diary.busy ? null : () => record(context, ml),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: diary.busy ? null : () => custom(context),
                icon: const Icon(Icons.add, size: 20),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: BilingualText(
                    Words.other,
                    centered: true,
                    urduSize: 17,
                    englishSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextButton(
                onPressed: diary.busy ? null : () => record(context, 0),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: BilingualText(
                    Words.noMilk,
                    centered: true,
                    urduSize: 16,
                    englishSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              const BilingualText(Words.since, urduSize: 17, englishSize: 12),
              AnimatedValue(
                litres(bill.millilitres),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
