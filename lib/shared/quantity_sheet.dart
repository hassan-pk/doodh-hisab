import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/values.dart';
import 'truck_art.dart';

/// Number pad for any quantity: whole litres plus an optional fraction.
/// Returns millilitres, or null when dismissed.
Future<int?> chooseQuantity(BuildContext context, {int initial = 1000}) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TruckColors.cream,
      showDragHandle: true,
      builder: (_) => _NumberPad(initial: initial),
    );

const _maxMl = 100000;

class _NumberPad extends StatefulWidget {
  const _NumberPad({required this.initial});
  final int initial;
  @override
  State<_NumberPad> createState() => _NumberPadState();
}

class _NumberPadState extends State<_NumberPad> {
  late int whole = widget.initial ~/ 1000;
  late int fraction = widget.initial % 1000;
  // The first digit replaces the starting number instead of extending it.
  bool fresh = true;

  int get ml => whole * 1000 + fraction;

  void _change(int newWhole, int newFraction) {
    if (newWhole * 1000 + newFraction > _maxMl) return;
    HapticFeedback.selectionClick();
    setState(() {
      whole = newWhole;
      fraction = newFraction;
      fresh = false;
    });
  }

  void _digit(int digit) =>
      _change(fresh ? digit : whole * 10 + digit, fresh ? 0 : fraction);

  void _delete() => _change(whole ~/ 10, whole == 0 ? 0 : fraction);

  Widget _key(
    String keyName,
    Widget child,
    VoidCallback onTap, {
    Color color = Colors.white,
    String? label,
  }) => Expanded(
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Pressable(
        child: Semantics(
          button: true,
          label: label,
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: ValueKey(keyName),
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _number(int n) => _key(
    'pad-$n',
    Text('$n', style: baloo(24, color: TruckColors.teal)),
    () => _digit(n),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Words.choose.split('\n').first,
            textDirection: TextDirection.rtl,
            style: nastaliq(22, color: TruckColors.teal),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(4),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: TruckColors.teal,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                litres(ml, fractions: true),
                key: const ValueKey('pad-value'),
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: baloo(46, color: TruckColors.gold),
              ),
            ),
          ),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              for (final (value, text) in const [
                (0, '+0'),
                (250, '+¼'),
                (500, '+½'),
                (750, '+¾'),
              ])
                _key(
                  'pad-fraction-$value',
                  Text(text, style: baloo(20, color: TruckColors.teal)),
                  () => _change(whole, value),
                  color: fraction == value
                      ? TruckColors.gold
                      : const Color(0xFFE9DFC0),
                ),
            ],
          ),
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            Row(
              textDirection: TextDirection.ltr,
              children: [for (final n in row) _number(n)],
            ),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              _key(
                'pad-delete',
                const Icon(Icons.backspace_outlined, color: TruckColors.teal),
                _delete,
                color: const Color(0xFFE9DFC0),
                label: Words.delete,
              ),
              _number(0),
              _key(
                'pad-save',
                Text(
                  Words.done.split('\n').first,
                  textDirection: TextDirection.rtl,
                  style: nastaliq(17, color: Colors.white),
                ),
                () => Navigator.pop(context, ml),
                color: TruckColors.pink,
                label: Words.done,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
