import 'package:flutter_test/flutter_test.dart';
import 'package:poolamo/core/constants.dart';
import 'package:poolamo/core/jalali.dart';
import 'package:poolamo/core/models.dart';
import 'package:poolamo/data/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = AppDatabase.instance;
    await db.close();
    final path = await databaseFactory.getDatabasesPath();
    await databaseFactory.deleteDatabase('$path/poolamo.db');
    await db.open();
  });

  tearDownAll(() async {
    await db.close();
  });

  test('داده‌های پیش‌فرض ساخته می‌شوند', () async {
    final outcomes = await db.categoriesOfGroup(AccGroups.outcomes);
    final incomes = await db.categoriesOfGroup(AccGroups.incomes);
    expect(outcomes.length, 27);
    expect(incomes.length, 10);
    expect(outcomes.first.code, '701');
    expect(outcomes.last.code, '725'); // «سایر هزینه‌ها» با Sequence 30 آخر می‌آید
    expect(outcomes.map((a) => a.code), containsAll(['727', '726', '720']));

    final wallet = await db.accountDetailByCode(SpecialCodes.defaultWalletDetail);
    expect(wallet, isNotNull);
    expect(wallet!.title, 'کیف پول');
    expect(wallet.isDefault, true);

    final banks = await db.banks();
    expect(banks.length, 34);

    final settings = await db.settings();
    expect(settings.monetaryUnit, 0);
  });

  test('ثبت هزینه و درآمد و محاسبه مانده', () async {
    final today = todayJalaliDb();
    // هزینه ۵۰۰۰۰ از کیف پول پیش‌فرض
    await db.insertOperation(Operation(
      id: 'op1',
      price: 50000,
      date: today,
      time: '10:30',
      description: 'خرید سوپری',
      crAccCode: AccCodes.cash,
      crAccTitle: 'حساب‌های نقدی',
      crDetailCode: SpecialCodes.defaultWalletDetail,
      crDetailTitle: 'کیف پول',
      dbAccCode: '701',
      dbAccTitle: 'سوپری',
      monetaryUnit: 0,
      addedBy: AddedBy.manual,
    ));
    // درآمد ۲۰۰۰۰۰ حقوق
    await db.insertOperation(Operation(
      id: 'op2',
      price: 200000,
      date: today,
      time: '09:00',
      description: 'حقوق',
      crAccCode: '601',
      crAccTitle: 'حقوق',
      dbAccCode: AccCodes.cash,
      dbAccTitle: 'حساب‌های نقدی',
      dbDetailCode: SpecialCodes.defaultWalletDetail,
      dbDetailTitle: 'کیف پول',
      monetaryUnit: 0,
      addedBy: AddedBy.manual,
    ));

    final balance = await db.detailBalance(SpecialCodes.defaultWalletDetail);
    expect(balance, 150000);

    final totals = await db.totals(today, today);
    expect(totals.income, 200000);
    expect(totals.outcome, 50000);

    final turnover = await db.turnover(detailCode: SpecialCodes.defaultWalletDetail);
    expect(turnover.length, 2);
    expect(turnover.last.balance, 150000);

    final categorySums = await db.categorySumsForMonth(
      yearMonth: today.substring(0, 6),
      group: AccGroups.outcomes,
    );
    expect(categorySums.first.code, '701');
    expect(categorySums.first.amount, 50000);
  });

  test('حذف تراکنش مانده را اصلاح می‌کند', () async {
    final today = todayJalaliDb();
    await db.insertOperation(Operation(
      id: 'op3',
      price: 10000,
      date: today,
      time: '12:00',
      description: 'تست',
      crAccCode: AccCodes.cash,
      crAccTitle: 'حساب‌های نقدی',
      crDetailCode: SpecialCodes.defaultWalletDetail,
      crDetailTitle: 'کیف پول',
      dbAccCode: '725',
      dbAccTitle: 'سایر هزینه‌ها',
      monetaryUnit: 0,
      addedBy: AddedBy.manual,
    ));
    var balance = await db.detailBalance(SpecialCodes.defaultWalletDetail);
    expect(balance, -10000);

    await db.deleteOperation('op3');
    balance = await db.detailBalance(SpecialCodes.defaultWalletDetail);
    expect(balance, 0);
  });

  test('پشتیبان‌گیری و بازیابی داده‌ها', () async {
    final today = todayJalaliDb();
    await db.insertOperation(Operation(
      id: 'op-backup',
      price: 75000,
      date: today,
      time: '15:00',
      description: 'پشتیبان',
      crAccCode: AccCodes.cash,
      crAccTitle: 'حساب‌های نقدی',
      crDetailCode: SpecialCodes.defaultWalletDetail,
      crDetailTitle: 'کیف پول',
      dbAccCode: '704',
      dbAccTitle: 'رفت و آمد',
      monetaryUnit: 0,
      addedBy: AddedBy.manual,
    ));
    final data = await db.exportAll();
    expect(data['Operations']!.length, 1);

    await db.deleteOperation('op-backup');
    expect(await db.operationsCount(), 0);

    await db.importAll(data);
    expect(await db.operationsCount(), 1);
  });

  test('دسته جدید و کد خودکار', () async {
    await db.upsertAccount(Account(
      code: '728',
      title: 'دسته تست',
      accountType: 2,
      image: 'party',
    ));
    final list = await db.categoriesOfGroup(AccGroups.outcomes);
    expect(list.length, 28);
    final found = list.firstWhere((a) => a.code == '728');
    expect(found.title, 'دسته تست');

    final next = await db.nextDetailCode(AccCodes.cash);
    expect(next, '2311');
  });
}
