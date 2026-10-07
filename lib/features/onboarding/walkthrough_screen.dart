import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../core/values.dart';
import '../../shared/components.dart';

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

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  final pages = PageController();
  int step = 0;
  @override
  void dispose() {
    pages.dispose();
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
        duration: motionDuration(context, 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Row(
              children: [
                const Expanded(
                  child: BilingualText(
                    Words.appTitle,
                    urduSize: 22,
                    englishSize: 12,
                    bold: true,
                  ),
                ),
                TextButton(
                  key: const ValueKey('walkthrough-skip'),
                  onPressed: widget.busy ? null : widget.onFinish,
                  child: const BilingualText(
                    Words.skip,
                    centered: true,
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
              onPageChanged: (value) => setState(() => step = value),
              children: [
                for (var i = 0; i < 3; i++) _WalkthroughPage(index: i),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
                                ? DairyColors.green
                                : const Color(0xFFCCD8C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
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
  );
}

class _WalkthroughPage extends StatelessWidget {
  const _WalkthroughPage({required this.index});
  final int index;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: DairyColors.sage,
            shape: BoxShape.circle,
          ),
          child: Icon(
            [
              Icons.wb_sunny_outlined,
              Icons.calendar_month_outlined,
              Icons.account_balance_wallet_outlined,
            ][index],
            size: 40,
            color: DairyColors.green,
          ),
        ),
        const SizedBox(height: 24),
        BilingualText(
          [Words.guideToday, Words.guideRecord, Words.guideHisab][index],
          urduSize: 25,
          englishSize: 16,
          centered: true,
          bold: true,
        ),
        const SizedBox(height: 24),
        ExcludeSemantics(
          child: switch (index) {
            0 => SummaryCard(
              child: Column(
                children: [
                  const MilkVessel(ml: 1000, animated: true),
                  const SizedBox(height: 8),
                  const Text(
                    '1 L',
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.touch_app_outlined,
                        color: DairyColors.green,
                      ),
                      const SizedBox(width: 24),
                      const SuccessBurst(),
                    ],
                  ),
                ],
              ),
            ),
            1 => SummaryCard(
              child: Column(
                children: [
                  BilingualText(
                    dayLabel(DateTime.now()),
                    urduSize: 20,
                    centered: true,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '½ L',
                    style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Icon(Icons.edit_outlined, color: DairyColors.green),
                ],
              ),
            ),
            _ => SummaryCard(
              color: DairyColors.green,
              child: const Column(
                children: [
                  BilingualText(
                    Words.toPay,
                    color: Colors.white,
                    centered: true,
                    urduSize: 18,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Rs. 200',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 40,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '1 L × Rs. 200',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          },
        ),
        const SizedBox(height: 24),
        BilingualText(
          [
            Words.guideTodayHint,
            Words.guideRecordHint,
            Words.guideHisabHint,
          ][index],
          centered: true,
          urduSize: 18,
          englishSize: 13,
        ),
      ],
    ),
  );
}
