import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';
import '../home/quantity_dial.dart';

class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({
    super.key,
    required this.busy,
    required this.onFinish,
  });
  final bool busy;
  final VoidCallback onFinish;
  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen>
    with SingleTickerProviderStateMixin {
  final pages = PageController();
  int step = 0;

  /// The flowers turn once on each new step.
  late final turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    value: 1,
  );

  @override
  void dispose() {
    pages.dispose();
    turn.dispose();
    super.dispose();
  }

  void next() {
    if (step == 2) {
      widget.onFinish();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(step + 1);
    } else {
      pages.animateToPage(
        step + 1,
        duration: motionDuration(context, 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Bunting(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 0),
              child: Row(
                children: [
                  Rosette(turn: turn, size: 40),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Words.appTitle.split('\n').first,
                        textDirection: TextDirection.rtl,
                        style: nastaliq(24, color: TruckColors.gold),
                        semanticsLabel: Words.appTitle,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('walkthrough-skip'),
                    onPressed: widget.busy ? null : widget.onFinish,
                    child: const BilingualText(
                      Words.skip,
                      centered: true,
                      color: TruckColors.cream,
                      urduSize: 16,
                      englishSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: pages,
                onPageChanged: (value) {
                  setState(() => step = value);
                  if (!MediaQuery.disableAnimationsOf(context)) {
                    turn.forward(from: 0);
                  }
                },
                children: [
                  for (var i = 0; i < 3; i++) _WalkthroughPage(index: i),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: '${Words.guideStep} ${step + 1} / 3',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 3; i++)
                          AnimatedContainer(
                            duration: motionDuration(context),
                            width: step == i ? 24 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: step == i
                                  ? TruckColors.gold
                                  : TruckColors.cream.withValues(alpha: .35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryActionButton(
                    key: const ValueKey('walkthrough-next'),
                    label: step == 2 ? Words.start : Words.next,
                    icon: step == 2 ? Icons.check : Icons.arrow_forward,
                    onPressed: widget.busy ? null : next,
                  ),
                  if (widget.busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WalkthroughPage extends StatelessWidget {
  const _WalkthroughPage({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(26, 14, 26, 8),
    child: Column(
      children: [
        ExcludeSemantics(
          child: IgnorePointer(
            child: switch (index) {
              0 => const QuantityDial(ml: 1000, size: 220, onSelected: null),
              1 => const _SampleDays(),
              _ => const _SampleBill(),
            },
          ),
        ),
        const SizedBox(height: 22),
        BilingualText(
          [Words.guideToday, Words.guideRecord, Words.guideHisab][index],
          color: TruckColors.gold,
          urduSize: 24,
          englishSize: 17,
          centered: true,
          bold: true,
        ),
        const SizedBox(height: 16),
        BilingualText(
          [
            Words.guideTodayHint,
            Words.guideRecordHint,
            Words.guideHisabHint,
          ][index],
          color: TruckColors.cream,
          centered: true,
          urduSize: 18,
          englishSize: 14,
        ),
      ],
    ),
  );
}

/// A painted week in the calendar colours.
class _SampleDays extends StatelessWidget {
  const _SampleDays();
  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    alignment: Alignment.center,
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (text, color) in const [
          ('1', TruckColors.aqua),
          ('1', TruckColors.aqua),
          ('1½', TruckColors.orange),
          ('2', TruckColors.pink),
          ('½', TruckColors.aqua),
          ('+', TruckColors.gold),
          ('1', TruckColors.aqua),
          ('2', TruckColors.pink),
        ])
          Container(
            width: 62,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TruckColors.cream, width: 2),
            ),
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: baloo(26, color: TruckColors.teal),
            ),
          ),
      ],
    ),
  );
}

class _SampleBill extends StatelessWidget {
  const _SampleBill();
  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    width: double.infinity,
    alignment: Alignment.center,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 14),
        decoration: BoxDecoration(
          color: TruckColors.cream,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: TruckColors.pink, width: 5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Words.toPay.split('\n').first,
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
              style: nastaliq(19, color: TruckColors.teal),
            ),
            Text(
              'Rs. 200',
              textScaler: TextScaler.noScaling,
              style: baloo(44, color: TruckColors.rose),
            ),
            Text(
              '1 L × Rs. 200',
              textDirection: TextDirection.ltr,
              textScaler: TextScaler.noScaling,
              style: baloo(16, color: TruckColors.teal),
            ),
          ],
        ),
      ),
    ),
  );
}
