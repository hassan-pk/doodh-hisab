import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../core/values.dart';
import '../../data/models.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';
import '../backup/diary_files.dart';

/// A saved Hisab. Just after paying, [celebrate] adds petals and the truck
/// drives in; opened from the history it is shown at rest.
Route<void> receiptRoute(
  Settlement settlement, {
  required bool celebrate,
  required DiaryFiles files,
  Future<bool> Function()? onReopen,
}) => PageRouteBuilder<void>(
  pageBuilder: (context, _, _) => ReceiptScreen(
    settlement: settlement,
    celebrate: celebrate,
    files: files,
    onReopen: onReopen,
  ),
  transitionDuration: const Duration(milliseconds: 420),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .08),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  },
);

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({
    super.key,
    required this.settlement,
    required this.celebrate,
    required this.files,
    this.onReopen,
  });
  final Settlement settlement;
  final bool celebrate;
  final DiaryFiles files;

  /// Takes this Hisab back, when it is the newest one.
  final Future<bool> Function()? onReopen;
  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with SingleTickerProviderStateMixin {
  late final show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool started = false, busy = false;

  /// Marks the card, so that it alone can be shared as a picture.
  final card = GlobalKey();

  void _failed(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: BilingualText(message, color: Colors.white, urduSize: 17),
    ),
  );

  Future<void> share() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final boundary =
          card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await widget.files.share(
        'hisab-${dateKey(widget.settlement.end)}.png',
        png!.buffer.asUint8List(),
        'image/png',
      );
    } catch (_) {
      if (mounted) _failed(Words.fileError);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> reopen() async {
    final confirmed = await confirmSheet(
      context,
      title: Words.reopenConfirm,
      summary: Text(
        'The ${money(widget.settlement.amountPaisa)} payment record will be '
        'removed. The milk entries stay and count as unpaid again.',
        textAlign: TextAlign.center,
      ),
      action: Words.reopen,
    );
    if (!confirmed || !mounted) return;
    final done = await widget.onReopen!();
    if (!mounted) return;
    if (!done) return _failed(Words.error);
    Navigator.pop(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (!widget.celebrate || MediaQuery.disableAnimationsOf(context)) {
      show.value = 1;
    } else {
      show.forward();
    }
  }

  @override
  void dispose() {
    show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settlement;
    final pop = CurvedAnimation(
      parent: show,
      curve: const Interval(.05, .35, curve: Curves.easeOutBack),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: TruckColors.teal,
        body: SafeArea(
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.only(bottom: 20),
                children: [
                  const Bunting(),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Rosette(turn: show),
                      Rosette(turn: show),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: ScaleTransition(
                      scale: pop,
                      child: RepaintBoundary(key: card, child: _card(s)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ExcludeSemantics(child: _Drive(show)),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(26, 0, 26, 10),
                    child: PrimaryActionButton(
                      key: const ValueKey('receipt-share'),
                      label: Words.share,
                      icon: Icons.share,
                      onPressed: busy ? null : share,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Pressable(
                      child: FilledButton(
                        key: const ValueKey('receipt-done'),
                        style: FilledButton.styleFrom(
                          backgroundColor: TruckColors.gold,
                          minimumSize: const Size.fromHeight(58),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          Words.done.split('\n').first,
                          textDirection: TextDirection.rtl,
                          style: nastaliq(18, color: TruckColors.teal),
                          semanticsLabel: Words.done,
                        ),
                      ),
                    ),
                  ),
                  if (widget.onReopen != null)
                    TextButton(
                      key: const ValueKey('receipt-reopen'),
                      onPressed: reopen,
                      child: const BilingualText(
                        Words.reopenAsk,
                        centered: true,
                        color: TruckColors.cream,
                        urduSize: 15,
                      ),
                    ),
                ],
              ),
              if (widget.celebrate)
                Positioned(
                  top: 90,
                  left: 40,
                  right: 40,
                  height: 280,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: PetalBurstPainter(
                        CurvedAnimation(
                          parent: show,
                          curve: const Interval(.15, .75),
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

  Widget _card(Settlement s) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: TruckColors.cream,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: TruckColors.gold, width: 5),
    ),
    child: Column(
      children: [
        Text(
          Words.success.split('\n').first.replaceAll(' ✓', ''),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: nastaliq(24, color: TruckColors.teal),
          semanticsLabel: Words.success,
        ),
        Text(
          '${dateLabel(s.start)} – ${dateLabel(s.end)}',
          textAlign: TextAlign.center,
          style: baloo(14, color: TruckColors.teal, weight: 600),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            money(s.amountPaisa),
            key: const ValueKey('receipt-amount'),
            style: baloo(46, color: TruckColors.rose),
          ),
        ),
        Text(
          '${litres(s.millilitres)} × ${money(s.ratePaisa)} / L',
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: baloo(15, color: TruckColors.teal),
        ),
        const SizedBox(height: 6),
        Text(
          'Paid on ${DateFormat('d MMM y').format(s.createdAt)}',
          textAlign: TextAlign.center,
          style: baloo(13, color: TruckColors.teal, weight: 600),
        ),
      ],
    ),
  );
}

/// The truck rolls in from the left along a painted road.
class _Drive extends StatelessWidget {
  const _Drive(this.show);
  final Animation<double> show;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => AnimatedBuilder(
      animation: show,
      builder: (_, _) {
        final t = const Interval(
          .2,
          1,
          curve: Curves.easeOutCubic,
        ).transform(show.value);
        final rest = (box.maxWidth - 230) / 2;
        final left = -240 + (rest + 240) * t;
        return SizedBox(
          height: 122,
          child: Stack(
            children: [
              Positioned(
                left: left,
                bottom: 6,
                child: SizedBox(
                  width: 230,
                  height: 112,
                  child: Stack(
                    children: [
                      // One turn of a wheel covers about 107 pixels.
                      Positioned.fill(
                        child: CustomPaint(painter: _TruckPainter(left / 17)),
                      ),
                      Positioned(
                        left: 24,
                        top: 30,
                        width: 114,
                        height: 28,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: TruckColors.cream,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FittedBox(
                            child: Text(
                              'PAID · ادا',
                              textScaler: TextScaler.noScaling,
                              style: baloo(17, color: TruckColors.rose),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Row(
                  children: [
                    for (var i = 0; i < box.maxWidth ~/ 40 + 1; i++)
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: 14),
                          child: ColoredBox(
                            color: TruckColors.gold,
                            child: SizedBox(height: 6),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _TruckPainter extends CustomPainter {
  _TruckPainter(this.wheelAngle);
  final double wheelAngle;

  @override
  void paint(Canvas canvas, Size size) {
    Paint fill(Color color) => Paint()..color = color;
    canvas
      ..drawPath(
        Path()
          ..moveTo(8, 22)
          ..quadraticBezierTo(81, -10, 154, 22)
          ..close(),
        fill(TruckColors.gold),
      )
      ..drawRect(const Rect.fromLTRB(8, 22, 154, 84), fill(TruckColors.pink))
      ..drawPath(
        Path()
          ..moveTo(158, 40)
          ..lineTo(198, 40)
          ..lineTo(222, 66)
          ..lineTo(222, 84)
          ..lineTo(158, 84)
          ..close(),
        fill(TruckColors.aqua),
      )
      ..drawPath(
        Path()
          ..moveTo(168, 48)
          ..lineTo(194, 48)
          ..lineTo(208, 65)
          ..lineTo(168, 65)
          ..close(),
        fill(TruckColors.cream),
      );
    for (var i = 0; i < 6; i++) {
      final x = 14.0 + i * 24;
      canvas.drawPath(
        Path()
          ..moveTo(x, 74)
          ..lineTo(x + 10, 62)
          ..lineTo(x + 20, 74)
          ..close(),
        fill(TruckColors.gold),
      );
    }
    for (final x in [42.0, 120.0, 192.0]) {
      final centre = Offset(x, 92);
      canvas
        ..drawCircle(centre, 19, fill(TruckColors.cream))
        ..drawCircle(centre, 14, fill(TruckColors.teal));
      for (var spoke = 0; spoke < 4; spoke++) {
        final angle = wheelAngle + spoke * math.pi / 2;
        canvas.drawLine(
          centre,
          centre + Offset(math.cos(angle), math.sin(angle)) * 13,
          Paint()
            ..color = TruckColors.gold
            ..strokeWidth = 3,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TruckPainter old) => old.wheelAngle != wheelAngle;
}
