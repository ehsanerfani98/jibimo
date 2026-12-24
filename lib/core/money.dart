/// قالب‌بندی اعداد، مبالغ و تاریخ‌ها با کتابخانه فارسی (persian_number_utility)
///
/// - جداکننده سه‌رقمی از راست با «،» (U+060C)
/// - نمایش تمامی ارقام به صورت فارسی
/// - حفظ و نمایش اعشار در صورت وجود (بدون نمایش «.0» برای اعداد صحیح)
library;

import 'package:persian_number_utility/persian_number_utility.dart';

import 'jalali.dart';

const String kPriceSeparator = '،'; // R.string.price_seperator
const String kDecimalSeparator = '٫'; // ممیز فارسی

/// تبدیل ارقام لاتین/عربی یک رشته به ارقام فارسی
String toPersianDigits(String input) => input.toPersianDigit();

/// جدا کردن سه‌رقمی ارقام از راست با «،»، حفظ اعشار در صورت وجود و تبدیل به ارقام فارسی
String numberMask(
  dynamic value, {
  String separator = kPriceSeparator,
  int maxDecimals = 4,
}) {
  if (value == null) return '';

  if (value is num) {
    if (!value.isFinite) return '';
    return _formatNum(value, separator: separator, maxDecimals: maxDecimals);
  }

  var text = value
      .toString()
      .toEnglishDigit()
      .replaceAll(',', '')
      .replaceAll('،', '')
      .replaceAll(' ', '')
      .replaceAll('٫', '.')
      .trim();
  if (text.isEmpty) return '';

  final parsed = double.tryParse(text);
  if (parsed != null && parsed.isFinite) {
    return _formatNum(parsed, separator: separator, maxDecimals: maxDecimals);
  }

  // Fallback برای رشته‌های عددی خیلی بزرگ خارج از دقت double
  final isNegative = text.startsWith('-');
  if (isNegative) text = text.substring(1);
  final parts = text.split('.');
  final intPart = parts.first.seRagham(separator: separator);
  var fracPart = parts.length > 1 ? parts[1].replaceAll(RegExp(r'0+$'), '') : '';
  final combined = fracPart.isEmpty ? intPart : '$intPart$kDecimalSeparator$fracPart';
  final persian = combined.toPersianDigit();
  return isNegative ? '-$persian' : persian;
}

String _formatNum(
  num value, {
  required String separator,
  required int maxDecimals,
}) {
  if (value == 0) return '۰';
  final isNegative = value < 0;
  final absVal = value.abs();

  String intPart;
  String fracPart = '';

  if (absVal is int || absVal % 1 == 0) {
    intPart = absVal.truncate().toString();
  } else {
    final fixed = absVal.toStringAsFixed(maxDecimals);
    final parts = fixed.split('.');
    intPart = parts[0];
    fracPart = parts.length > 1 ? parts[1].replaceAll(RegExp(r'0+$'), '') : '';
  }

  final groupedInt = intPart.seRagham(separator: separator);
  final combined = fracPart.isEmpty ? groupedInt : '$groupedInt$kDecimalSeparator$fracPart';
  final persian = combined.toPersianDigit();
  return isNegative ? '-$persian' : persian;
}

/// نمایش مبلغ با واحد پول
String moneyLabel(num value, {String unit = '', bool group = true}) {
  final formatted = group
      ? numberMask(value)
      : amountToText(value).replaceAll('.', kDecimalSeparator).toPersianDigit();
  final safeFormatted = formatted.isEmpty ? '۰' : formatted;
  if (unit.isEmpty) return safeFormatted;
  return '$safeFormatted $unit';
}

/// نمایش علامت‌دار درآمد/هزینه
String signedMoney(num value) {
  if (value == 0) return '۰';
  final sign = value > 0 ? '+' : '-';
  return '$sign${numberMask(value.abs())}';
}

/// تبدیل ارقام فارسی/عربی به لاتین برای پردازش
String normalizeDigits(String input) => input.toEnglishDigit();

/// تبدیل رشته مبلغ (با جداکننده و ارقام فارسی/لاتین) به عدد؛ در صورت نامعتبر بودن صفر برمی‌گرداند
double parseAmount(String raw) {
  final cleaned = normalizeDigits(raw)
      .replaceAll(kPriceSeparator, '')
      .replaceAll(',', '')
      .replaceAll(' ', '')
      .trim();
  if (cleaned.isEmpty) return 0;
  final asLatin = cleaned.replaceAll(kDecimalSeparator, '.');
  return double.tryParse(asLatin) ?? 0;
}

/// رشته مبلغ لاتین برای ماشین‌حساب/ویرایش (بدون جداکننده، با حفظ اعشار در صورت وجود)
String amountToText(num value, {int maxDecimals = 4}) {
  if (value == 0) return '';
  if (value is int || value % 1 == 0) return value.truncate().toString();
  final fixed = value.toStringAsFixed(maxDecimals);
  final trimmed = fixed.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return trimmed;
}

/// تاریخ شمسی کوتاه برای محور نمودار: `۰۶/۱۵`
String shortDate(String dbDate) {
  if (dbDate.length != 8) return toPersianDigits(dbDate);
  return toPersianDigits('${dbDate.substring(4, 6)}/${dbDate.substring(6, 8)}');
}

/// نام ماه و سال از تاریخ پایگاه: `تیر ۱۴۰۵`
String monthYearLabel(String dbDate) {
  if (dbDate.length != 8) return toPersianDigits(dbDate);
  final d = JalaliDate.fromDb(dbDate);
  return toPersianDigits('${d.monthName} ${d.year}');
}

/// نام کامل تاریخ برای فهرست‌ها: `۱۵ تیر ۱۴۰۵`
String fullDateLabel(String dbDate) {
  if (dbDate.length != 8) return toPersianDigits(dbDate);
  final d = JalaliDate.fromDb(dbDate);
  return toPersianDigits('${d.day} ${d.monthName} ${d.year}');
}
