/// تنظیمات اشتراک ویژه برنامه (پرداخت درون‌برنامه‌ای کافه‌بازار)
///
/// برای فعال‌سازی واقعی:
/// ۱) کلید RSA برنامه را از پنل پیشخان بازار (بخش «پرداخت درون‌برنامه‌ای») کپی کنید
///    و به‌جای مقدار زیر قرار دهید.
/// ۲) در همان بخش سه محصول اشتراکی با شناسه‌های [skus] بسازید
///    (سه‌ماهه، شش‌ماهه و سالانه).
///
/// دوره رایگان یک‌ماهه محصول پرداختی نیست و بدون بازار، داخل خود برنامه
/// یک‌بار برای هر دستگاه فعال می‌شود (رفتار در [SubscriptionService.activateTrial]).
class SubscriptionConfig {
  static const String rsaPublicKey = 'RSA_PUBLIC_KEY';

  /// دوره رایگان یک‌ماهه — درون‌برنامه‌ای، بدون پرداخت، یک‌بار برای هر دستگاه
  static const String trialSku = 'jibimo_trial_monthly';

  /// اشتراک‌های پرداختی بازار
  static const String quarterSku = 'jibimo_subscription_3month';
  static const String halfYearSku = 'jibimo_subscription_6month';
  static const String yearlySku = 'jibimo_subscription_yearly';

  /// محصولات اشتراکی تعریف‌شده در پنل کافه‌بازار (دوره رایگان شامل آن‌ها نیست)
  static const List<String> skus = [quarterSku, halfYearSku, yearlySku];

  /// مدت اعتبار هر طرح برای نمایش تاریخ پایان روی دستگاه
  static const Map<String, Duration> durations = {
    trialSku: Duration(days: 30),
    quarterSku: Duration(days: 90),
    halfYearSku: Duration(days: 180),
    yearlySku: Duration(days: 365),
  };

  static String planTitle(String sku) => switch (sku) {
        trialSku => 'دوره رایگان یک‌ماهه',
        quarterSku => 'اشتراک سه‌ماهه',
        halfYearSku => 'اشتراک شش‌ماهه',
        yearlySku => 'اشتراک سالانه',
        _ => sku,
      };

  static String planDescription(String sku) => switch (sku) {
        trialSku => '۳۰ روز دسترسی کامل به امکانات برنامه، بدون نیاز به پرداخت',
        quarterSku => 'دسترسی کامل به امکانات برنامه به مدت سه ماه',
        halfYearSku => 'دسترسی کامل به امکانات برنامه به مدت شش ماه',
        yearlySku => 'دسترسی کامل به امکانات برنامه به مدت یک سال با تخفیف',
        _ => '',
      };
}
