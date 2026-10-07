import 'package:flutter/material.dart';
import '../../app/diary_controller.dart';
import '../../app/theme.dart';
import '../../core/values.dart';
import '../../shared/components.dart';
import '../../shared/quantity_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.diary, required this.today});
  final DiaryController diary;
  final DateTime today;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late DateTime month = DateTime(widget.today.year, widget.today.month);
  Future<void> edit(DateTime day) async {
    var allowClosed = false;
    if (widget.diary.isClosed(day)) {
      allowClosed = await confirmSheet(
        context,
        title: Words.closed,
        summary: const BilingualText(
          Words.closedWarning,
          centered: true,
          urduSize: 18,
        ),
        action: Words.editAnyway,
      );
      if (!allowClosed || !mounted) return;
    }
    final ml = await chooseQuantity(
      context,
      initial: widget.diary.entry(day)?.millilitres ?? 1000,
    );
    if (ml == null || !mounted) return;
    final saved = await widget.diary.save(day, ml, allowClosed: allowClosed);
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: BilingualText(
            Words.error,
            color: Colors.white,
            urduSize: 17,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.diary.entries
        .where((e) => e.date.year == month.year && e.date.month == month.month)
        .fold<int>(0, (sum, e) => sum + e.millilitres);
    final last = DateTime(month.year, month.month + 1, 0).day;
    final days =
        month.year == widget.today.year && month.month == widget.today.month
        ? widget.today.day
        : last;
    return ListView(
      key: PageStorageKey('record-${dateKey(month)}'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: Words.previousMonth,
              onPressed: () =>
                  setState(() => month = DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: BilingualText(
                monthLabel(month),
                centered: true,
                urduSize: 23,
                bold: true,
              ),
            ),
            IconButton(
              tooltip: Words.nextMonth,
              onPressed:
                  month.isBefore(
                    DateTime(widget.today.year, widget.today.month),
                  )
                  ? () => setState(
                      () => month = DateTime(month.year, month.month + 1),
                    )
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SummaryCard(
          color: DairyColors.sage,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              const BilingualText(Words.total, urduSize: 18),
              AnimatedValue(
                litres(total),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (widget.diary.entries.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 20),
            child: FriendlyEmptyState(
              title: Words.empty,
              subtitle: Words.emptyHint,
            ),
          ),
        for (var n = days; n >= 1; n--)
          Builder(
            builder: (context) {
              final day = DateTime(month.year, month.month, n);
              final entry = widget.diary.entry(day);
              final closed = widget.diary.isClosed(day);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: widget.diary.busy ? null : () => edit(day),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            closed
                                ? Icons.lock_outline
                                : entry == null
                                ? Icons.add_circle_outline
                                : entry.millilitres == 0
                                ? Icons.block
                                : Icons.water_drop_outlined,
                            size: 22,
                            color: DairyColors.green,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BilingualText(
                                  dayLabel(day),
                                  urduSize: 17,
                                  englishSize: 12,
                                ),
                                if (closed ||
                                    entry == null ||
                                    entry.millilitres == 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: BilingualText(
                                      closed
                                          ? Words.closed
                                          : entry == null
                                          ? Words.unrecorded
                                          : Words.noMilk,
                                      urduSize: 12,
                                      englishSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            entry == null
                                ? '—'
                                : litres(entry.millilitres, fractions: true),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
