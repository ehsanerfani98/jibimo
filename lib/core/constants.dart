/// ثابت‌های دامنه برنامه — عیناً از کلاس‌های Global و منابع رشته‌ای نسخه اندروید
/// استخراج شده‌اند (مهندسی معکوس).
library;

/// گروه‌های حساب (Accounts.AccountType = 1)
class AccGroups {
  static const int currentAssets = 1; // دارایی‌های جاری
  static const int nonCurrentAssets = 2; // دارایی‌های غیرجاری
  static const int debts = 3; // بدهی
  static const int capital = 5; // سرمایه
  static const int incomes = 6; // درآمد‌ها
  static const int outcomes = 7; // هزینه‌ها

  static const Map<int, String> titles = {
    currentAssets: 'دارایی‌های جاری',
    nonCurrentAssets: 'دارایی‌های غیرجاری',
    debts: 'بدهی',
    capital: 'سرمایه',
    incomes: 'درآمدها',
    outcomes: 'هزینه‌ها',
  };
}

/// حساب‌های اصلی (Accounts.AccountType = 2) — کدهای سه‌رقمی نسخه اصلی
class AccCodes {
  static const String cash = '101'; // حساب‌های نقدی
  static const String bank = '102'; // حساب‌های بانکی
  static const String debtors = '103'; // بدهکاران
  static const String goldCoin = '104'; // سکه
  static const String currency = '105'; // ارز
  static const String gold = '106'; // طلا
  static const String property = '201'; // اموال
  static const String securities = '202'; // سهام و اوراق بهادار
  static const String creditors = '301'; // بستانکاران
  static const String loans = '302'; // وام‌ها
  static const String capital = '501'; // سرمایه
  static const String opening = '509'; // افتتاحیه

  static const Map<String, String> titles = {
    cash: 'حساب‌های نقدی',
    bank: 'حساب‌های بانکی',
    debtors: 'بدهکاران',
    goldCoin: 'سکه',
    currency: 'ارز',
    gold: 'طلا',
    property: 'اموال',
    securities: 'سهام و اوراق بهادار',
    creditors: 'بستانکاران',
    loans: 'وام‌ها',
    capital: 'سرمایه',
    opening: 'افتتاحیه',
  };

  /// حساب‌های دارایی (طرف حساب پیش‌فرض در ثبت عملیات)
  static const List<String> assetAccounts = [
    cash,
    bank,
    debtors,
    goldCoin,
    currency,
    gold,
    property,
    securities,
  ];
}

/// کدهای ویژه‌ای که منطق برنامه به آن‌ها وابسته است
class SpecialCodes {
  static const String payment = '719'; // اقساط پرداختی
  static const String buyAssets = '720'; // خرید اموال
  static const String saleAssets = '608'; // فروش اموال
  static const String otherIncome = '609'; // سایر درآمدها
  static const String otherOutcome = '725'; // سایر هزینه‌ها
  static const String loan = '610'; // وام دریافتی
  static const String defaultWalletDetail = '2310'; // کیف پول پیش‌فرض
  static const String defaultWalletTitle = 'کیف پول';
}

/// یک دسته‌بندی (حساب معین) با کد، عنوان، آیکن و توضیح
class CategoryDef {
  const CategoryDef({
    required this.code,
    required this.title,
    required this.icon,
    required this.explanation,
    this.sort = 0,
  });

  final String code;
  final String title;
  final String icon; // نام فایل در assets/icons بدون پسوند
  final String explanation;
  final int sort;
}

/// ۲۷ دسته هزینه پیش‌فرض (کد ۷۰۱ تا ۷۲۷) — از Global.fillFirstGroupImageAndTitle
const List<CategoryDef> kOutcomeCategories = [
  CategoryDef(code: '701', title: 'سوپری', icon: 'food', explanation: 'خریدهای سوپری، لبنیات، مواد غذایی، شوینده‌ها و لوازم مصرفی منزل'),
  CategoryDef(code: '702', title: 'میوه و سبزی', icon: 'vegetables', explanation: 'انواع میوه و سبزی'),
  CategoryDef(code: '703', title: 'مواد پروتئینی', icon: 'butcher', explanation: 'گوشت، مرغ، ماهی، سوسیس، کالباس و ....'),
  CategoryDef(code: '704', title: 'رفت و آمد', icon: 'traffic', explanation: 'هزینه تاکسی، سرویس، پیک، اتوبوس، مترو و ....'),
  CategoryDef(code: '705', title: 'آرایشی بهداشتی', icon: 'cosmetics', explanation: 'لوازم آرایش، انواع کرم و ادکلن'),
  CategoryDef(code: '706', title: 'مسکن', icon: 'home', explanation: 'اجاره منزل، هزینه‌های نگهداری و تعمیرات منزل، شارژ آپارتمان و ....'),
  CategoryDef(code: '707', title: 'تحصیلات', icon: 'education', explanation: 'شهریه مدارس، دانشگاه، کلاس‌های فوق برنامه، کتاب و ....'),
  CategoryDef(code: '708', title: 'قبوض', icon: 'bills', explanation: 'قبوض آب، برق، گاز، تلفن'),
  CategoryDef(code: '709', title: 'پوشاک', icon: 'clothes', explanation: 'خرید پوشاک، کیف، کفش، ساعت، عینک و بدلیجات'),
  CategoryDef(code: '710', title: 'درمان', icon: 'drugs', explanation: 'ویزیت پزشکان، دارو، دندانپزشکی، بیمارستانی و درمانی'),
  CategoryDef(code: '711', title: 'خودرو', icon: 'car', explanation: 'نگهداری و تعمیر خودرو، روغن، بنزین، عوارض، بیمه و ....'),
  CategoryDef(code: '712', title: 'لوازم مصرفی', icon: 'kitchen_utensils', explanation: 'سایر ابزار و لوازم منزل بجز مواد خوراکی و اموال'),
  CategoryDef(code: '713', title: 'سرگرمی و ورزش', icon: 'fun', explanation: 'سینما، تئاتر، باشگاه ورزشی، لوازم ورزشی، فیلم و بازی ....'),
  CategoryDef(code: '714', title: 'رستوران', icon: 'restaurant', explanation: 'رستوران، کافی‌شاپ، فست‌فود و غذای آماده ....'),
  CategoryDef(code: '715', title: 'سفر', icon: 'travel', explanation: 'بلیت، تور، بازدید و هزینه‌های سفر'),
  CategoryDef(code: '716', title: 'اینترنت', icon: 'internet', explanation: 'آبونمان اینترنت و هزینه‌های اشتراک'),
  CategoryDef(code: '717', title: 'پول تو جیبی', icon: 'wallet', explanation: 'پول توجیبی اعضای خانواده'),
  CategoryDef(code: '718', title: 'هدایا', icon: 'giftbox', explanation: 'خرید هدایا به مناسبت‌های مختلف'),
  CategoryDef(code: '719', title: 'اقساط پرداختی', icon: 'card_payment', explanation: 'پرداخت اقساط وام یا خریدهای اقساطی'),
  CategoryDef(code: '720', title: 'خرید اموال', icon: 'assets', explanation: 'خرید خانه، خودرو، طلا و جواهرات، لوازم برقی، موبایل، فرش ....'),
  CategoryDef(code: '721', title: 'تعمیر لوازم', icon: 'repairs', explanation: 'تعمیر و نگهداری لوازم برقی، الکترونیکی و سایر کالاهای سرمایه‌ای'),
  CategoryDef(code: '722', title: 'دستمزد', icon: 'hand_payment', explanation: 'دستمزد کارکنان یا کارگران روزمزد'),
  CategoryDef(code: '723', title: 'خیریه', icon: 'charity', explanation: 'پرداخت به مؤسسات خیریه و مشارکت در مراسم'),
  CategoryDef(code: '724', title: 'کارمزد بانک', icon: 'bank_interest', explanation: 'کلیه هزینه‌های بانکی اعم از کارمزد و جرایم'),
  CategoryDef(code: '725', title: 'سایر هزینه‌ها', icon: 'other_expenses', explanation: 'هزینه‌هایی که در دسته‌بندی‌ها پیش‌بینی نشده', sort: 30),
  CategoryDef(code: '726', title: 'پذیرایی و مهمانی', icon: 'party', explanation: ''),
  CategoryDef(code: '727', title: 'پس‌انداز', icon: 'savings_box', explanation: ''),
];

/// ۱۰ دسته درآمد پیش‌فرض (کد ۶۰۱ تا ۶۱۰) — از Global.fillSecondGroupImageAndTitle
const List<CategoryDef> kIncomeCategories = [
  CategoryDef(code: '601', title: 'حقوق', icon: 'money_bag', explanation: 'حقوق ماهیانه'),
  CategoryDef(code: '602', title: 'دستمزد', icon: 'hand_money', explanation: 'دستمزد و انعامی که بابت خدمات حاصل می‌گردد'),
  CategoryDef(code: '603', title: 'وجه نقد', icon: 'cash', explanation: 'برداشت از صندوق محل کار، دریافت مساعده و ....'),
  CategoryDef(code: '604', title: 'یارانه', icon: 'subsidy', explanation: ''),
  CategoryDef(code: '605', title: 'سود بانکی', icon: 'bank_profit', explanation: ''),
  CategoryDef(code: '606', title: 'اجاره مستغلات', icon: 'house_rent', explanation: ''),
  CategoryDef(code: '607', title: 'هدایا', icon: 'giftbox', explanation: 'درآمد حاصل از هدایای دریافتی، پاداش و ....'),
  CategoryDef(code: '608', title: 'فروش اموال', icon: 'house_sale', explanation: 'درآمد حاصل از فروش خودرو، منزل، زمین و ....'),
  CategoryDef(code: '609', title: 'سایر درآمدها', icon: 'money_bags', explanation: '', sort: 20),
  CategoryDef(code: '610', title: 'وام دریافتی', icon: 'loan', explanation: ''),
];

/// واحد پول — مقدار عددی همان MonetaryUnit پایگاه اصلی
enum MonetaryUnit { notSet, rial, toman, dollar, euro }

extension MonetaryUnitX on MonetaryUnit {
  String get title => switch (this) {
        MonetaryUnit.notSet => 'نامشخص',
        MonetaryUnit.rial => 'ریال',
        MonetaryUnit.toman => 'تومان',
        MonetaryUnit.dollar => 'دلار',
        MonetaryUnit.euro => 'یورو',
      };

  /// ضریب نمایش نسبت به ریال (پیامک‌ها و قبوض به ریال هستند)
  double get rialFactor => switch (this) {
        MonetaryUnit.toman => 1 / 10,
        _ => 1,
      };
}

/// منبع عملیات (Operations.AddedBy)
class AddedBy {
  static const int manual = 0; // دستی
  static const int excel = 1; // خواندن اکسل
  static const int smsBank = 2; // پیامک بانکی
  static const int smsBill = 3; // پیامک قبض
  static const int restore = 4; // بازیابی پشتیبان
  static const int buyCharge = 5; // خرید شارژ
  static const int buyInternet = 6; // خرید بسته اینترنت
  static const int system = 7; // سایر / سیستم
}

/// نوع عملیات (AccountActivity.OperationType)
class OperationType {
  static const int outcome = 1; // هزینه
  static const int income = 2; // درآمد
  static const int buyAssets = 3; // خرید اموال
  static const int sellAssets = 4; // فروش اموال
  static const int internal = 5; // جیب به جیب
  static const int pay = 6; // پرداخت به شخص
  static const int receive = 7; // دریافت از شخص
  static const int opening = 8; // مانده اولیه
}

/// وضعیت پیامک ذخیره‌شده (BankMessages.ManagedStatus)
class MessageStatus {
  static const int newMessage = 0; // جدید / مدیریت نشده
  static const int managed = 1; // ثبت شده
  static const int rejected = 2; // رد شده
  static const int waitingForConfirm = 3; // در انتظار تأیید کاربر
}

/// پالت رنگی برنامه — از values/colors.xml نسخه اصلی
class AppPalette {
  static const int primary = 0xFF186D55; // colorPrimary
  static const int primaryDark = 0xFF125D48; // colorPrimaryDark
  static const int titleBack = 0xFF0B2C3D; // title_back
  static const int belowTitle = 0xFF0B8341; // below_title
  static const int defaultBack = 0xFF0D2839; // default_back
  static const int barGreen = 0xFFA1D2AA;
  static const int barRed = 0xFFE89999;
  static const int button = 0xFF0277BD;
  static const int lightGreen = 0xFFEAF6EC;
  static const int lightRed = 0xFFFDEDED;
  static const int colorElectricity = 0xFFFFCC00;
  static const int colorGas = 0xFF125688;
  static const int colorTel = 0xFF822D92;
  static const int colorWater = 0xFF80D8FF;
  static const int colorOther = 0xFF0D9771;
}

/// نام ماه‌های شمسی — از strings.xml
const List<String> kJalaliMonths = [
  'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
  'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
];

/// نام روزهای هفته (شنبه تا جمعه)
const List<String> kWeekDays = [
  'شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه',
];
