import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/diary_controller.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';
import '../../shared/undo_bar.dart';
import 'day_sheet.dart';
import 'month_calendar.dart';

/// What to put back if the latest change was a mistake. A null value in
/// [previous] means the day had nothing recorded.
typedef _Undo = ({
  int id,
  Map<DateTime, int?> previous,
  int saved,
  bool allowClosed,
});

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.diary, required this.today});
  final DiaryController diary;
  final DateTime today;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with TickerProviderStateMixin {
  DiaryController get diary => widget.diary;
  late DateTime month = DateTime(widget.today.year, widget.today.month);

  /// Days flip in when the calendar first appears and on each new month.
  late final entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// The flowers turn once for each change saved here.
  late final celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    value: 1,
  );
  _Undo? undo;
  int changes = 0;
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    _play(entrance);
  }

  @override
  void dispose() {
    entrance.dispose();
    celebrate.dispose();
    super.dispose();
  }

  void _play(AnimationController controller) {
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
    } else {
      controller.forward(from: 0);
    }
  }

  void _show(int offset) {
    setState(() => month = DateTime(month.year, month.month + offset));
    _play(entrance);
  }

  void _showError() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: BilingualText(Words.error, color: Colors.white, urduSize: 17),
    ),
  );

  void _offerUndo(Map<DateTime, int?> previous, int saved, bool allowClosed) {
    setState(() {
      undo = (
        id: ++changes,
        previous: previous,
        saved: saved,
        allowClosed: allowClosed,
      );
    });
    _play(celebrate);
    HapticFeedback.lightImpact();
  }

  Future<void> edit(DateTime day) async {
    var allowClosed = false;
    if (diary.isClosed(day)) {
      allowClosed = await confirmSheet(
        context,
        title: Words.closed,
        summary: const BilingualText(
          Words.closedWarning,
          centered: true,
          urduSize: 18,
        ),
        action: Words.editAnyway,
      );
      if (!allowClosed || !mounted) return;
    }
    final previous = diary.entry(day)?.millilitres;
    final ml = await chooseDayQuantity(context, day: day, current: previous);
    if (ml == null || !mounted) return;
    final saved = await diary.save(day, ml, allowClosed: allowClosed);
    if (!mounted) return;
    if (!saved) return _showError();
    _offerUndo({day: previous}, ml, allowClosed);
  }

  Future<void> fill(List<DateTime> days) async {
    final added = await diary.fill(days, 1000);
    if (!mounted) return;
    if (added == null) return _showError();
    if (added.isEmpty) return;
    _offerUndo({for (final day in added) day: null}, 1000, false);
  }

  Future<void> revert(_Undo last) async {
    setState(() => undo = null);
    final done = await diary.revert(
      last.previous,
      allowClosed: last.allowClosed,
    );
    if (!done && mounted) _showError();
  }

  @override
  Widget build(BuildContext context) {
    final entries = [
      for (final e in diary.entries)
        if (e.date.year == month.year && e.date.month == month.month) e,
    ];
    final total = entries.fold<int>(0, (sum, e) => sum + e.millilitres);
    final milkDays = entries.where((e) => e.millilitres > 0).length;
    final missed = [
      for (final day in diary.missedDays(widget.today))
        if (day.year == month.year && day.month == month.month) day,
    ];
    final missedKeys = missed.map(dateKey).toSet();
    final current = month.isAtSameMomentAs(
      DateTime(widget.today.year, widget.today.month),
    );
    // A day changed again elsewhere shows no undo here.
    final last = undo;
    final canUndo =
        last != null &&
            last.previous.keys.every(
              (day) => diary.entry(day)?.millilitres == last.saved,
            )
        ? last
        : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: TruckColors.teal,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              ListView(
                key: PageStorageKey('record-${dateKey(month)}'),
                padding: const EdgeInsets.only(bottom: 84),
                children: [
                  const Bunting(),
                  _header(current),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        _totals(total, milkDays, missed.length),
                        const SizedBox(height: 10),
                        MonthCalendar(
                          month: month,
                          today: widget.today,
                          entrance: entrance,
                          onDay: diary.busy ? null : edit,
                          info: (day) => (
                            ml: diary.entry(day)?.millilitres,
                            missed: missedKeys.contains(dateKey(day)),
                            paid: diary.isClosed(day),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (missed.isNotEmpty)
                          _fillButton(missed)
                        else
                          Text(
                            diary.entries.isEmpty
                                ? 'Tap a day to record milk'
                                : 'Tap a day to change it',
                            textAlign: TextAlign.center,
                            style: baloo(14, weight: 600),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 10,
                child: UndoSlot(
                  duration: motionDuration(context, 320),
                  child: canUndo == null ? null : _undoBar(canUndo),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(bool current) {
    final [urdu, english] = monthLabel(month).split('\n');
    Widget arrow(String tooltip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          iconSize: 30,
          style: IconButton.styleFrom(
            foregroundColor: TruckColors.gold,
            disabledForegroundColor: const Color(0x55FFC93C),
            side: const BorderSide(color: TruckColors.gold, width: 2),
          ),
          icon: Icon(icon),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Row(
        textDirection: TextDirection.ltr,
        children: [
          arrow(Words.previousMonth, Icons.chevron_left, () => _show(-1)),
          Expanded(
            child: Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Rosette(turn: celebrate, size: 34),
                const SizedBox(width: 6),
                Flexible(
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          urdu,
                          textDirection: TextDirection.rtl,
                          style: nastaliq(21, color: TruckColors.gold),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(english, style: baloo(14, weight: 600)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Rosette(turn: celebrate, size: 34),
              ],
            ),
          ),
          arrow(
            Words.nextMonth,
            Icons.chevron_right,
            current ? null : () => _show(1),
          ),
        ],
      ),
    );
  }

  Widget _totals(int total, int milkDays, int missed) {
    Widget tile(String value, String label, Color color) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          label: '$value $label',
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RollingNumber(
                    value,
                    style: baloo(23, color: TruckColors.teal),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: baloo(12, color: TruckColors.teal)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Row(
      textDirection: TextDirection.ltr,
      children: [
        tile(litres(total), 'Total milk', TruckColors.aqua),
        tile('$milkDays', 'Milk days', TruckColors.cream),
        tile('$missed', 'Missed', TruckColors.gold),
      ],
    );
  }

  Widget _fillButton(List<DateTime> missed) {
    final text = missed.length == 1
        ? 'Fill 1 missed day with 1 L'
        : 'Fill ${missed.length} missed days with 1 L';
    return Pressable(
      enabled: !diary.busy,
      child: FilledButton(
        key: const ValueKey('fill-missed'),
        style: FilledButton.styleFrom(
          backgroundColor: TruckColors.pink,
          minimumSize: const Size.fromHeight(58),
          side: const BorderSide(color: TruckColors.cream, width: 3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        onPressed: diary.busy ? null : () => fill(missed),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: baloo(17, color: Colors.white),
        ),
      ),
    );
  }

  Widget _undoBar(_Undo last) {
    final quantity = litres(last.saved, fractions: true);
    return UndoBar(
      key: ValueKey(last.id),
      // Filling many days at once deserves longer to reconsider.
      duration: Duration(seconds: last.previous.length > 1 ? 8 : 4),
      message: last.previous.length > 1
          ? '${last.previous.length} days filled with $quantity'
          : '${dayLabel(last.previous.keys.single).split('\n').last}: '
                '${last.saved == 0 ? '0 L' : quantity} saved',
      onUndo: diary.busy ? null : () => revert(last),
      onExpired: () {
        if (mounted && undo?.id == last.id) setState(() => undo = null);
      },
    );
  }
}
