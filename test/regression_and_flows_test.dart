import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poolamo/core/category_colors.dart';
import 'package:poolamo/core/constants.dart';
import 'package:poolamo/screens/accounts/category_edit_screen.dart';
import 'package:poolamo/widgets/category_icon_badge.dart';
import 'package:poolamo/core/models.dart';
import 'package:poolamo/data/app_database.dart';
import 'package:poolamo/providers/app_state.dart';
import 'package:poolamo/core/jalali.dart';
import 'package:poolamo/screens/home/home_screen.dart';
import 'package:poolamo/screens/home/pages/reports_page.dart';
import 'package:poolamo/screens/reports/charts_screen.dart';
import 'package:poolamo/widgets/app_widgets.dart';
import 'package:poolamo/screens/messages/sms_add_screen.dart';
import 'package:poolamo/screens/settings/icon_settings_screen.dart';
import 'package:poolamo/screens/settings/lock_helpers.dart';
import 'package:poolamo/screens/settings/lock_screen.dart';
import 'package:poolamo/widgets/category_grid.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;
  late AppState appState;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<void> resetDb() async {
    db = AppDatabase.instance;
    await db.close();
    final path = await databaseFactory.getDatabasesPath();
    await databaseFactory.deleteDatabase('$path/poolamo.db');
    await db.open();
    appState = AppState.instance;
    await appState.init();
  }

  tearDownAll(() async {
    await AppDatabase.instance.close();
  });

  group('پایداری و منطق پایگاه داده (تست‌های رگرسیون)', () {
    setUp(resetDb);

    test('ثبت، ویرایش و حذف شخص جدید با personId غیرخالی', () async {
      final code = await appState.nextPersonCode();
      await appState.upsertPerson(Person(
        personId: code,
        name: 'علی رضایی',
        code: '09120000000',
        description: 'دوست',
        detailCode: code,
      ));

      expect(appState.persons.length, 1);
      expect(appState.persons.first.name, 'علی رضایی');

      // ویرایش شخص موجود
      await appState.upsertPerson(Person(
        personId: code,
        name: 'علی رضایی (ویرایش)',
        code: '09121111111',
        description: 'همکار',
        detailCode: code,
      ));
      expect(appState.persons.length, 1);
      expect(appState.persons.first.name, 'علی رضایی (ویرایش)');

      await appState.deletePerson(code);
      expect(appState.persons, isEmpty);
    });

    test('تولید کد دسته جدید و نمایش دسته‌های مخفی در تنظیمات آیکن', () async {
      final code1 = await appState.nextCategoryCode(AccGroups.outcomes);
      expect(code1, '728');

      await appState.upsertCategory(Account(
        code: code1,
        title: 'دسته تست مخفی',
        accountType: 2,
        visible: false,
      ));

      expect(appState.outcomeCategories.any((a) => a.code == '728'), isFalse);
      expect(appState.allOutcomeCategories.any((a) => a.code == '728'), isTrue);

      final code2 = await appState.nextCategoryCode(AccGroups.outcomes);
      expect(code2, '729');
    });

    test('گردش حساب با بازه تاریخ و مانده ابتدای دوره', () async {
      await appState.saveOperation(Operation(
        id: 't1',
        price: 500000,
        date: '14050110',
        time: '10:00',
        description: 'واریز اول',
        crAccCode: '601',
        crAccTitle: 'حقوق',
        dbAccCode: AccCodes.cash,
        dbAccTitle: 'حساب‌های نقدی',
        dbDetailCode: SpecialCodes.defaultWalletDetail,
        dbDetailTitle: 'کیف پول',
        monetaryUnit: 0,
        addedBy: AddedBy.manual,
      ));
      await appState.saveOperation(Operation(
        id: 't2',
        price: 120000,
        date: '14050205',
        time: '14:00',
        description: 'خرید',
        crAccCode: AccCodes.cash,
        crAccTitle: 'حساب‌های نقدی',
        crDetailCode: SpecialCodes.defaultWalletDetail,
        crDetailTitle: 'کیف پول',
        dbAccCode: '701',
        dbAccTitle: 'سوپری',
        monetaryUnit: 0,
        addedBy: AddedBy.manual,
      ));

      final opening = await db.detailBalanceBefore(
        SpecialCodes.defaultWalletDetail,
        '14050201',
      );
      expect(opening, 500000);

      final rows = await db.turnover(
        detailCode: SpecialCodes.defaultWalletDetail,
        from: '14050201',
        to: '14050229',
        openingBalance: opening,
      );
      expect(rows.length, 1);
      expect(rows.first.credit, 120000);
      expect(rows.first.balance, 380000);
    });

    test('نمودار آماری در حالت بدون تراکنش لیست خالی برمی‌گرداند (بدون NaN)', () async {
      final emptySums = await db.categorySumsForMonth(
        yearMonth: '140503',
        group: AccGroups.outcomes,
      );
      expect(emptySums, isEmpty);
    });

    test('بازیابی مکرر پشتیبان بدون ایجاد ردیف تکراری', () async {
      await appState.saveOperation(Operation(
        id: 'b1',
        price: 90000,
        date: '14050115',
        time: '11:00',
        description: 'تست پشتیبان',
        crAccCode: AccCodes.cash,
        crAccTitle: 'حساب‌های نقدی',
        crDetailCode: SpecialCodes.defaultWalletDetail,
        crDetailTitle: 'کیف پول',
        dbAccCode: '701',
        dbAccTitle: 'سوپری',
        monetaryUnit: 0,
        addedBy: AddedBy.manual,
      ));
      final backup = await db.exportAll();
      expect(backup.containsKey('SMSPatterns'), isTrue);

      await db.importAll(backup);
      await db.importAll(backup);
      expect(await db.operationsCount(), 1);
    });

    test('حذف عملیات قبل از تاریخ و حذف همه، کش مانده‌ها را بروزرسانی می‌کند', () async {
      await appState.saveOperation(Operation(
        id: 'd1',
        price: 100000,
        date: '14040101',
        time: '08:00',
        description: 'قدیمی',
        crAccCode: '601',
        crAccTitle: 'حقوق',
        dbAccCode: AccCodes.cash,
        dbAccTitle: 'حساب‌های نقدی',
        dbDetailCode: SpecialCodes.defaultWalletDetail,
        dbDetailTitle: 'کیف پول',
        monetaryUnit: 0,
        addedBy: AddedBy.manual,
      ));
      expect(appState.detailBalanceSync(SpecialCodes.defaultWalletDetail), 100000);

      await appState.deleteOperationsBefore('14050101');
      expect(appState.detailBalanceSync(SpecialCodes.defaultWalletDetail), 0);
    });
  });

  group('تست رابط کاربری و تعاملات صفحات', () {
    testWidgets('قفل برنامه با رمز ۵ رقمی بدون خطا باز می‌شود', (tester) async {
      await tester.runAsync(() async {
        await resetDb();
        final s = appState.settings
          ..enablePassword = true
          ..passwordHash = LockHelpers.hash('12345')
          ..useFingerprint = false;
        await appState.updateSettings(s);
      });

      var unlocked = false;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: LockScreen(onUnlocked: () => unlocked = true),
            ),
          ),
        ),
      );

      for (final d in ['۱', '۲', '۳', '۴', '۵']) {
        await tester.tap(find.text(d));
        await tester.pump();
      }
      expect(unlocked, isTrue);
    });

    testWidgets('دکمه پردازش در صفحه درج دستی پیامک با ورود متن فعال می‌شود', (tester) async {
      await tester.runAsync(resetDb);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SmsAddScreen(),
            ),
          ),
        ),
      );

      final textFields = find.byType(TextField);
      await tester.enterText(
        textFields.at(1),
        'بانک ملت\nبرداشت از حساب: 500,000 ریال\nمانده: 2,000,000',
      );
      await tester.pump();

      await tester.runAsync(() async {
        await tester.tap(find.text('پردازش'));
        await Future<void>.delayed(const Duration(milliseconds: 450));
      });
      await tester.pump();

      expect(find.textContaining('بانک ملت'), findsWidgets);
    });

    testWidgets('دکمه منو و دکمه ثبت سریع در صفحه اصلی بدون خطا کار می‌کنند', (tester) async {
      await tester.runAsync(resetDb);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: HomeScreen(),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.byType(Drawer), findsOneWidget);

      Navigator.of(tester.element(find.byType(Drawer))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('ثبت هزینه'), findsOneWidget);
      expect(find.text('جیب به جیب'), findsOneWidget);
      expect(find.text('پرداخت به شخص'), findsOneWidget);
      expect(find.text('دریافت از شخص'), findsOneWidget);
    });

    testWidgets('صفحه شخصی‌سازی آیکن‌ها دسته‌های مخفی را هم نشان می‌دهد', (tester) async {
      await tester.runAsync(() async {
        await resetDb();
        await appState.setCategoryVisibility('701', false);
      });

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: appState,
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: IconSettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('سوپری'), findsOneWidget);
    });

    testWidgets('گرید دسته‌بندی در حالت ویرایش امکان ویرایش دسته موجود را می‌دهد', (tester) async {
      Account? edited;
      final items = [Account(code: '701', title: 'سوپری')];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CategoryGrid(
              items: items,
              allowEdit: true,
              onTap: (_) {},
              onEdit: (a) => edited = a,
              onReorder: (_) async {},
            ),
          ),
        ),
      );

      await tester.longPress(find.text('سوپری'));
      await tester.pumpAndSettle();
      expect(find.text('بستن'), findsOneWidget);

      await tester.tap(find.text('سوپری'));
      await tester.pumpAndSettle();
      expect(edited?.code, '701');
    });

    test('رنگ‌بندی آیکن دسته‌ها: پارس هگز، رنگ پیش‌فرض و سازگاری با کد عددی قدیمی', () {
      expect(colorToHex(const Color(0xFFE53935)), '#E53935');
      expect(tryParseHexColor('#1E88E5'), const Color(0xFF1E88E5));
      expect(tryParseHexColor('invalid'), isNull);

      final custom = Account(code: '799', title: 'تست', color: '#8E24AA');
      expect(resolveCategoryColor(custom), const Color(0xFF8E24AA));

      final legacy = Account(code: '701', title: 'سوپری', color: '01');
      expect(resolveCategoryColor(legacy), kDefaultCategoryColors['701']);

      final unknownLegacy = Account(code: '798', title: 'جدید', color: '03');
      expect(resolveCategoryColor(unknownLegacy), kCategoryColorPalette[2]);
    });

    testWidgets('انتخاب رنگ آیکن در صفحه ویرایش دسته و ذخیره آن', (tester) async {
      await tester.runAsync(() => resetDb());
      final state = appState;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: CategoryEditScreen(presetGroup: AccGroups.outcomes),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // نمایش پیش‌نمایش و نشان رنگی
      expect(find.byType(CategoryIconBadge), findsWidgets);

      // ورود عنوان و انتخاب رنگ بنفش (#8E24AA)
      await tester.enterText(find.byType(TextField).first, 'دسته رنگی');
      await tester.pump();

      final purpleSwatch = find.byKey(const ValueKey('color_#8E24AA'));
      await tester.ensureVisible(purpleSwatch);
      await tester.tap(purpleSwatch);
      await tester.pumpAndSettle();

      final saveBtn = find.text('افزودن دسته');
      await tester.ensureVisible(saveBtn);
      await tester.runAsync(() async {
        await tester.tap(saveBtn);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      });
      await tester.pumpAndSettle();

      final saved = state.allOutcomeCategories.where((a) => a.title == 'دسته رنگی').toList();
      expect(saved.length, 1);
      expect(saved.first.color, '#8E24AA');
      expect(resolveCategoryColor(saved.first), const Color(0xFF8E24AA));
    });

    testWidgets('نمودار آماری و مقایسه‌ای و تب گزارشات با داده واقعی بدون خطا رندر می‌شوند',
        (tester) async {
      await tester.runAsync(() async {
        await resetDb();
        final today = todayJalali().toDb();
        await appState.saveOperation(Operation(
          id: 'op_chart_out',
          date: today,
          time: '12:00',
          price: 2500000,
          dbAccCode: '701',
          dbAccTitle: 'سوپری',
          crAccCode: AccCodes.cash,
          crAccTitle: 'وجه نقد',
          crDetailCode: SpecialCodes.defaultWalletDetail,
          description: 'خرید سوپری',
        ));
        await appState.saveOperation(Operation(
          id: 'op_chart_in',
          date: today,
          time: '12:05',
          price: 12000000,
          dbAccCode: AccCodes.cash,
          dbAccTitle: 'وجه نقد',
          dbDetailCode: SpecialCodes.defaultWalletDetail,
          crAccCode: '601',
          crAccTitle: 'حقوق',
          description: 'حقوق ماهانه',
        ));
      });

      // 1. تست تب گزارشات
      await tester.runAsync(() async {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              theme: AppWidgets.theme(),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: ReportsPage()),
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('ماه جاری'), findsOneWidget);
      expect(find.text('دارایی نقدی'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('نمودار آماری'), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text('نمودار آماری'), findsOneWidget);

      // 2. تست صفحه نمودار آماری
      await tester.runAsync(() async {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              theme: AppWidgets.theme(),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: ChartsScreen(),
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('سوپری'), findsWidgets);

      // 3. تست صفحه نمودار مقایسه‌ای
      await tester.runAsync(() async {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: appState,
            child: MaterialApp(
              theme: AppWidgets.theme(),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: ComparativeScreen(showIncomeOutcome: true),
              ),
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('جمع درآمد'), findsOneWidget);
      expect(find.text('جمع هزینه'), findsOneWidget);
    });

    test('قفل برنامه با اثر انگشت بدون رمز هم فعال محسوب می‌شود', () async {
      await resetDb();
      final s = appState.settings
        ..enablePassword = false
        ..passwordHash = ''
        ..useFingerprint = true;
      await appState.updateSettings(s);
      expect(appState.isLocked, isTrue);
    });

    testWidgets('تراز بودن آیکن‌های دسته در گرید برای عناوین تک‌خطی و دوخطی و راست‌چین بودن',
        (tester) async {
      final items = [
        Account(code: '701', title: 'سوپری'),
        Account(code: '702', title: 'قبوض آب و برق و گاز منزل'),
        Account(code: '703', title: 'نان'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            body: CategoryGrid(
              items: items,
              allowEdit: true,
              onTap: (_) {},
              onEdit: (_) {},
              onReorder: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final badges = find.byType(CategoryIconBadge);
      expect(badges, findsNWidgets(3));

      final r0 = tester.getRect(badges.at(0));
      final r1 = tester.getRect(badges.at(1));
      final r2 = tester.getRect(badges.at(2));

      // هر سه آیکن در یک ردیف باید دقیقاً هم‌تراز عمودی (Y یکسان) باشند
      expect((r0.center.dy - r1.center.dy).abs(), lessThan(0.5));
      expect((r1.center.dy - r2.center.dy).abs(), lessThan(0.5));

      // در چیدمان راست‌چین، اولین آیکن (index 0) سمت راست‌تر از دومی و سومی است
      expect(r0.center.dx, greaterThan(r1.center.dx));
      expect(r1.center.dx, greaterThan(r2.center.dx));
    });
  });
}
