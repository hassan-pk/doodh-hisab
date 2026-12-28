import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../app/diary_controller.dart';
import '../../core/values.dart';
import '../../data/models.dart';
import '../../shared/components.dart';
import '../../shared/truck_art.dart';
import '../backup/diary_files.dart';
import 'hold_to_pay.dart';
import 'receipt_screen.dart';

/// Change in price per tap of the stepper, in paisa.
const _rateStep = 500;
const _maxRate = 99999999;
const _faint = Color(0xFF9FD9D0);

class SettlementScreen extends StatefulWidget {
  const SettlementScreen({
    super.key,
    required this.diary,
    required this.today,
    required this.onRecord,
    required this.files,
  });
  final DiaryController diary;
  final DateTime today;
  final VoidCallback onRecord;
  final DiaryFiles files;
  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen>
    with SingleTickerProviderStateMixin {
  DiaryController get diary => widget.diary;
  late DateTime end = widget.today;
  late final rate = TextEditingController(
    text: diary.defaultRate == null ? '' : _rateText(diary.defaultRate!),
  );

  /// The flowers turn once when a Hisab is paid.
  late final celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
    value: 1,
  );

  String _rateText(int value) => value % 100 == 0
      ? (value ~/ 100).toString()
      : (value / 100).toStringAsFixed(2);

  @override
  void dispose() {
    rate.dispose();
    celebrate.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final bill = diary.bill(widget.today);
    final picked = await showDatePicker(
      context: context,
      initialDate: end.isBefore(bill.start) ? widget.today : end,
      firstDate: bill.start,
      lastDate: widget.today,
      locale: const Locale('ur'),
    );
    if (picked != null && mounted) setState(() => end = picked);
  }

  Future<void> confirm(Bill bill, int price) async {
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
          Text(
            money(bill.amount(price)),
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      action: Words.paid,
    );
    if (confirmed && mounted) await pay(price);
  }

  Future<void> pay(int price) async {
    FocusScope.of(context).unfocus();
    final saved = await diary.close(end, price);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: BilingualText(
            Words.error,
            color: Colors.white,
            urduSize: 17,
          ),
        ),
      );
      return;
    }
    setState(() => end = widget.today);
    if (!MediaQuery.disableAnimationsOf(context)) celebrate.forward(from: 0);
    // The newest Hisab is listed first.
    await receipt(diary.settlements.first, celebrate: true);
  }

  Future<void> receipt(Settlement s, {required bool celebrate}) =>
      Navigator.of(context).push(
        receiptRoute(
          s,
          celebrate: celebrate,
          files: widget.files,
          // Only the newest Hisab can be taken back.
          onReopen: s.id == diary.settlements.first.id
              ? () => diary.reopen(s.id)
              : null,
        ),
      );

  void _stepRate(int price, int by) {
    final next = price + by;
    if (next <= 0 || next > _maxRate) return;
    HapticFeedback.selectionClick();
    setState(() => rate.text = _rateText(next));
  }

  @override
  Widget build(BuildContext context) {
    final bill = diary.bill(end);
    final price = parseRate(rate.text);
    final open = bill.entryCount > 0 && !bill.start.isAfter(bill.end);
    final missed = [
      for (final day in diary.missedDays(widget.today))
        if (!day.isAfter(end)) day,
    ].length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: TruckColors.teal,
        child: SafeArea(
          bottom: false,
          child: ListView(
            key: const PageStorageKey('hisab'),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              const Bunting(),
              _header(open ? bill : null),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!open) _nothingToPay(),
                    if (open) ...[
                      _board(bill, price),
                      const SizedBox(height: 10),
                      _rate(price),
                      _recentRates(),
                      const SizedBox(height: 6),
                      _closingDate(),
                      if (missed > 0) ...[
                        const SizedBox(height: 10),
                        _missed(missed),
                      ],
                      const SizedBox(height: 14),
                      HoldToPay(
                        enabled: price != null && !diary.busy,
                        amount: price == null ? '' : money(bill.amount(price)),
                        onHeld: () => pay(price!),
                        onActivate: () => confirm(bill, price!),
                      ),
                    ],
                    if (diary.settlements.isNotEmpty) ..._previous(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(Bill? bill) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
    child: Row(
      children: [
        Rosette(turn: celebrate),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Words.hisab.split('\n').first,
                  textDirection: TextDirection.rtl,
                  style: nastaliq(26, color: TruckColors.gold),
                  semanticsLabel: Words.hisab,
                ),
              ),
              Text(
                bill == null
                    ? 'Hisab'
                    : '${DateFormat('d MMM').format(bill.start)} – '
                          '${DateFormat('d MMM y').format(bill.end)}',
                textAlign: TextAlign.center,
                style: baloo(14, weight: 600),
              ),
            ],
          ),
        ),
        Rosette(turn: celebrate),
      ],
    ),
  );

  Widget _nothingToPay() {
    final fresh = diary.entries.isEmpty && diary.settlements.isEmpty;
    final [urdu, english] = (fresh ? Words.empty : Words.clear).split('\n');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _painted,
      child: Column(
        children: [
          Text(
            urdu,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: nastaliq(22, color: TruckColors.teal),
          ),
          Text(
            english,
            textAlign: TextAlign.center,
            style: baloo(17, color: TruckColors.teal),
          ),
        ],
      ),
    );
  }

  static final _painted = BoxDecoration(
    color: TruckColors.cream,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: TruckColors.pink, width: 5),
    boxShadow: const [
      BoxShadow(color: TruckColors.gold, spreadRadius: 3),
      BoxShadow(color: TruckColors.teal, spreadRadius: 1),
    ],
  );

  Widget _board(Bill bill, int? price) => Container(
    key: const ValueKey('bill-board'),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    decoration: _painted,
    child: Column(
      children: [
        Text(
          Words.toPay.split('\n').first,
          textDirection: TextDirection.rtl,
          style: nastaliq(18, color: TruckColors.teal),
          semanticsLabel: Words.toPay,
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: RollingNumber(
            price == null ? 'Rs. —' : money(bill.amount(price)),
            style: baloo(46, color: TruckColors.rose),
          ),
        ),
        Text(
          '${litres(bill.millilitres)} × '
          '${price == null ? 'Rs. —' : money(price)} · '
          '${bill.milkDays} ${bill.milkDays == 1 ? 'day' : 'days'}',
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: baloo(15, color: TruckColors.teal),
        ),
      ],
    ),
  );

  Widget _rate(int? price) {
    Widget step(String key, IconData icon, String tooltip, int by) => Pressable(
      enabled: price != null && !diary.busy,
      child: IconButton(
        key: ValueKey(key),
        tooltip: tooltip,
        iconSize: 28,
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        style: IconButton.styleFrom(
          backgroundColor: TruckColors.aqua,
          foregroundColor: TruckColors.teal,
          disabledBackgroundColor: const Color(0x5519B5A5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: price == null || diary.busy
            ? null
            : () => _stepRate(price, by),
        icon: Icon(icon),
      ),
    );
    final [urdu, english] = Words.rate.split('\n');
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: 2),
    );
    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(urdu, textDirection: TextDirection.rtl, style: nastaliq(15)),
            Text(english, style: baloo(13, weight: 600)),
          ],
        ),
        Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            step('rate-down', Icons.remove, 'Lower price', -_rateStep),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: rate,
                enabled: !diary.busy,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                cursorColor: TruckColors.gold,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9.]')),
                  LengthLimitingTextInputFormatter(9),
                ],
                style: baloo(26, color: TruckColors.gold),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: TruckColors.deep,
                  prefixText: 'Rs. ',
                  prefixStyle: baloo(20, color: TruckColors.gold),
                  hintText: '200',
                  hintStyle: baloo(26, color: const Color(0x55FFC93C)),
                  errorText: rate.text.isNotEmpty && price == null
                      ? Words.invalidRate
                      : null,
                  errorMaxLines: 3,
                  errorStyle: baloo(13, color: TruckColors.gold),
                  enabledBorder: border(TruckColors.aqua),
                  disabledBorder: border(TruckColors.aqua),
                  focusedBorder: border(TruckColors.gold),
                  errorBorder: border(TruckColors.pink),
                  focusedErrorBorder: border(TruckColors.pink),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            step('rate-up', Icons.add, 'Raise price', _rateStep),
          ],
        ),
      ],
    );
  }

  Widget _recentRates() {
    final recent = diary.settlements.map((s) => s.ratePaisa).toSet().take(3);
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          for (final r in recent)
            ActionChip(
              label: Text(money(r), style: baloo(14)),
              backgroundColor: TruckColors.deep,
              side: const BorderSide(color: TruckColors.aqua),
              onPressed: diary.busy
                  ? null
                  : () => setState(() => rate.text = _rateText(r)),
            ),
        ],
      ),
    );
  }

  Widget _closingDate() {
    final [urdu, english] = Words.closingDate.split('\n');
    return OutlinedButton.icon(
      key: const ValueKey('closing-date'),
      style: OutlinedButton.styleFrom(
        foregroundColor: TruckColors.cream,
        side: const BorderSide(color: Color(0x88FFF3D6)),
        minimumSize: const Size.fromHeight(48),
      ),
      onPressed: diary.busy ? null : chooseDate,
      icon: const Icon(Icons.calendar_month_outlined, size: 20),
      label: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(urdu, textDirection: TextDirection.rtl, style: nastaliq(14)),
          Text(
            '$english: ${DateFormat('d MMM').format(end)}',
            style: baloo(14, weight: 600),
          ),
        ],
      ),
    );
  }

  Widget _missed(int days) => Pressable(
    child: Material(
      color: TruckColors.gold,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('check-missed'),
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onRecord,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            'Check first: $days ${days == 1 ? 'day' : 'days'} '
            'not recorded  →',
            textAlign: TextAlign.center,
            style: baloo(14, color: TruckColors.teal),
          ),
        ),
      ),
    ),
  );

  List<Widget> _previous() => [
    const SizedBox(height: 22),
    Text(
      Words.previous.split('\n').first,
      textDirection: TextDirection.rtl,
      style: nastaliq(18),
      semanticsLabel: Words.previous,
    ),
    Text(
      Words.previous.split('\n').last,
      textAlign: TextAlign.right,
      style: baloo(13, color: _faint),
    ),
    const SizedBox(height: 6),
    for (final s in diary.settlements)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: TruckColors.deep,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: TruckColors.aqua, width: 2),
          ),
          child: InkWell(
            key: ValueKey('hisab-${s.id}'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => receipt(s, celebrate: false),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: [
                    Text(
                      '${DateFormat('d MMM').format(s.start)} – '
                      '${DateFormat('d MMM y').format(s.end)} · '
                      '${litres(s.millilitres)}',
                      style: baloo(14, weight: 600),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            money(s.amountPaisa),
                            style: baloo(17, color: TruckColors.gold),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.check,
                          size: 18,
                          color: TruckColors.gold,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
  ];
}
