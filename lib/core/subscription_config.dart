/// تنظیمات اشتراک ویژه برنامه (پرداخت درون‌برنامه‌ای کافه‌بازار)
///
/// برای فعال‌سازی واقعی:
/// ۱) کلید RSA برنامه را از پنل پیشخان بازار (بخش «پرداخت درون‌برنامه‌ای») کپی کنید
///    و به‌جای مقدار زیر قرار دهید.
/// ۲) در همان بخش محصولات اشتراکی با شناسه‌های زیر بسازید (یا شناسه‌ها را عوض کنید).
class SubscriptionConfig {
  static const String rsaPublicKey = 'RSA_PUBLIC_KEY';

  static const String monthlySku = 'poolamo_subscription_monthly';
  static const String yearlySku = 'poolamo_subscription_yearly';

  static const List<String> skus = [monthlySku, yearlySku];

  /// مدت اعتبار هر اشتراک برای نمایش تاریخ پایان روی دستگاه
  static const Map<String, Duration> durations = {
    monthlySku: Duration(days: 30),
    yearlySku: Duration(days: 365),
  };

  static String planTitle(String sku) => switch (sku) {
        monthlySku => 'اشتراک ماهانه',
        yearlySku => 'اشتراک سالانه',
        _ => sku,
      };

  static String planDescription(String sku) => switch (sku) {
        monthlySku => 'دسترسی کامل به امکانات برنامه به مدت یک ماه',
        yearlySku => 'دسترسی کامل به امکانات برنامه به مدت یک سال با تخفیف',
        _ => '',
      };
}
