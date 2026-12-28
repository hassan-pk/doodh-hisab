import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../app/diary_controller.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/quantity_sheet.dart';
import '../../shared/truck_art.dart';
import 'quantity_dial.dart';

/// What to put back if the latest save was a mistake.
typedef _Undo = ({int id, int? previous, int saved, bool allowClosed});

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.diary,
    required this.today,
    required this.onAbout,
    required this.onRecord,
    required this.onHisab,
  });
  final DiaryController diary;
  final DateTime today;
  final VoidCallback onAbout, onRecord, onHisab;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  DiaryController get diary => widget.diary;
  DateTime get today => widget.today;

  /// Runs once for each save made here: stamp, petals and turning flowers.
  late final celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    value: 1,
  );

  /// Gentle one-time entrance when the screen first appears.
  late final entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// Counts down the time the undo button stays. It is a timer rather than
  /// decoration, so reduced motion does not shorten it.
  late final undoTime = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
    animationBehavior: AnimationBehavior.preserve,
  );
  _Undo? undo;
  int saves = 0;
  bool started = false;

  @override
  void initState() {
    super.initState();
    undoTime.addStatusListener((status) {
      // Screen-reader users get as long as they need.
      if (status == AnimationStatus.completed &&
          mounted &&
          !MediaQuery.accessibleNavigationOf(context)) {
        setState(() => undo = null);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      entrance.value = 1;
    } else {
      entrance.forward();
    }
  }

  @override
  void dispose() {
    celebrate.dispose();
    entrance.dispose();
    undoTime.dispose();
    super.dispose();
  }

  void showError() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: BilingualText(Words.error, color: Colors.white, urduSize: 17),
    ),
  );

  Future<void> record(int ml) async {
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
      if (!allowed || !mounted) return;
    }
    final previous = diary.entry(today)?.millilitres;
    final saved = await diary.save(today, ml, allowClosed: allowed);
    if (!mounted) return;
    if (!saved) {
      showError();
      return;
    }
    setState(() {
      saves++;
      undo = (id: saves, previous: previous, saved: ml, allowClosed: allowed);
    });
    undoTime.forward(from: 0);
    if (MediaQuery.disableAnimationsOf(context)) {
      celebrate.value = 1;
    } else {
      celebrate.forward(from: 0);
    }
    await HapticFeedback.lightImpact();
  }

  Future<void> revert(_Undo last) async {
    undoTime.stop();
    setState(() => undo = null);
    final done = await diary.restore(
      today,
      last.previous,
      allowClosed: last.allowClosed,
    );
    if (!done && mounted) showError();
  }

  Future<void> custom() async {
    final ml = await chooseQuantity(
      context,
      initial: diary.entry(today)?.millilitres ?? 1000,
    );
    if (ml != null && mounted) await record(ml);
  }

  Widget _rise(int step, Widget child) {
    final curve = CurvedAnimation(
      parent: entrance,
      curve: Interval(step * .12, .64 + step * .12, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = diary.entry(today)?.millilitres;
    final bill = diary.bill(today);
    final missed = diary.missedDays(today).length;
    final rate = diary.defaultRate;
    final busy = diary.busy;
    // A save made elsewhere shows no undo here.
    final canUndo = undo != null && undo!.saved == entry ? undo : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: TruckColors.teal,
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, box) {
              final dial = math.max(
                190.0,
                math.min(box.maxWidth - 72, box.maxHeight * .39),
              );
              return Stack(
                children: [
                  ListView(
                    key: PageStorageKey('today-${dateKey(today)}'),
                    padding: const EdgeInsets.only(bottom: 16),
                    children: [
                      const Bunting(),
                      _header(),
                      Center(child: _rise(0, _dial(entry, dial, busy))),
                      const SizedBox(height: 8),
                      _rise(
                        1,
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Column(
                            children: [
                              _quantities(entry, busy),
                              const SizedBox(height: 4),
                              _adjust(entry, busy),
                            ],
                          ),
                        ),
                      ),
                      _rise(
                        2,
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                          child: Column(
                            children: [
                              _sinceHisab(bill.millilitres, rate),
                              if (missed > 0) ...[
                                const SizedBox(height: 10),
                                _missed(missed),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 10,
                    child: AnimatedSwitcher(
                      duration: motionDuration(context, 320),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, animation) => SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 1.6),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                      child: canUndo == null
                          ? const SizedBox.shrink()
                          : _undoBar(canUndo),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
    child: Row(
      children: [
        Rosette(turn: celebrate),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Words.appTitle.split('\n').first,
                  textDirection: TextDirection.rtl,
                  style: nastaliq(26, color: TruckColors.gold),
                ),
              ),
              Text(
                DateFormat('EEE · d MMMM').format(today),
                textAlign: TextAlign.center,
                style: baloo(14, weight: 600),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          child: Tooltip(
            message: Words.aboutTooltip,
            child: InkResponse(
              onTap: widget.onAbout,
              radius: 28,
              child: Rosette(turn: celebrate),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dial(int? entry, double size, bool busy) => Stack(
    alignment: Alignment.center,
    clipBehavior: Clip.none,
    children: [
      QuantityDial(ml: entry, size: size, onSelected: busy ? null : record),
      if (entry != null)
        Positioned(
          bottom: size * .1,
          child: IgnorePointer(child: _stamp()),
        ),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(painter: PetalBurstPainter(celebrate)),
        ),
      ),
    ],
  );

  /// Slams down when a save happens, then rests.
  Widget _stamp() => AnimatedBuilder(
    animation: celebrate,
    builder: (_, child) {
      final t = const Interval(
        0,
        .45,
        curve: Curves.easeOutBack,
      ).transform(celebrate.value);
      return Opacity(
        opacity: (celebrate.value * 5).clamp(0, 1),
        child: Transform.rotate(
          angle: -.17,
          child: Transform.scale(scale: 2.4 - 1.4 * t, child: child),
        ),
      );
    },
    child: Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: TruckColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TruckColors.rose, width: 2),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: TruckColors.rose, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Text(
              Words.stored,
              textDirection: TextDirection.rtl,
              style: nastaliq(17, color: TruckColors.rose),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.check, size: 18, color: TruckColors.rose),
          ],
        ),
      ),
    ),
  );

  Widget _quantities(int? entry, bool busy) => Row(
    textDirection: TextDirection.ltr,
    children: [
      for (final ml in const [500, 1000, 1500, 2000])
        Expanded(
          child: QuantityButton(
            ml: ml,
            selected: entry == ml,
            onTap: busy ? null : () => record(ml),
          ),
        ),
    ],
  );

  Widget _adjust(int? entry, bool busy) {
    final other = entry != null && ![0, 500, 1000, 1500, 2000].contains(entry);
    return Row(
      textDirection: TextDirection.ltr,
      children: [
        _AdjustButton(
          key: const ValueKey('less-milk'),
          width: 60,
          border: TruckColors.aqua,
          tooltip: Words.lessMilk,
          onTap: busy || entry == null || entry == 0
              ? null
              : () => record(entry - 250),
          child: Text('−¼', style: baloo(21)),
        ),
        Expanded(
          child: _AdjustButton(
            key: const ValueKey('no-milk'),
            border: TruckColors.pink,
            fill: entry == 0 ? TruckColors.pink : null,
            onTap: busy ? null : () => record(0),
            child: _urduLabel(Words.noMilk),
          ),
        ),
        Expanded(
          child: _AdjustButton(
            key: const ValueKey('other-quantity'),
            border: TruckColors.gold,
            fill: other ? TruckColors.gold : null,
            onTap: busy ? null : custom,
            child: _urduLabel(
              Words.other,
              color: other ? TruckColors.teal : TruckColors.cream,
            ),
          ),
        ),
        _AdjustButton(
          key: const ValueKey('more-milk'),
          width: 60,
          border: TruckColors.aqua,
          tooltip: Words.moreMilk,
          onTap: busy || (entry ?? 0) >= 100000
              ? null
              : () => record((entry ?? 0) + 250),
          child: Text('+¼', style: baloo(21)),
        ),
      ],
    );
  }

  /// Urdu on the face of the button, both languages for screen readers.
  Widget _urduLabel(String label, {Color color = TruckColors.cream}) =>
      Semantics(
        label: label,
        child: ExcludeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label.split('\n').first,
              textDirection: TextDirection.rtl,
              style: nastaliq(16, color: color),
            ),
          ),
        ),
      );

  Widget _sinceHisab(int ml, int? rate) => Pressable(
    child: Material(
      color: TruckColors.deep,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: TruckColors.gold, width: 2),
      ),
      child: InkWell(
        key: const ValueKey('since-hisab'),
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onHisab,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Words.since.split('\n').last, style: baloo(14)),
                    Text(
                      Words.since.split('\n').first,
                      textDirection: TextDirection.rtl,
                      style: nastaliq(13, color: const Color(0xFF9FD9D0)),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (rate != null)
                      RollingNumber(
                        money(payable(ml, rate)),
                        style: baloo(26, color: TruckColors.gold),
                      ),
                    RollingNumber(
                      litres(ml),
                      style: rate == null
                          ? baloo(26, color: TruckColors.gold)
                          : baloo(14, color: const Color(0xFF9FD9D0)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _missed(int days) => Pressable(
    child: Material(
      color: TruckColors.gold,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('missed-days'),
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onRecord,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Center(
            child: Text(
              days == 1
                  ? '1 day not recorded  →'
                  : '$days days not recorded  →',
              textAlign: TextAlign.center,
              style: baloo(15, color: TruckColors.teal),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _undoBar(_Undo last) => Material(
    key: ValueKey(last.id),
    color: TruckColors.cream,
    elevation: 10,
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 22,
            child: AnimatedBuilder(
              animation: undoTime,
              builder: (_, _) => CircularProgressIndicator(
                value: 1 - undoTime.value,
                strokeWidth: 3,
                color: TruckColors.pink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${litres(last.saved, fractions: true)} saved',
              style: baloo(16, color: TruckColors.teal),
            ),
          ),
          FilledButton(
            key: const ValueKey('undo'),
            style: FilledButton.styleFrom(
              backgroundColor: TruckColors.pink,
              minimumSize: const Size(64, 48),
            ),
            onPressed: diary.busy ? null : () => revert(last),
            child: Text('Undo', style: baloo(16, color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

/// One tap records this quantity.
class QuantityButton extends StatelessWidget {
  const QuantityButton({
    super.key,
    required this.ml,
    required this.selected,
    required this.onTap,
  });
  final int ml;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(4),
    child: Pressable(
      enabled: onTap != null,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${Words.recordQuantity} ${litres(ml)}',
        child: AnimatedContainer(
          duration: motionDuration(context),
          decoration: BoxDecoration(
            color: selected ? TruckColors.gold : TruckColors.teal,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: TruckColors.gold, width: 3),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 58),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ExcludeSemantics(
                      child: Text(
                        litres(ml, fractions: true),
                        textDirection: TextDirection.ltr,
                        style: baloo(
                          23,
                          color: selected
                              ? TruckColors.teal
                              : TruckColors.cream,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AdjustButton extends StatelessWidget {
  const _AdjustButton({
    super.key,
    required this.child,
    required this.border,
    required this.onTap,
    this.fill,
    this.width,
    this.tooltip,
  });
  final Widget child;
  final Color border;
  final Color? fill;
  final double? width;
  final String? tooltip;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    Widget button = Pressable(
      enabled: onTap != null,
      child: Material(
        color: fill ?? TruckColors.teal,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border, width: 3),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: 58,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
    if (tooltip != null) button = Tooltip(message: tooltip, child: button);
    return Padding(padding: const EdgeInsets.all(4), child: button);
  }
}
