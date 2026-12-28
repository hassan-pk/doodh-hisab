import 'package:flutter/material.dart';
import 'truck_art.dart';

/// Offers to take back the latest change, with a countdown ring. Give each
/// change its own key so the countdown starts again.
class UndoBar extends StatefulWidget {
  const UndoBar({
    super.key,
    required this.message,
    required this.onUndo,
    required this.onExpired,
    this.duration = const Duration(seconds: 4),
  });
  final String message;
  final VoidCallback? onUndo;
  final VoidCallback onExpired;
  final Duration duration;
  @override
  State<UndoBar> createState() => _UndoBarState();
}

class _UndoBarState extends State<UndoBar> with SingleTickerProviderStateMixin {
  /// A timer rather than decoration, so reduced motion does not shorten it.
  late final time = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  void initState() {
    super.initState();
    time.addStatusListener((status) {
      // Screen-reader users get as long as they need.
      if (status == AnimationStatus.completed &&
          mounted &&
          !MediaQuery.accessibleNavigationOf(context)) {
        widget.onExpired();
      }
    });
    time.forward();
  }

  @override
  void dispose() {
    time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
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
              animation: time,
              builder: (_, _) => CircularProgressIndicator(
                value: 1 - time.value,
                strokeWidth: 3,
                color: TruckColors.pink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.message,
              style: baloo(16, color: TruckColors.teal),
            ),
          ),
          FilledButton(
            key: const ValueKey('undo'),
            style: FilledButton.styleFrom(
              backgroundColor: TruckColors.pink,
              minimumSize: const Size(64, 48),
            ),
            onPressed: widget.onUndo,
            child: Text('Undo', style: baloo(16, color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

/// Slides an [UndoBar] up from the bottom edge.
class UndoSlot extends StatelessWidget {
  const UndoSlot({super.key, required this.child, required this.duration});
  final Widget? child;
  final Duration duration;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration,
    switchInCurve: Curves.easeOutBack,
    transitionBuilder: (child, animation) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1.6),
        end: Offset.zero,
      ).animate(animation),
      child: child,
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
