import 'package:flutter/material.dart';

import 'models.dart';

/// پالت رنگ‌های استاندارد برای آیکن دسته‌بندی‌ها
const List<Color> kCategoryColorPalette = [
  Color(0xFFE53935), // قرمز
  Color(0xFFD81B60), // صورتی تیره
  Color(0xFF8E24AA), // بنفش
  Color(0xFF5E35B1), // نیلی بنفش
  Color(0xFF3949AB), // سرمه‌ای
  Color(0xFF1E88E5), // آبی
  Color(0xFF039BE5), // آبی آسمانی
  Color(0xFF00ACC1), // فیروزه‌ای
  Color(0xFF00897B), // سبز آبی
  Color(0xFF186D55), // سبز زمردی
  Color(0xFF2E7D32), // سبز تیره
  Color(0xFF43A047), // سبز
  Color(0xFF7CB342), // سبز لیمویی
  Color(0xFFC0CA33), // زیتونی
  Color(0xFFF9A825), // زرد طلایی
  Color(0xFFFB8C00), // نارنجی
  Color(0xFFF4511E), // نارنجی تیره
  Color(0xFF6D4C41), // قهوه‌ای
  Color(0xFF546E7A), // خاکستری آبی
  Color(0xFFAD1457), // زرشکی
];

/// رنگ پیش‌فرض پیشنهادی برای هر دسته هزینه و درآمد
const Map<String, Color> kDefaultCategoryColors = {
  // هزینه‌ها (۷۰۱ تا ۷۲۷)
  '701': Color(0xFFFB8C00), // سوپری
  '702': Color(0xFF43A047), // میوه و سبزی
  '703': Color(0xFFE53935), // مواد پروتئینی
  '704': Color(0xFF1E88E5), // رفت و آمد
  '705': Color(0xFFD81B60), // آرایشی بهداشتی
  '706': Color(0xFF6D4C41), // مسکن
  '707': Color(0xFF3949AB), // تحصیلات
  '708': Color(0xFFF9A825), // قبوض
  '709': Color(0xFF8E24AA), // پوشاک
  '710': Color(0xFF00ACC1), // درمان
  '711': Color(0xFF546E7A), // خودرو
  '712': Color(0xFF00897B), // لوازم مصرفی
  '713': Color(0xFFF4511E), // سرگرمی و ورزش
  '714': Color(0xFFAD1457), // رستوران
  '715': Color(0xFF039BE5), // سفر
  '716': Color(0xFF5E35B1), // اینترنت
  '717': Color(0xFF7CB342), // پول تو جیبی
  '718': Color(0xFFD81B60), // هدایا
  '719': Color(0xFFE53935), // اقساط پرداختی
  '720': Color(0xFF00897B), // خرید اموال
  '721': Color(0xFF6D4C41), // تعمیر لوازم
  '722': Color(0xFF3949AB), // دستمزد
  '723': Color(0xFF2E7D32), // خیریه
  '724': Color(0xFF546E7A), // کارمزد بانک
  '725': Color(0xFF546E7A), // سایر هزینه‌ها
  '726': Color(0xFF8E24AA), // پذیرایی و مهمانی
  '727': Color(0xFF186D55), // پس‌انداز

  // درآمدها (۶۰۱ تا ۶۱۰)
  '601': Color(0xFF186D55), // حقوق
  '602': Color(0xFF2E7D32), // دستمزد
  '603': Color(0xFF00897B), // وجه نقد
  '604': Color(0xFF1E88E5), // یارانه
  '605': Color(0xFF00ACC1), // سود بانکی
  '606': Color(0xFF6D4C41), // اجاره مستغلات
  '607': Color(0xFFD81B60), // هدایا
  '608': Color(0xFFFB8C00), // فروش اموال
  '609': Color(0xFF5E35B1), // سایر درآمدها
  '610': Color(0xFF3949AB), // وام دریافتی
};

/// تبدیل Color به رشته هگز #RRGGBB برای ذخیره در پایگاه داده
String colorToHex(Color color) {
  final rgb = color.value & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// پارس رشته هگز (#RRGGBB یا #AARRGGBB) به Color؛ در صورت نامعتبر بودن null
Color? tryParseHexColor(String? raw) {
  if (raw == null) return null;
  final cleaned = raw.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final v = int.tryParse(cleaned, radix: 16);
    if (v != null) return Color(0xFF000000 | v);
  } else if (cleaned.length == 8) {
    final v = int.tryParse(cleaned, radix: 16);
    if (v != null) return Color(v);
  }
  return null;
}

/// رنگ پیش‌فرض هگز برای کد دسته (برای seed_data)
String defaultHexForCategoryCode(String code) {
  final c = kDefaultCategoryColors[code] ??
      kCategoryColorPalette[code.hashCode.abs() % kCategoryColorPalette.length];
  return colorToHex(c);
}

/// استخراج رنگ نهایی دسته (پشتیبانی از هگز ذخیره‌شده، کد پیش‌فرض و شاخص عددی قدیمی)
Color resolveCategoryColor(Account account) =>
    resolveCategoryColorRaw(account.color, code: account.code);

Color resolveCategoryColorRaw(String? rawColor, {String? code}) {
  final parsed = tryParseHexColor(rawColor);
  if (parsed != null) return parsed;

  if (code != null && kDefaultCategoryColors.containsKey(code)) {
    return kDefaultCategoryColors[code]!;
  }

  if (rawColor != null && rawColor.trim().isNotEmpty) {
    final idx = int.tryParse(rawColor.trim());
    if (idx != null && idx > 0) {
      return kCategoryColorPalette[(idx - 1) % kCategoryColorPalette.length];
    }
  }

  final seed = (code ?? '').isEmpty ? 0 : code.hashCode.abs();
  return kCategoryColorPalette[seed % kCategoryColorPalette.length];
}
