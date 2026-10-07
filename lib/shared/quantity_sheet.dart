import 'package:flutter/material.dart';
import '../core/values.dart';
import 'components.dart';

Future<int?> chooseQuantity(BuildContext context, {int initial = 1000}) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _QuantitySheet(initial: initial),
    );

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({required this.initial});
  final int initial;
  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late int ml = widget.initial;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BilingualText(
              Words.choose,
              urduSize: 24,
              centered: true,
              bold: true,
            ),
            const SizedBox(height: 20),
            MilkVessel(ml: ml, animated: true),
            const SizedBox(height: 16),
            AnimatedValue(
              litres(ml),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  tooltip: Words.lessMilk,
                  iconSize: 36,
                  padding: const EdgeInsets.all(16),
                  onPressed: ml > 0 ? () => setState(() => ml -= 250) : null,
                  icon: const Icon(Icons.remove),
                ),
                const Text('¼ L', style: TextStyle(fontSize: 24)),
                IconButton.filledTonal(
                  tooltip: Words.moreMilk,
                  iconSize: 36,
                  padding: const EdgeInsets.all(16),
                  onPressed: ml < 100000
                      ? () => setState(() => ml += 250)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 24),
            PrimaryActionButton(
              label: Words.done,
              onPressed: () => Navigator.pop(context, ml),
            ),
          ],
        ),
      ),
    ),
  );
}
