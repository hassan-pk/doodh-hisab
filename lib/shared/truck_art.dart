import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'components.dart';

/// Colours and ornaments borrowed from Pakistani truck painting.
abstract final class TruckColors {
  static const teal = Color(0xFF0E3B43);
  static const deep = Color(0xFF0A2F36);
  static const cream = Color(0xFFFFF3D6);
  static const pink = Color(0xFFE0336B);
  static const rose = Color(0xFFB5204F);
  static const gold = Color(0xFFFFC93C);
  static const aqua = Color(0xFF19B5A5);
  static const orange = Color(0xFFFF8A3D);
}

/// Numbers and English.
TextStyle baloo(
  double size, {
  Color color = TruckColors.cream,
  double weight = 800,
  double height = 1.2,
}) => TextStyle(
  fontFamily: 'Baloo',
  fontFamilyFallback: const ['Urdu'],
  fontSize: size,
  color: color,
  height: height,
  fontWeight: weight >= 700 ? FontWeight.w800 : FontWeight.w600,
  fontVariations: [FontVariation('wght', weight)],
);

/// Urdu lettering. Nastaliq needs generous line height.
TextStyle nastaliq(double size, {Color color = TruckColors.cream}) => TextStyle(
  fontFamily: 'Nastaliq',
  fontSize: size,
  color: color,
  height: 1.9,
  fontWeight: FontWeight.w700,
  fontVariations: const [FontVariation('wght', 700)],
);

/// Shrinks on touch and springs back on release.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;
  void _set(bool value) {
    if (mounted && down != value) setState(() => down = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: down ? .92 : 1,
      duration: motionDuration(context, down ? 80 : 350),
      curve: down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// Digits roll to their new value; other characters stay put.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.value, {super.key, required this.style});
  final String value;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => Semantics(
    label: value,
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (var i = 0; i < value.length; i++)
            // Keyed from the right, so units stay units as the number grows.
            KeyedSubtree(
              key: ValueKey(value.length - i),
              child: int.tryParse(value[i]) == null
                  ? Text(value[i], style: style)
                  : _digit(context, int.parse(value[i])),
            ),
        ],
      ),
    ),
  );

  Widget _digit(BuildContext context, int digit) => ClipRect(
    child: Stack(
      children: [
        // Reserves the size of one digit.
        Opacity(opacity: 0, child: Text('0', style: style)),
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: digit.toDouble()),
            duration: motionDuration(context, 700),
            curve: Curves.easeOutBack,
            builder: (_, position, child) => OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: FractionalTranslation(
                translation: Offset(0, -position / 10),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (var n = 0; n < 10; n++) Text('$n', style: style)],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The painted zig-zag trim along the top edge.
class Bunting extends StatelessWidget {
  const Bunting({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      height: 16,
      width: double.infinity,
      child: CustomPaint(painter: _BuntingPainter()),
    ),
  );
}

class _BuntingPainter extends CustomPainter {
  const _BuntingPainter();
  @override
  void paint(Canvas canvas, Size size) {
    void flag(double x, double width, double depth, Color color) =>
        canvas.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x + width / 2, depth)
            ..lineTo(x + width, 0)
            ..close(),
          Paint()..color = color,
        );
    for (var x = 0.0; x < size.width; x += 26) {
      flag(x, 26, 16, TruckColors.gold);
      flag(x + 7, 12, 8, TruckColors.pink);
    }
  }

  @override
  bool shouldRepaint(_BuntingPainter old) => false;
}

/// A painted flower that makes one turn whenever [turn] runs from 0 to 1.
class Rosette extends StatelessWidget {
  const Rosette({super.key, required this.turn, this.size = 52});
  final Animation<double> turn;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RotationTransition(
      turns: CurvedAnimation(parent: turn, curve: Curves.easeOutCubic),
      child: SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _RosettePainter()),
      ),
    ),
  );
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 64);
    void ring(double radius, double width, double height, Color color) {
      for (var i = 0; i < 12; i++) {
        canvas
          ..save()
          ..rotate(i * math.pi / 6)
          ..drawOval(
            Rect.fromCenter(
              center: Offset(0, -radius),
              width: width,
              height: height,
            ),
            Paint()..color = color,
          )
          ..restore();
      }
    }

    ring(19, 14, 24, TruckColors.pink);
    ring(11, 8, 16, TruckColors.gold);
    canvas.drawCircle(Offset.zero, 8, Paint()..color = TruckColors.aqua);
  }

  @override
  bool shouldRepaint(_RosettePainter old) => false;
}

/// Flower petals thrown outwards from the centre after a save.
class PetalBurstPainter extends CustomPainter {
  PetalBurstPainter(this.progress) : super(repaint: progress);
  final Animation<double> progress;
  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final travel = Curves.easeOutCubic.transform(t);
    final alpha = t < .6 ? 1.0 : (1 - t) / .4;
    const colors = [
      TruckColors.pink,
      TruckColors.gold,
      TruckColors.aqua,
      TruckColors.orange,
    ];
    for (var i = 0; i < 20; i++) {
      final angle = i * math.pi / 10;
      final reach = size.width * (.45 + .09 * (i % 4)) * travel;
      canvas
        ..save()
        ..translate(
          size.width / 2 + math.cos(angle) * reach,
          size.height / 2 + math.sin(angle) * reach + 40 * t * t,
        )
        ..rotate(angle + t * 5)
        ..drawOval(
          const Rect.fromLTWH(-5, -9, 10, 18),
          Paint()..color = colors[i % 4].withValues(alpha: alpha),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(PetalBurstPainter old) => old.progress != progress;
}
