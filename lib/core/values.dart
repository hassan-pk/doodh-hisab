export 'calculations.dart';
import 'package:intl/intl.dart';

String litres(int ml, {bool fractions = false}) {
  if (fractions) {
    const labels = {0: '', 250: '¼', 500: '½', 750: '¾'};
    final whole = ml ~/ 1000;
    final part = ml % 1000;
    return '${whole == 0 && part != 0 ? '' : whole.toString()}${labels[part] ?? ''} L';
  }
  return '${NumberFormat('0.##').format(ml / 1000)} L';
}

String money(int paisa) =>
    'Rs. ${NumberFormat(paisa % 100 == 0 ? '#,##0' : '#,##0.00').format(paisa / 100)}';
String dateLabel(DateTime d) => DateFormat('d MMM y').format(d);
const _urduMonths = [
  'جنوری',
  'فروری',
  'مارچ',
  'اپریل',
  'مئی',
  'جون',
  'جولائی',
  'اگست',
  'ستمبر',
  'اکتوبر',
  'نومبر',
  'دسمبر',
];
const _urduDays = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
String monthLabel(DateTime d) =>
    '${_urduMonths[d.month - 1]} ${d.year}\n${DateFormat('MMMM y').format(d)}';
String dayLabel(DateTime d) =>
    '${_urduDays[d.weekday - 1]}، ${d.day} ${_urduMonths[d.month - 1]}\n${DateFormat('EEE, d MMM').format(d)}';

abstract final class Words {
  static const appName = 'Doodh Hisab';
  static const next = 'اگلا\nNext';
  static const start = 'شروع کریں\nStart';
  static const skip = 'بعد میں\nSkip';
  static const guideToday =
      'ایک بار دبائیں، دودھ محفوظ\nOne tap saves today’s milk';
  static const guideTodayHint =
      'غلط مقدار ہو تو دوسری مقدار دبائیں\nTap another quantity to change it';
  static const guideRecord = 'پرانا ریکارڈ بھی دیکھیں\nSee your milk diary';
  static const guideRecordHint =
      'دن پر دبائیں اور مقدار بدلیں\nTap a day to change the milk';
  static const guideHisab =
      'قیمت لکھیں، حساب تیار\nEnter the price. See the bill';
  static const guideHisabHint =
      'پیسے دے کر حساب بند کریں\nAfter paying, close the Hisab';
  static const guideStep = 'رہنمائی · Step';
  static const litre = 'لیٹر';
  static const appTitle = 'دودھ حساب\nDoodh Hisab';
  static const recordQuantity = 'دودھ درج کریں · Record milk';
  static const lessMilk = 'چوتھائی لیٹر کم · Less milk';
  static const moreMilk = 'چوتھائی لیٹر زیادہ · More milk';
  static const previousMonth = 'پچھلا مہینہ · Previous month';
  static const nextMonth = 'اگلا مہینہ · Next month';
  static const aboutTooltip = 'دودھ حساب کے بارے میں · About';
  static const illustrationLabel =
      'A friendly milkman bringing fresh milk in the morning';
  static const today = 'آج\nToday';
  static const record = 'ریکارڈ\nRecord';
  static const hisab = 'حساب\nHisab';
  static const heading = 'آج کا دودھ\nToday’s milk';
  static const tap = 'کتنا دودھ آیا؟\nTap a quantity';
  static const change = 'بدلیں\nChange';
  static const noMilk = 'دودھ نہیں آیا\nNo milk · 0 L';
  static const other = 'اور مقدار\nOther';
  static const since = 'پچھلے حساب کے بعد\nSince last Hisab';
  static const saved = 'آج محفوظ ہو گیا\nSaved today';
  static const choose = 'کتنا دودھ؟\nMilk quantity';
  static const done = 'ہو گیا\nDone';
  static const cancel = 'واپس\nCancel';
  static const paid = 'ادا ہو گیا\nPaid';
  static const close = 'ادا کر دیا — حساب بند کریں\nPaid — Close Hisab';
  static const confirm = 'حساب بند کریں؟\nClose this Hisab?';
  static const rate = 'ایک لیٹر کی قیمت\n1 litre price';
  static const totalMilk = 'کل دودھ\nTotal milk';
  static const toPay = 'ادا کرنے ہیں\nTo pay';
  static const previous = 'پچھلے حساب\nPrevious Hisab';
  static const clear = 'حساب صاف ہے!\nAll paid';
  static const empty = 'دودھ کا ریکارڈ شروع کریں\nStart your milk diary';
  static const emptyHint = 'آج کی مقدار پر دبائیں\nTap a quantity on Today';
  static const unrecorded = 'درج کریں\nTap to record';
  static const milkDays = 'دودھ والے دن\nDays with milk';
  static const total = 'کل مقدار\nTotal';
  static const closingDate = 'آخری تاریخ\nClosing date';
  static const closed = 'بند حساب\nPaid period';
  static const closedWarning =
      'یہ دن ادا ہو چکا ہے۔ پرانا حساب نہیں بدلے گا۔\nThis day is paid. The saved Hisab stays the same.';
  static const editAnyway = 'اس دن کی مقدار بدلیں\nChange this day';
  static const error =
      'محفوظ نہیں ہو سکا، دوبارہ کوشش کریں\nCould not save. Try again.';
  static const loadError = 'ریکارڈ نہیں کھل سکا\nCould not open your diary';
  static const retry = 'دوبارہ کوشش کریں\nTry again';
  static const invalidRate = 'قیمت لکھیں، مثلاً 200 · Enter a price';
  static const about = 'روز کا دودھ، آسان حساب\nOffline · Private · No ads';
  static const paidOn = 'ادائیگی کی تاریخ\nPaid on';
  static const offline = 'ریکارڈ اسی فون پر محفوظ ہے\nSaved on this phone';
  static const success = 'حساب بند ہو گیا ✓\nHisab closed';
}
