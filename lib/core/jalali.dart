/// تقویم شمسی (جلالی) — پیاده‌سازی معادل jalaali-js (الگوریتم ۳۳ ساله)
///
/// نسخه اندروید از کلاس داخلی `SolarCalendar` در `Utilities` استفاده می‌کند که
/// تبدیل میلادی→شمسی را با قاعده ساده‌شده `%4` انجام می‌دهد و تبدیل برعکس آن
/// ناقص است (خروجی رشته خالی). این پیاده‌سازی الگوریتم دقیق jalaali را دارد تا
/// تبدیل دوطرفه (برای انتخاب تاریخ و گزارش‌ها) ممکن باشد.
library;

import 'package:persian_number_utility/persian_number_utility.dart';

import 'constants.dart';

/// سال‌های آغاز قاعده ۳۳ ساله
const List<int> _breaks = [
  -61, 9, 38, 199, 426, 686, 756, 818, 1111, 1181, 1210,
  1635, 2060, 2097, 2192, 2262, 2324, 2394, 2456, 3178,
];

int _div(int a, int b) => a ~/ b;
int _mod(int a, int b) => a - _div(a, b) * b;

class JalaliDate {
  const JalaliDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  /// شنبه = ۰ … جمعه = ۶ (مطابق DayOfWeek نسخه اصلی)
  int get weekDayIndex {
    final g = toGregorian();
    // Dart: Monday=1 … Sunday=7 → شنبه=۶
    return (g.weekday + 1) % 7;
  }

  String get weekDayName => kWeekDays[weekDayIndex];

  String get monthName => kJalaliMonths[month - 1];

  /// قالب پایگاه داده (ارقام لاتین برای مقایسه و مرتب‌سازی SQL): `14050615`
  String toDb() => '$year${_two(month)}${_two(day)}';

  /// قالب نمایش با ارقام فارسی: `۱۴۰۵/۰۶/۱۵`
  String toDisplay() => '$year/${_two(month)}/${_two(day)}'.toPersianDigit();

  DateTime toGregorian() {
    final g = toGregorianDate(year, month, day);
    return DateTime(g.$1, g.$2, g.$3);
  }

  static JalaliDate fromDb(String db) {
    final clean = db.toEnglishDigit().replaceAll('/', '');
    return JalaliDate(
      int.parse(clean.substring(0, 4)),
      int.parse(clean.substring(4, 6)),
      int.parse(clean.substring(6, 8)),
    );
  }

  /// تاریخ‌های `yyyy/mm/dd` یا `yyyymmdd` با ارقام فارسی یا لاتین پذیرفته می‌شوند.
  static JalaliDate? tryParse(String value) {
    final clean = value.toEnglishDigit().replaceAll('/', '').replaceAll('-', '').trim();
    if (clean.length != 8 || int.tryParse(clean) == null) return null;
    final y = int.parse(clean.substring(0, 4));
    final m = int.parse(clean.substring(4, 6));
    final d = int.parse(clean.substring(6, 8));
    if (m < 1 || m > 12 || d < 1 || d > jalaliMonthLength(y, m)) return null;
    return JalaliDate(y, m, d);
  }

  @override
  bool operator ==(Object other) =>
      other is JalaliDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toDisplay();
}

String _two(int n) => n.toString().padLeft(2, '0');

/// تعداد روزهای ماه شمسی
int jalaliMonthLength(int year, int month) {
  if (month <= 6) return 31;
  if (month <= 11) return 30;
  return isJalaliLeap(year) ? 30 : 29;
}

/// کبیسه بودن سال شمسی — true وقتی leap === 0
bool isJalaliLeap(int year) => _jalCalLeap(year) == 0;

int _jalCalLeap(int jy) {
  var jp = _breaks[0];
  var jump = 0;
  var n = 0;

  for (var i = 1; i < _breaks.length; i++) {
    final jm = _breaks[i];
    jump = jm - jp;
    if (jy < jm) break;
    jp = jm;
  }
  n = jy - jp;

  if (jump - n < 6) n = n - jump + _div(jump + 4, 33) * 33;
  var leap = _mod(_mod(n + 1, 33) - 1, 4);
  if (leap == -1) leap = 4;
  return leap;
}

/// محاسبات سال: سال میلادی شروع سال شمسی، روز مارسِ نوروز و کبیسه
class _JalCal {
  const _JalCal({required this.gy, required this.march, required this.leap});

  final int gy;
  final int march;
  final int leap;
}

_JalCal _jalCal(int jy, {bool withoutLeap = false}) {
  final gy = jy + 621;
  var leapJ = -14;
  var jp = _breaks[0];
  var jump = 0;
  var n = 0;

  for (var i = 1; i < _breaks.length; i++) {
    final jm = _breaks[i];
    jump = jm - jp;
    if (jy < jm) break;
    leapJ = leapJ + _div(jump, 33) * 8 + _div(_mod(jump, 33), 4);
    jp = jm;
  }
  n = jy - jp;

  leapJ = leapJ + _div(n, 33) * 8 + _div(_mod(n, 33) + 3, 4);
  if (_mod(jump, 33) == 4 && jump - n == 4) leapJ++;

  final leapG = _div(gy, 4) - _div((_div(gy, 100) + 1) * 3, 4) - 150;
  final march = 20 + leapJ - leapG;

  if (withoutLeap) return _JalCal(gy: gy, march: march, leap: 0);

  if (jump - n < 6) n = n - jump + _div(jump + 4, 33) * 33;
  var leap = _mod(_mod(n + 1, 33) - 1, 4);
  if (leap == -1) leap = 4;
  return _JalCal(gy: gy, march: march, leap: leap);
}

/// روز ژولینی تاریخ میلادی (g2d)
int _gregorianToJdn(int gy, int gm, int gd) {
  var d = _div((gy + _div(gm - 8, 6) + 100100) * 1461, 4) +
      _div(153 * _mod(gm + 9, 12) + 2, 5) +
      gd -
      34840408;
  d = d - _div(_div(gy + 100100 + _div(gm - 8, 6), 100) * 3, 4) + 752;
  return d;
}

/// روز ژولینی → میلادی (d2g)
(int, int, int) _jdnToGregorian(int jdn) {
  var j = 4 * jdn + 139361631;
  j = j + _div(_div(4 * jdn + 183187720, 146097) * 3, 4) * 4 - 3908;
  final i = _div(_mod(j, 1461), 4) * 5 + 308;
  final gd = _div(_mod(i, 153), 5) + 1;
  final gm = _mod(_div(i, 153), 12) + 1;
  final gy = _div(j, 1461) - 100100 + _div(8 - gm, 6);
  return (gy, gm, gd);
}

/// شمسی → روز ژولینی (j2d)
int _jalaliToJdn(int jy, int jm, int jd) {
  final r = _jalCal(jy, withoutLeap: true);
  return _gregorianToJdn(r.gy, 3, r.march) +
      (jm - 1) * 31 -
      _div(jm, 7) * (jm - 7) +
      jd -
      1;
}

/// میلادی → شمسی (d2j)
JalaliDate gregorianToJalali(int gy, int gm, int gd) {
  final jdn = _gregorianToJdn(gy, gm, gd);
  final g = _jdnToGregorian(jdn);
  var jy = g.$1 - 621;
  final r = _jalCal(jy);
  final jdn1f = _gregorianToJdn(g.$1, 3, r.march);
  var k = jdn - jdn1f;

  if (k >= 0) {
    if (k <= 185) {
      return JalaliDate(jy, 1 + _div(k, 31), _mod(k, 31) + 1);
    }
    k -= 186;
  } else {
    jy -= 1;
    k += 179;
    if (r.leap == 1) k += 1;
  }
  return JalaliDate(jy, 7 + _div(k, 30), _mod(k, 30) + 1);
}

/// شمسی → میلادی (toGregorian) به صورت سه‌تایی (سال، ماه، روز)
(int, int, int) toGregorianDate(int jy, int jm, int jd) =>
    _jdnToGregorian(_jalaliToJdn(jy, jm, jd));

/// شمسی → میلادی به شکل DateTime
DateTime jalaliToGregorian(int jy, int jm, int jd) {
  final g = toGregorianDate(jy, jm, jd);
  return DateTime(g.$1, g.$2, g.$3);
}

/// تاریخ امروز شمسی
JalaliDate todayJalali() {
  final now = DateTime.now();
  return gregorianToJalali(now.year, now.month, now.day);
}

/// قالب نمایشی امروز: `۱۴۰۵/۰۶/۱۵`
String todayJalaliString() => todayJalali().toDisplay();

/// تاریخ امروز به شکل پایگاه داده: `14050615`
String todayJalaliDb() => todayJalali().toDb();

/// قالب زمان مطابق نسخه اصلی: `HH:mm`
String nowTimeString([DateTime? time]) {
  final t = time ?? DateTime.now();
  return '${_two(t.hour)}:${_two(t.minute)}';
}

/// آغاز هفته شمسی (شنبه)
JalaliDate weekStartJalali() {
  final today = todayJalali();
  final days = today.weekDayIndex;
  if (days == 0) return today;
  final g = today.toGregorian().subtract(Duration(days: days));
  return gregorianToJalali(g.year, g.month, g.day);
}

/// آغاز ماه جاری: `1405/06/01`
String currentMonthStart() {
  final t = todayJalali();
  return '${t.year}/${_two(t.month)}/01';
}

/// آغاز سال جاری: `1405/01/01`
String currentYearStart() {
  final t = todayJalali();
  return '${t.year}/01/01';
}

/// افزودن روز به تاریخ میلادی
DateTime jalaliAddDays(DateTime date, int days) => date.add(Duration(days: days));

/// اختلاف روزهای شمسی
int jalaliDiffDays(JalaliDate a, JalaliDate b) =>
    a.toGregorian().difference(b.toGregorian()).inDays;
