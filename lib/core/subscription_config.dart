/// تنظیمات اشتراک ویژه برنامه (پرداخت درون‌برنامه‌ای کافه‌بازار)
///
/// هیچ بخشی از برنامه رایگان نیست؛ همه امکانات فقط با اشتراک فعال
/// (آزمایشی یا پرداختی) در دسترس هستند.
///
/// محصولات تعریف‌شده در پیشخان بازار:
/// • [trialSku] «اشتراک آزمایشی» — یک ماه (۳۰ روز)
/// • [quarterSku] «اشتراک سه‌ماهه» — ۹۰ روز
/// • [halfYearSku] «اشتراک شش‌ماهه» — ۱۸۰ روز
/// • [yearlySku] «اشتراک سالانه» — ۳۶۵ روز
///
/// طبق مستندات بازار، وضعیت اشتراک کاربر باید با هر بار باز شدن برنامه
/// دریافت شود (SubscriptionService.init در صفحه شروع).
class SubscriptionConfig {
  static const String rsaPublicKey =
      'MIHNMA0GCSqGSIb3DQEBAQUAA4G7ADCBtwKBrwCuKX2trRsYQ3hWxuVgf+3NFkuZoF7PzF0PhlfcwaCZh3ARmupdaDZ0mkHJKjRuEWwBrHjwyDTeVFNHEpXm1X3n8whQZBEMhm4PfMGN7U92pPgAC+wkyfATij5PKACCVLTPhflAUvQmbeifhoPz5UYWKE2qGtB5Z34nhdsrSHSEcvLOizo10C3GKharVQkMQQs2YsTo10AkX6pHeA99rssbRVR94tGXC3G2SE0OAP0CAwEAAQ==';

  /// اشتراک آزمایشی یک‌ماهه بازار
  static const String trialSku = 'trial_subscription';

  /// اشتراک‌های پرداختی بازار
  static const String quarterSku = 'jibimo_subscription_3month';
  static const String halfYearSku = 'jibimo_subscription_6month';
  static const String yearlySku = 'jibimo_subscription_yearly';

  /// همه محصولات اشتراکی تعریف‌شده در پیشخان کافه‌بازار
  static const List<String> skus = [
    trialSku,
    quarterSku,
    halfYearSku,
    yearlySku,
  ];

  /// مدت اعتبار هر طرح برای نمایش تاریخ پایان روی دستگاه
  static const Map<String, Duration> durations = {
    trialSku: Duration(days: 30),
    quarterSku: Duration(days: 90),
    halfYearSku: Duration(days: 180),
    yearlySku: Duration(days: 365),
  };

  /// مدت اعتبار پیش‌فرض دوره آزمایشی رایگان بازار (۱ ماه)
  static const Duration trialDuration = Duration(days: 30);

  static String planTitle(String sku) => switch (sku) {
        trialSku => 'اشتراک آزمایشی (یک ماهه)',
        quarterSku => 'اشتراک سه‌ماهه',
        halfYearSku => 'اشتراک شش‌ماهه',
        yearlySku => 'اشتراک سالانه',
        _ => 'اشتراک آزمایشی',
      };

  static String planDescription(String sku) => switch (sku) {
        trialSku => 'دسترسی کامل به همه امکانات برنامه به مدت یک ماه — فقط یک‌بار برای هر حساب کاربری',
        quarterSku => 'دسترسی کامل به همه امکانات برنامه به مدت ۹۰ روز',
        halfYearSku => 'دسترسی کامل به همه امکانات برنامه به مدت ۱۸۰ روز',
        yearlySku => 'دسترسی کامل به همه امکانات برنامه به مدت ۳۶۵ روز',
        _ => 'دسترسی کامل به همه امکانات برنامه',
      };
}
