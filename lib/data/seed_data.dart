/// داده‌های اولیه برنامه — معادل CreateDBAsync + Global.createAccounts/
/// createAccountGroups/createAccountItemsFirstGroup/createDeafaultWallet/
/// createBanks/createBillSMSPatterns/createPasswordSMSBankPatterns
library;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../core/category_colors.dart';
import '../core/constants.dart';
import '../core/jalali.dart';
import 'bank_seeds.dart';

const _uuid = Uuid();

class _GroupSeed {
  const _GroupSeed(this.code, this.title);
  final String code;
  final String title;
}

const List<_GroupSeed> _groups = [
  _GroupSeed('1', 'دارایی‌های جاری'),
  _GroupSeed('2', 'دارایی‌های غیرجاری'),
  _GroupSeed('3', 'بدهی'),
  _GroupSeed('5', 'سرمایه'),
  _GroupSeed('6', 'درآمدها'),
  _GroupSeed('7', 'هزینه‌ها'),
];

/// الگوهای شناسه قبض/پرداخت — از sms_bill_key_10..19 و _20..29
const List<(String, String)> _billPatterns = [
  ('شناسه قبض', 'شناسه پرداخت'),
  ('ش ق', 'ش پ'),
  ('ش.ق', 'ش.پ'),
  ('ش.ق.', 'ش.پ.'),
  ('ش . ق', 'ش . پ'),
  ('ش . ق .', 'ش . پ .'),
  ('ش قبض', 'ش پرداخت'),
  ('شناسه ق', 'شناسه پ'),
  ('ش-ق', 'ش-پ'),
  ('ش - ق', 'ش - پ'),
];

/// کلیدواژه‌های «رمز/تأیید» که پیامک بانکی نیستند
const List<String> _passwordKeys = [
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
];

Future<void> seedDatabase(Database db, {bool force = false}) async {
  if (force) {
    for (final t in [
      'Accounts',
      'AccountDetails',
      'Operations',
      'PersonInfo',
      'BankMessages',
      'BillMessages',
      'Banks',
      'SMSPatterns',
      'SystemSettings',
    ]) {
      await db.delete(t);
    }
  }

  final batch = db.batch();

  // گروه‌های حساب
  for (final g in _groups) {
    batch.insert('Accounts', {
      'Id': 'group_${g.code}',
      'AccountType': 1,
      'AccCode': g.code,
      'Description': g.title,
      'Sequence': 0,
      'Visibility': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // حساب‌های اصلی (کل)
  for (final entry in AccCodes.titles.entries) {
    batch.insert('Accounts', {
      'Id': 'acc_${entry.key}',
      'AccountType': 2,
      'AccCode': entry.key,
      'Description': entry.value,
      'Sequence': 0,
      'Visibility': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // دسته‌های هزینه و درآمد
  for (final c in kOutcomeCategories) {
    batch.insert('Accounts', {
      'Id': 'acc_${c.code}',
      'AccountType': 2,
      'AccCode': c.code,
      'Description': c.title,
      'Color': defaultHexForCategoryCode(c.code),
      'Image': c.icon,
      'Sequence': c.sort,
      'Explanation': c.explanation,
      'Visibility': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
  for (final c in kIncomeCategories) {
    batch.insert('Accounts', {
      'Id': 'acc_${c.code}',
      'AccountType': 2,
      'AccCode': c.code,
      'Description': c.title,
      'Color': defaultHexForCategoryCode(c.code),
      'Image': c.icon,
      'Sequence': c.sort,
      'Explanation': c.explanation,
      'Visibility': 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // کیف پول پیش‌فرض (2310)
  batch.insert('AccountDetails', {
    'Id': SpecialCodes.defaultWalletDetail,
    'AccCode': AccCodes.cash,
    'DetailCode': SpecialCodes.defaultWalletDetail,
    'AccountType': 1,
    'Description': SpecialCodes.defaultWalletTitle,
    'Image': 'wallet',
    'Sequence': 0,
    'AddDate': todayJalaliDb(),
    'Visibility': 1,
    'IsDefault': 1,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);

  // بانک‌ها
  for (final b in kBankSeeds) {
    batch.insert('Banks', {
      'Id': _uuid.v4(),
      'BankNameFa': b.nameFa,
      'BankNameEn': b.nameEn,
      'BankNameFaKeys': b.keys,
      'BankUrl': b.url,
      'BankIcon': 'bank',
      'Sender': b.sender,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // الگوهای شناسه قبض/پرداخت
  for (final p in _billPatterns) {
    batch.insert('SMSPatterns', {
      'Id': _uuid.v4(),
      'SMSType': 1,
      'BillNumberPattern': p.$1,
      'PayNumberPattern': p.$2,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // کلیدواژه‌های رمز
  for (final k in _passwordKeys) {
    batch.insert('SMSPatterns', {
      'Id': _uuid.v4(),
      'SMSType': 1,
      'PatternType': 1,
      'PatternName': 'Password',
      'PatternText': k,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  // ردیف تنظیمات — پایش پیامک‌های بانکی و قبوض به صورت پیش‌فرض فعال است
  batch.insert(
      'SystemSettings',
      {
        'LocalAutoKey': 1,
        'ReadSMSBank': 1,
        'ReadBillSMS': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore);

  await batch.commit(noResult: true);
}
