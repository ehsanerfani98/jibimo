/// تنظیمات اشتراک ویژه برنامه (پرداخت درون‌برنامه‌ای کافه‌بازار)
///
/// برای فعال‌سازی واقعی:
/// ۱) کلید RSA برنامه از پنل پیشخان بازار در [rsaPublicKey] قرار داده شده است. ✅
/// ۲) در بخش «پرداخت درون‌برنامه‌ای» پنل، سه محصول اشتراکی با شناسه‌های [skus]
///    بسازید (سه‌ماهه، شش‌ماهه و سالانه).
/// ۳) برای «۱ ماه رایگان»: پس از تعریف اولین محصول اشتراکی، قابلیت
///    «اشتراک آزمایشی» در پنل فعال می‌شود؛ آن را با مدت ۳۰ روز فعال کنید.
///    دوره آزمایشی به‌صورت خودکار روی همه محصولات اشتراکی اعمال می‌شود و
///    فقط برای کاربرانی که تاکنون هیچ اشتراکی از برنامه نداشته‌اند یک‌بار فعال است.
/// ۴) اگر در لیست محصولات پنل، شناسه محصول «اشتراک آزمایشی» نمایش داده شد،
///    آن را در [trialSku] قرار دهید (اختیاری — کد برای هر اشتراک با شناسه
///    ناشناخته به‌صورت پیش‌فرض ۳۰ روز اعتبار در نظر می‌گیرد).
///
/// طبق مستندات بازار، وضعیت اشتراک کاربر باید با هر بار باز شدن برنامه
/// دریافت شود (SubscriptionService.init در صفحه شروع) و در صورت وجود
/// اشتراک آزمایشی، خدمت مربوطه ارائه شود.
class SubscriptionConfig {
  static const String rsaPublicKey =
      'MIHNMA0GCSqGSIb3DQEBAQUAA4G7ADCBtwKBrwCuKX2trRsYQ3hWxuVgf+3NFkuZoF7PzF0PhlfcwaCZh3ARmupdaDZ0mkHJKjRuEWwBrHjwyDTeVFNHEpXm1X3n8whQZBEMhm4PfMGN7U92pPgAC+wkyfATij5PKACCVLTPhflAUvQmbeifhoPz5UYWKE2qGtB5Z34nhdsrSHSEcvLOizo10C3GKharVQkMQQs2YsTo10AkX6pHeA99rssbRVR94tGXC3G2SE0OAP0CAwEAAQ==';

  /// اشتراک‌های پرداختی بازار
  static const String quarterSku = 'jibimo_subscription_3month';
  static const String halfYearSku = 'jibimo_subscription_6month';
  static const String yearlySku = 'jibimo_subscription_yearly';

  /// شناسه محصول «اشتراک آزمایشی» بازار — پس از فعال‌سازی قابلیت در پنل،
  /// شناسه‌ای که بازار می‌سازد را اینجا قرار دهید (اختیاری).
  static const String trialSku = '';

  /// محصولات اشتراکی تعریف‌شده در پنل کافه‌بازار
  static const List<String> skus = [quarterSku, halfYearSku, yearlySku];

  /// مدت اعتبار هر طرح پرداختی برای نمایش تاریخ پایان روی دستگاه
  static const Map<String, Duration> durations = {
    quarterSku: Duration(days: 90),
    halfYearSku: Duration(days: 180),
    yearlySku: Duration(days: 365),
  };

  /// مدت اعتبار پیش‌فرض دوره آزمایشی رایگان بازار (۱ ماه)
  static const Duration trialDuration = Duration(days: 30);

  static String planTitle(String sku) => switch (sku) {
        quarterSku => 'اشتراک سه‌ماهه',
        halfYearSku => 'اشتراک شش‌ماهه',
        yearlySku => 'اشتراک سالانه',
        _ => 'اشتراک آزمایشی رایگان',
      };

  static String planDescription(String sku) => switch (sku) {
        quarterSku => 'دسترسی کامل به امکانات برنامه به مدت سه ماه',
        halfYearSku => 'دسترسی کامل به امکانات برنامه به مدت شش ماه',
        yearlySku => 'دسترسی کامل به امکانات برنامه به مدت یک سال با تخفیف',
        _ => 'دوره آزمایشی رایگان بازار — فقط یک‌بار برای هر حساب کاربری',
      };
}
