/// کلیدواژه‌های پردازش پیامک — عیناً از strings.xml نسخه اندروید
/// (sms_bill_keys_2/3، sms_bank_filter_keys_1..4، sms_bank_income_key_1/2،
/// sms_bank_outcome_key_1..6، sms_bank_account_key_0..16،
/// sms_bank_account_card_key_1..3، sms_bill_keys_service)
library;

class SmsKeys {
  /// تشخیص پیامک قبض (هر دو گروه بایدpresent باشند)
  static const List<String> billKeysA = [
    'شناسه قبض',
    'ش.ق',
    'ش ق',
    'ش . ق',
  ];

  static const List<String> billKeysB = [
    'شناسه پرداخت',
    'ش.پ',
    'ش پ',
    'ش . پ',
  ];

  /// کلیدواژه‌هایی که پیامک را «غیر بانکی» می‌کنند
  static const List<String> filterKeys = [
    // sms_bank_filter_keys_1
    'ورود', 'خوش آمدید', 'سررسید', 'ایرانسل', 'رایتل', 'همراه اول', 'بیمه', 'کارگزاری',
    // sms_bank_filter_keys_2
    'مبلغ قابل پرداخت', 'جامع', 'سوالات', 'سؤالات', 'قیمت', 'شناسه تایید',
    'شناسه تأیید', 'سفارش', 'مقالات', 'کتاب', 'کتب', 'آموزشی',
    // sms_bank_filter_keys_3
    'irancell', 'Irancell', 'rightel', 'mci.ir',
    // sms_bank_filter_keys_4
    'احراز هویت',
  ];

  /// کلیدواژه‌های دریافت (واریز)
  static const List<String> incomeKeys = ['واریز', 'نشست'];

  /// کلیدواژه‌های پرداخت (برداشت)
  static const List<String> outcomeKeys = ['برداشت', 'خرید', 'کسراز', 'POS', 'pos', 'پرید'];

  /// کلیدواژه خاص «انتقال+کارمزد»
  static const String specialOutcomeKey = 'انتقال+کارمزد';

  /// کلیدواژه‌های شماره حساب (sms_bank_account_key_0..16)
  static const List<String> accountKeys = [
    'حساب', 'واریز به', 'واریزبه', 'برداشت از', 'برداشت از حساب',
    'برداشت ازحساب', 'واریز به حساب', 'واریزبه حساب', 'به حساب', 'به سپرده',
    'سپرده', 'واریز', 'برداشت', 'کسر از', 'کسراز', 'از', 'به',
  ];

  /// کلیدواژه‌های شماره کارت
  static const List<String> cardKeys = ['کارت', 'خرید با کارت', 'خریدباکارت'];

  /// انواع خدمت قبض — sms_bill_keys_service (اندیس = رقم نوع قبض)
  static const List<String> billServiceTypes = [
    'آب', // 1
    'برق', // 2
    'گاز', // 3
    'تلفن ثابت', // 4
    'تلفن همراه', // 5
    'شهرداری ها', // 6
    'سازمان مالیات', // 7
    'جرایم راهنمایی و رانندگی', // 8
  ];

  /// نام‌های خدمت قبض برای نمایش
  static const Map<String, int> billColors = {
    'آب': 0xFF80D8FF,
    'برق': 0xFFFFCC00,
    'گاز': 0xFF125688,
    'تلفن ثابت': 0xFF822D92,
    'تلفن همراه': 0xFF0D9771,
    'شهرداری ها': 0xFF0D9771,
    'سازمان مالیات': 0xFF0D9771,
    'جرایم راهنمایی و رانندگی': 0xFF0D9771,
    'سایر': 0xFF0D9771,
  };
}

/// کلیدواژه‌های «رمز/تأیید» که پیامک را غیر بانکی می‌کنند
const List<String> kPasswordKeys = [
  'رمز پویا',
  'رمز',
  'تایید',
  'تأیید',
  'کد تأییدیه',
  'کدتأییدیه',
  'کد تأیید',
  'کدتایید',
  'رمز یکبار مصرف',
  'رمزیکبارمصرف',
  'کد تاییدیه',
  'کدتاییدیه',
  'کد تایید',
  'کدتایید',
];
