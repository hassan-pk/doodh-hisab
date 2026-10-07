import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/diary_controller.dart';
import '../../app/theme.dart';
import '../../core/values.dart';
import '../../data/models.dart';
import '../../shared/components.dart';

class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.diary, required this.today});
  final DiaryController diary;
  final DateTime today;
  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen> {
  late DateTime end = widget.today;
  late final rate = TextEditingController(
    text: widget.diary.defaultRate == null
        ? ''
        : _rateText(widget.diary.defaultRate!),
  );
  String _rateText(int value) => value % 100 == 0
      ? (value ~/ 100).toString()
      : (value / 100).toStringAsFixed(2);
  @override
  void dispose() {
    rate.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final bill = widget.diary.bill(widget.today);
    final picked = await showDatePicker(
      context: context,
      initialDate: end.isBefore(bill.start) ? widget.today : end,
      firstDate: bill.start,
      lastDate: widget.today,
      locale: const Locale('ur'),
    );
    if (picked != null && mounted) setState(() => end = picked);
  }

  Future<void> pay(Bill bill, int price) async {
    FocusScope.of(context).unfocus();
    final confirmed = await confirmSheet(
      context,
      title: Words.confirm,
      summary: Column(
        children: [
          Text(
            '${dateLabel(bill.start)} – ${dateLabel(bill.end)}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            litres(bill.millilitres),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
          ),
          MoneyDisplay(bill.amount(price)),
        ],
      ),
      action: Words.paid,
    );
    if (!confirmed || !mounted) return;
    final saved = await widget.diary.close(end, price);
    if (mounted) {
      if (saved) setState(() => end = widget.today);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: BilingualText(
            saved ? Words.success : Words.error,
            color: Colors.white,
            urduSize: 17,
          ),
        ),
      );
    }
  }

  void details(Settlement s) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 48,
                  color: DairyColors.green,
                ),
                const SizedBox(height: 12),
                const BilingualText(
                  Words.paid,
                  urduSize: 24,
                  centered: true,
                  bold: true,
                ),
                const SizedBox(height: 20),
                Text(
                  '${dateLabel(s.start)} – ${dateLabel(s.end)}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  litres(s.millilitres),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('${money(s.ratePaisa)} / L'),
                MoneyDisplay(s.amountPaisa),
                const SizedBox(height: 16),
                const BilingualText(Words.paidOn, centered: true, urduSize: 17),
                Text(dateLabel(s.createdAt)),
                const SizedBox(height: 24),
                PrimaryActionButton(
                  label: Words.done,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bill = widget.diary.bill(end);
    final price = parseRate(rate.text);
    final open = bill.entryCount > 0 && !bill.start.isAfter(bill.end);
    final recent = widget.diary.settlements
        .map((s) => s.ratePaisa)
        .toSet()
        .take(3);
    return ListView(
      key: const PageStorageKey('hisab'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const BilingualText(
          Words.hisab,
          urduSize: 27,
          englishSize: 14,
          bold: true,
        ),
        const SizedBox(height: 20),
        if (!open)
          const FriendlyEmptyState(
            title: Words.clear,
            subtitle: Words.emptyHint,
          ),
        if (open) ...[
          SummaryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dateLabel(bill.start)} – ${dateLabel(bill.end)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton.icon(
                  onPressed: widget.diary.busy ? null : chooseDate,
                  icon: const Icon(Icons.calendar_month_outlined, size: 20),
                  label: const BilingualText(
                    Words.closingDate,
                    urduSize: 15,
                    englishSize: 12,
                  ),
                ),
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      litres(bill.millilitres),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const BilingualText(
                      Words.totalMilk,
                      urduSize: 16,
                      englishSize: 12,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${bill.milkDays}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: BilingualText(
                            Words.milkDays,
                            urduSize: 14,
                            englishSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const BilingualText(Words.rate, urduSize: 19, englishSize: 13),
          const SizedBox(height: 8),
          TextField(
            controller: rate,
            enabled: !widget.diary.busy,
            textDirection: TextDirection.ltr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
              LengthLimitingTextInputFormatter(9),
            ],
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              prefixText: 'Rs. ',
              hintText: '200',
              errorText: rate.text.isNotEmpty && price == null
                  ? Words.invalidRate
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (recent.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final r in recent)
                    ActionChip(
                      label: Text(money(r)),
                      onPressed: widget.diary.busy
                          ? null
                          : () => setState(() => rate.text = _rateText(r)),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          SummaryCard(
            color: DairyColors.green,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BilingualText(
                  Words.toPay,
                  color: Colors.white,
                  urduSize: 20,
                  englishSize: 12,
                ),
                const SizedBox(height: 8),
                AnimatedValue(
                  price == null ? 'Rs. —' : money(bill.amount(price)),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${litres(bill.millilitres)} × ${price == null ? 'Rs. —' : money(price)} / L',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 14, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryActionButton(
            label: Words.close,
            onPressed: price == null || widget.diary.busy
                ? null
                : () => pay(bill, price),
          ),
        ],
        if (widget.diary.settlements.isNotEmpty) ...[
          const SizedBox(height: 28),
          const BilingualText(Words.previous, urduSize: 22, bold: true),
          const SizedBox(height: 12),
          for (final s in widget.diary.settlements)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => details(s),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 24,
                          color: DairyColors.green,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${dateLabel(s.start)} – ${dateLabel(s.end)}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                money(s.amountPaisa),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                litres(s.millilitres),
                                style: const TextStyle(fontSize: 14),
                              ),
                              const BilingualText(
                                Words.paid,
                                urduSize: 13,
                                englishSize: 10,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
