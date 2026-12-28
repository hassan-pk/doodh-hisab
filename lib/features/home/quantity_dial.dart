import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';

const _fullDial = 3000;

/// Today's quantity on a painted wheel. Turning the gold knob picks a quantity
/// up to three litres and saves it on release.
class QuantityDial extends StatefulWidget {
  const QuantityDial({
    super.key,
    required this.ml,
    required this.size,
    required this.onSelected,
  });

  /// Null while nothing is recorded.
  final int? ml;
  final double size;
  final ValueChanged<int>? onSelected;
  @override
  State<QuantityDial> createState() => _QuantityDialState();
}

class _QuantityDialState extends State<QuantityDial> {
  int? preview;

  int _quantityAt(Offset local) {
    final centre = Offset(widget.size / 2, widget.size / 2);
    final offset = local - centre;
    var angle = math.atan2(offset.dx, -offset.dy);
    if (angle < 0) angle += 2 * math.pi;
    var value = (angle / (2 * math.pi) * (_fullDial / 250)).round() * 250;
    // Do not jump between empty and full when the finger crosses the top.
    final last = preview;
    if (last != null && last > 2250 && value < 750) value = _fullDial;
    if (last != null && last < 750 && value > 2250) value = 0;
    return value;
  }

  void _move(Offset local) {
    final value = _quantityAt(local);
    if (value == preview) return;
    HapticFeedback.selectionClick();
    setState(() => preview = value);
  }

  int get _resting => math.min(widget.ml ?? 0, _fullDial);

  Offset get _knob {
    final turn = _resting / _fullDial * 2 * math.pi;
    final centre = Offset(widget.size / 2, widget.size / 2);
    return centre +
        Offset(math.sin(turn), -math.cos(turn)) * (widget.size * 148 / 340);
  }

  void _finish() {
    final value = preview;
    setState(() => preview = null);
    // Touching the knob without turning it records nothing.
    if (value != null && value != _resting) widget.onSelected?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final shown = preview ?? widget.ml;
    final number = shown == null
        ? '—'
        : litres(shown, fractions: true).replaceAll(' L', '');
    return Semantics(
      label: Words.heading,
      value: shown == null ? Words.unrecorded : litres(shown),
      child: RawGestureDetector(
        key: const ValueKey('quantity-dial'),
        gestures: {
          if (widget.onSelected != null)
            _KnobRecognizer:
                GestureRecognizerFactoryWithHandlers<_KnobRecognizer>(
                  () => _KnobRecognizer(_knob),
                  (recognizer) => recognizer
                    ..knob = _knob
                    ..onDown = ((_) => setState(() => preview = _resting))
                    ..onUpdate = ((d) => _move(d.localPosition))
                    ..onEnd = ((_) => _finish())
                    ..onCancel = (() => setState(() => preview = null)),
                ),
        },
        child: SizedBox.square(
          dimension: widget.size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: math.min(shown ?? 0, _fullDial).toDouble()),
            duration: motionDuration(context, 450),
            curve: Curves.easeOutBack,
            builder: (_, value, child) => CustomPaint(
              painter: _DialPainter(value / _fullDial),
              child: child,
            ),
            child: Center(
              child: SizedBox(
                width: widget.size * .6,
                height: widget.size * .6,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          number,
                          key: const ValueKey('saved-quantity'),
                          textDirection: TextDirection.ltr,
                          style: baloo(
                            widget.size * .26,
                            color: TruckColors.teal,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          Words.litre,
                          textDirection: TextDirection.rtl,
                          style: nastaliq(20, color: TruckColors.teal),
                        ),
                      ],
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
}

/// Claims touches on the knob at once, so the page does not scroll instead.
/// Everywhere else, including the rest of the ring, is left to the page.
class _KnobRecognizer extends PanGestureRecognizer {
  _KnobRecognizer(this.knob);
  Offset knob;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      event is PointerDownEvent &&
      (event.localPosition - knob).distance <= 30 &&
      super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.fraction);
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final unit = size.width / 340;
    Offset at(double radius, double turn) =>
        centre +
        Offset(math.sin(turn * 2 * math.pi), -math.cos(turn * 2 * math.pi)) *
            radius *
            unit;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30 * unit;
    canvas.drawCircle(centre, 148 * unit, ring..color = TruckColors.pink);
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: 148 * unit),
      -math.pi / 2,
      fraction.clamp(0, 1) * 2 * math.pi,
      false,
      ring..color = TruckColors.aqua,
    );
    for (var i = 0; i < 48; i++) {
      canvas.drawCircle(
        at(167, i / 48),
        1.6 * unit,
        Paint()..color = TruckColors.gold,
      );
    }
    canvas.drawCircle(centre, 124 * unit, Paint()..color = TruckColors.cream);
    for (var i = 0; i < 72; i++) {
      canvas.drawCircle(
        at(114, i / 72),
        1.5 * unit,
        Paint()..color = TruckColors.pink,
      );
    }
    final knob = at(148, fraction.clamp(0, 1));
    canvas
      ..drawCircle(knob, 21 * unit, Paint()..color = TruckColors.teal)
      ..drawCircle(knob, 17 * unit, Paint()..color = TruckColors.gold)
      ..drawCircle(knob, 6 * unit, Paint()..color = TruckColors.teal);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.fraction != fraction;
}
