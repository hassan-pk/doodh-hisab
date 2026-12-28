import 'package:flutter/material.dart';
import '../core/values.dart';
import 'truck_art.dart';

Duration motionDuration(BuildContext context, [int milliseconds = 220]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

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
        color ?? DefaultTextStyle.of(context).style.color ?? TruckColors.teal;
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
              color: ink.withValues(alpha: .82),
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.check_rounded,
    this.color = TruckColors.pink,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final ink = color == TruckColors.pink ? Colors.white : TruckColors.teal;
    return SizedBox(
      width: double.infinity,
      child: Pressable(
        enabled: onPressed != null,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: ink,
          ),
          onPressed: onPressed,
          icon: Icon(icon),
          label: BilingualText(label, centered: true, color: ink, urduSize: 18),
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
