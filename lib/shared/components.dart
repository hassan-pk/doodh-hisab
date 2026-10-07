import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../app/theme.dart';
import '../core/values.dart';

Duration motionDuration(BuildContext context, [int milliseconds = 220]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class MotionSize extends StatelessWidget {
  const MotionSize({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : AnimatedSize(
          duration: motionDuration(context),
          alignment: Alignment.topCenter,
          child: child,
        );
}

/// Urdu is read right-to-left; quantities and the smaller English line stay LTR.
class BilingualText extends StatelessWidget {
  const BilingualText(
    this.label, {
    super.key,
    this.urduSize = 20,
    this.englishSize = 13,
    this.centered = false,
    this.color,
    this.bold = false,
  });
  final String label;
  final double urduSize, englishSize;
  final bool centered, bold;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final lines = label.split('\n');
    final ink =
        color ?? DefaultTextStyle.of(context).style.color ?? DairyColors.ink;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          lines.first,
          textDirection: TextDirection.rtl,
          textAlign: centered ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            fontFamily: 'Urdu',
            fontSize: urduSize,
            height: 1.45,
            color: ink,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (lines.length > 1)
          Text(
            lines.skip(1).join('\n'),
            textDirection: TextDirection.ltr,
            textAlign: centered ? TextAlign.center : TextAlign.left,
            style: TextStyle(
              fontSize: englishSize,
              height: 1.3,
              color: ink.withValues(alpha: .78),
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }
}

class AnimatedValue extends StatelessWidget {
  const AnimatedValue(this.value, {super.key, this.style});
  final String value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motionDuration(context),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .12),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: Text(
      value,
      key: ValueKey(value),
      style: style,
      textDirection: TextDirection.ltr,
    ),
  );
}

class SuccessBurst extends StatefulWidget {
  const SuccessBurst({super.key});
  @override
  State<SuccessBurst> createState() => _SuccessBurstState();
}

class _SuccessBurstState extends State<SuccessBurst>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
    } else {
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 48,
      height: 48,
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, child) => CustomPaint(
          painter: _BurstPainter(controller.value),
          child: Center(
            child: Transform.scale(
              scale: .85 + .15 * Curves.easeOutBack.transform(controller.value),
              child: child,
            ),
          ),
        ),
        child: const Icon(
          Icons.check_circle_rounded,
          size: 32,
          color: DairyColors.green,
        ),
      ),
    ),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      final radius = 15 + 11 * progress;
      canvas.drawCircle(
        Offset(
          size.width / 2 + math.cos(angle) * radius,
          size.height / 2 + math.sin(angle) * radius,
        ),
        2.5 * (1 - progress),
        Paint()
          ..color = (i.isEven ? DairyColors.gold : DairyColors.green)
              .withValues(alpha: 1 - progress),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}

class MilkIllustration extends StatelessWidget {
  const MilkIllustration({super.key, this.height = 150});
  final double height;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/illustrations/morning.svg',
    height: height,
    semanticsLabel: Words.illustrationLabel,
  );
}

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.child,
    this.color = Colors.white,
  });
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A243F35),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class FriendlyEmptyState extends StatelessWidget {
  const FriendlyEmptyState({super.key, required this.title, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          color: DairyColors.sage,
          shape: BoxShape.circle,
        ),
        child: const MilkVessel(ml: 1000),
      ),
      const SizedBox(height: 20),
      BilingualText(title, urduSize: 24, centered: true, bold: true),
      if (subtitle != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: BilingualText(subtitle!, urduSize: 17, centered: true),
        ),
    ],
  );
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.check_rounded,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: BilingualText(
          label,
          urduSize: 18,
          centered: true,
          color: onPressed == null ? null : Colors.white,
          bold: true,
        ),
      ),
    ),
  );
}

class MoneyDisplay extends StatelessWidget {
  const MoneyDisplay(this.paisa, {super.key});
  final int paisa;
  @override
  Widget build(BuildContext context) => Text(
    money(paisa),
    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
    softWrap: true,
  );
}

class MilkVessel extends StatelessWidget {
  const MilkVessel({super.key, required this.ml, this.animated = false});
  final int ml;
  final bool animated;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 54,
      width: 80,
      child: FittedBox(
        child: SizedBox(
          width: 90,
          height: 64,
          child: TweenAnimationBuilder<double>(
            duration: animated ? motionDuration(context, 420) : Duration.zero,
            tween: Tween(
              begin: animated ? 0 : ml.toDouble(),
              end: ml.toDouble(),
            ),
            curve: Curves.easeOutCubic,
            builder: (_, value, _) =>
                CustomPaint(painter: _BottlePainter(value.round())),
          ),
        ),
      ),
    ),
  );
}

class _BottlePainter extends CustomPainter {
  _BottlePainter(this.ml);
  final int ml;
  @override
  void paint(Canvas canvas, Size size) {
    final count = ml > 1000 ? 2 : 1;
    for (var i = 0; i < count; i++) {
      final x = count == 1 ? 29.0 : 7.0 + i * 44;
      final outline = Path()
        ..moveTo(x + 9, 8)
        ..lineTo(x + 25, 8)
        ..lineTo(x + 25, 19)
        ..quadraticBezierTo(x + 34, 24, x + 34, 30)
        ..lineTo(x + 34, 58)
        ..quadraticBezierTo(x + 17, 64, x, 58)
        ..lineTo(x, 30)
        ..quadraticBezierTo(x, 24, x + 9, 19)
        ..close();
      canvas.drawPath(outline, Paint()..color = Colors.white);
      canvas.save();
      canvas.clipPath(outline);
      final fill = i == 0 ? ml.clamp(0, 1000) : (ml - 1000).clamp(0, 1000);
      canvas.drawRect(
        Rect.fromLTRB(x, 59 - 34 * fill / 1000, x + 34, 65),
        Paint()..color = const Color(0xFFBCD4B3),
      );
      canvas.restore();
      canvas.drawPath(
        outline,
        Paint()
          ..color = DairyColors.green
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawLine(
        Offset(x + 8, 7),
        Offset(x + 26, 7),
        Paint()
          ..color = const Color(0xFFC39332)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_BottlePainter old) => old.ml != ml;
}

class MilkQuantityCard extends StatefulWidget {
  const MilkQuantityCard({
    super.key,
    required this.ml,
    required this.selected,
    required this.onTap,
  });
  final int ml;
  final bool selected;
  final VoidCallback? onTap;
  @override
  State<MilkQuantityCard> createState() => _MilkQuantityCardState();
}

class _MilkQuantityCardState extends State<MilkQuantityCard> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final ml = widget.ml;
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: '${Words.recordQuantity} ${litres(ml)}',
      child: AnimatedScale(
        scale: pressed ? .96 : 1,
        duration: motionDuration(context, 120),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: selected ? DairyColors.sage : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? DairyColors.green : const Color(0xFFE6E4D6),
              width: selected ? 1.5 : .8,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: widget.onTap,
              onTapDown: widget.onTap == null
                  ? null
                  : (_) => setState(() => pressed = true),
              onTapUp: (_) => setState(() => pressed = false),
              onTapCancel: () => setState(() => pressed = false),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 10,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        MilkVessel(
                          key: ValueKey(selected),
                          ml: ml,
                          animated: selected,
                        ),
                        if (selected)
                          const Positioned(
                            right: 0,
                            top: 0,
                            child: Icon(
                              Icons.check_circle,
                              color: DairyColors.green,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      litres(ml, fractions: true),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      Words.litre,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Urdu',
                        fontSize: 12,
                        height: 1.3,
                        color: DairyColors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required Widget summary,
  required String action,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BilingualText(title, centered: true, urduSize: 24, bold: true),
                const SizedBox(height: 24),
                summary,
                const SizedBox(height: 24),
                PrimaryActionButton(
                  label: action,
                  onPressed: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const BilingualText(
                    Words.cancel,
                    centered: true,
                    urduSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ) ??
    false;
