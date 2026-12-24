import 'package:flutter_test/flutter_test.dart';
import 'package:poolamo/core/jalali.dart';
import 'package:poolamo/core/money.dart';

void main() {
  group('تبدیل تاریخ', () {
    test('نوروز ۱۴۰۵ برابر ۲۱ مارس ۲۰۲۶', () {
      final j = gregorianToJalali(2026, 3, 21);
      expect(j.year, 1405);
      expect(j.month, 1);
      expect(j.day, 1);
    });

    test('نوروز ۱۴۰۴ برابر ۲۱ مارس ۲۰۲۵', () {
      final j = gregorianToJalali(2025, 3, 21);
      expect(j.year, 1404);
      expect(j.month, 1);
      expect(j.day, 1);
    });

    test('اسفند ۱۴۰۴ ۲۹ روز و اسفند ۱۴۰۳ ۳۰ روز است', () {
      expect(jalaliMonthLength(1404, 12), 29);
      expect(jalaliMonthLength(1403, 12), 30);
      expect(isJalaliLeap(1403), true);
      expect(isJalaliLeap(1404), false);
    });

    test('۱۵ تیر ۱۴۰۵ رفت و برگشت', () {
      final g = jalaliToGregorian(1405, 4, 15);
      final back = gregorianToJalali(g.year, g.month, g.day);
      expect(back.year, 1405);
      expect(back.month, 4);
      expect(back.day, 15);
    });

    test('روز هفته: ۲۱ مارس ۲۰۲۶ شنبه است', () {
      final j = gregorianToJalali(2026, 3, 21);
      expect(j.weekDayIndex, 0);
      expect(j.weekDayName, 'شنبه');
    });

    test('قالب پایگاه داده و نمایش فارسی', () {
      expect(const JalaliDate(1405, 6, 5).toDb(), '14050605');
      expect(const JalaliDate(1405, 6, 5).toDisplay(), '۱۴۰۵/۰۶/۰۵');
      expect(JalaliDate.tryParse('1405/06/05'), const JalaliDate(1405, 6, 5));
      expect(JalaliDate.tryParse('۱۴۰۵/۰۶/۰۵'), const JalaliDate(1405, 6, 5));
      expect(JalaliDate.tryParse('14051301'), isNull);
    });
  });

  group('قالب اعداد فارسی و اعشار', () {
    test('جداکننده سه‌رقمی از راست با ارقام فارسی', () {
      expect(numberMask(0), '۰');
      expect(numberMask(20000), '۲۰،۰۰۰');
      expect(numberMask(150000.0), '۱۵۰،۰۰۰');
      expect(numberMask(1234567), '۱،۲۳۴،۵۶۷');
      expect(numberMask(-45000), '-۴۵،۰۰۰');
    });

    test('نمایش اعشار در صورت وجود و حذف صفرهای اضافی', () {
      expect(numberMask(1250.75), '۱،۲۵۰٫۷۵');
      expect(numberMask(1250.50), '۱،۲۵۰٫۵');
      expect(numberMask(0.25), '۰٫۲۵');
      expect(numberMask(-1234.5), '-۱،۲۳۴٫۵');
      expect(numberMask('150000.0'), '۱۵۰،۰۰۰');
      expect(numberMask('150000.25'), '۱۵۰،۰۰۰٫۲۵');
    });

    test('پارس مبلغ فارسی و اعشاری', () {
      expect(parseAmount('۲۰،۰۰۰'), 20000);
      expect(parseAmount('۱،۲۵۰٫۷۵'), 1250.75);
      expect(parseAmount('۱۲۳'), 123);
      expect(parseAmount(''), 0);
    });

    test('تاریخ کوتاه و ماه با ارقام فارسی', () {
      expect(shortDate('14050615'), '۰۶/۱۵');
      expect(monthYearLabel('14050615'), 'شهریور ۱۴۰۵');
      expect(fullDateLabel('14050615'), '۱۵ شهریور ۱۴۰۵');
    });
  });
}
