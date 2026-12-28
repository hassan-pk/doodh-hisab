import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/values.dart';
import '../../shared/truck_art.dart';

/// Pays only after being held down until the bar fills, so a stray tap cannot
/// close a Hisab. Screen readers and keyboards, which cannot hold, get
/// [onActivate] instead, which should ask for confirmation.
class HoldToPay extends StatefulWidget {
  const HoldToPay({
    super.key,
    required this.enabled,
    required this.amount,
    required this.onHeld,
    required this.onActivate,
  });
  final bool enabled;

  /// What is about to be paid. A change while holding starts over.
  final String amount;
  final VoidCallback onHeld, onActivate;
  @override
  State<HoldToPay> createState() => _HoldToPayState();
}

class _HoldToPayState extends State<HoldToPay>
    with SingleTickerProviderStateMixin {
  /// The wait is a safeguard, so reduced motion must not shorten it.
  late final hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    reverseDuration: const Duration(milliseconds: 250),
    animationBehavior: AnimationBehavior.preserve,
  );
  int? pointer;
  Offset origin = Offset.zero;
  bool hint = false;

  @override
  void initState() {
    super.initState();
    hold.addStatusListener((status) {
      if (status != AnimationStatus.completed || pointer == null) return;
      pointer = null;
      hold.value = 0;
      HapticFeedback.heavyImpact();
      widget.onHeld();
    });
  }

  @override
  void didUpdateWidget(HoldToPay old) {
    super.didUpdateWidget(old);
    if (!widget.enabled || widget.amount != old.amount) _release();
  }

  @override
  void dispose() {
    hold.dispose();
    super.dispose();
  }

  void _press(PointerDownEvent event) {
    if (!widget.enabled || pointer != null) return;
    pointer = event.pointer;
    origin = event.position;
    HapticFeedback.selectionClick();
    setState(() => hint = false);
    hold.forward(from: 0);
  }

  void _release() {
    if (pointer == null) return;
    pointer = null;
    hold.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final [urdu, english] = Words.holdToPay.split('\n');
    final activate = widget.enabled ? widget.onActivate : null;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: '${Words.holdToPay} ${widget.amount}',
      onTap: activate,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              activate?.call();
              return null;
            },
          ),
        },
        child: Listener(
          key: const ValueKey('hold-to-pay'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: _press,
          // Sliding away, to scroll for example, abandons the payment.
          onPointerMove: (event) {
            if (event.pointer == pointer &&
                (event.position - origin).distance > 18) {
              _release();
            }
          },
          onPointerUp: (event) {
            if (event.pointer != pointer) return;
            setState(() => hint = true);
            _release();
          },
          onPointerCancel: (event) {
            if (event.pointer == pointer) _release();
          },
          child: Opacity(
            opacity: widget.enabled ? 1 : .5,
            child: Container(
              clipBehavior: Clip.antiAlias,
              constraints: const BoxConstraints(minHeight: 84),
              decoration: BoxDecoration(
                color: const Color(0xFF8E1C42),
                borderRadius: BorderRadius.circular(24),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: TruckColors.cream, width: 4),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: hold,
                      builder: (_, _) => FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: hold.value,
                        child: const ColoredBox(color: TruckColors.pink),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          urdu,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: nastaliq(18, color: Colors.white),
                        ),
                        Text(
                          hint ? 'Keep holding until it fills' : english,
                          textAlign: TextAlign.center,
                          style: baloo(14, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
