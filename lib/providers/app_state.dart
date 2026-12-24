import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/models.dart';
import '../core/money.dart';
import '../data/app_database.dart';
import '../services/subscription_service.dart';

const _uuid = Uuid();

/// وضعیت مرکزی برنامه — معادل ترکیب Global.currentActivity + کلاس‌های entity
class AppState extends ChangeNotifier {
  AppState._internal();

  static final AppState instance = AppState._internal();

  final AppDatabase db = AppDatabase.instance;

  AppSettings settings = AppSettings();
  List<Account> accounts = [];
  List<Account> outcomeCategories = [];
  List<Account> incomeCategories = [];
  List<Account> allOutcomeCategories = [];
  List<Account> allIncomeCategories = [];
  List<AccountDetail> cashAccounts = [];
  List<AccountDetail> bankAccounts = [];
  List<Person> persons = [];
  int unmanagedBankMessages = 0;
  int unmanagedBillMessages = 0;
  bool ready = false;

  /// مانده حساب‌های تفصیلی و اشخاص — برای نمایش فوری در فهرست‌ها
  final Map<String, double> _balanceCache = {};

  double detailBalanceSync(String detailCode) => _balanceCache[detailCode] ?? 0;

  bool get isLocked =>
      (settings.enablePassword && settings.passwordHash.isNotEmpty) ||
      settings.useFingerprint;

  MonetaryUnit get monetaryUnit =>
      settings.monetaryUnit >= 0 && settings.monetaryUnit < MonetaryUnit.values.length
          ? MonetaryUnit.values[settings.monetaryUnit]
          : MonetaryUnit.rial;

  /// ضریب تبدیل مبلغ‌های ریالی پیامک به واحد کاربر
  double get monetaryFactor => monetaryUnit.rialFactor;

  String get monetaryUnitTitle => monetaryUnit.title;

  Future<void> init() async {
    await _loadAll();
    ready = true;
    notifyListeners();
    // اتصال به بازار در پس‌زمینه؛ در صورت نبود بازار خطا نادیده گرفته می‌شود
    unawaited(SubscriptionService.instance.init());
  }

  Future<void> _loadAll() async {
    settings = await db.settings();
    accounts = await db.accounts();
    allOutcomeCategories = await db.categoriesOfGroup(AccGroups.outcomes, includeHidden: true);
    allIncomeCategories = await db.categoriesOfGroup(AccGroups.incomes, includeHidden: true);
    outcomeCategories = allOutcomeCategories.where((a) => a.visible).toList();
    incomeCategories = allIncomeCategories.where((a) => a.visible).toList();
    cashAccounts = await db.accountDetails(type: 1);
    bankAccounts = await db.accountDetails(type: 2);
    persons = await db.persons();
    unmanagedBankMessages = await db.bankMessagesUnmanagedCount();
    unmanagedBillMessages = await db.billMessagesUnmanagedCount();

    _balanceCache.clear();
    for (final d in [...cashAccounts, ...bankAccounts]) {
      _balanceCache[d.detailCode] = await db.detailBalance(d.detailCode);
    }
    for (final p in persons) {
      if (p.detailCode.isNotEmpty) {
        _balanceCache[p.detailCode] = await db.detailBalance(p.detailCode);
      }
    }
  }

  Future<void> refresh() async {
    await _loadAll();
    notifyListeners();
  }

  Future<void> reloadMessages() async {
    unmanagedBankMessages = await db.bankMessagesUnmanagedCount();
    unmanagedBillMessages = await db.billMessagesUnmanagedCount();
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings s) async {
    settings = s;
    await db.saveSettings(s);
    if (s.defaultCashAccDetail.isNotEmpty) {
      await db.setDefaultDetail(s.defaultCashAccDetail);
      cashAccounts = await db.accountDetails(type: 1);
    }
    notifyListeners();
  }

  // ------------------------------------------------------------- حساب‌ها

  Account? accountByCode(String code) {
    for (final a in accounts) {
      if (a.code == code) return a;
    }
    return null;
  }

  String accountTitle(String code) => accountByCode(code)?.title ?? '';

  Future<String> nextCategoryCode(int group) => db.nextCategoryCode(group);

  Future<void> upsertCategory(Account account) async {
    await db.upsertAccount(account);
    await refresh();
  }

  Future<void> deleteCategory(String code) async {
    await db.deleteAccount(code);
    await refresh();
  }

  Future<void> saveCategoryOrder(List<Account> ordered) async {
    await db.saveCategoryOrder(ordered);
    await refresh();
  }

  Future<void> setCategoryVisibility(String code, bool visible) async {
    await db.setAccountVisibility(code, visible);
    await refresh();
  }

  Future<void> upsertDetail(AccountDetail detail) async {
    await db.upsertDetail(detail);
    if (detail.isDefault && detail.accCode == AccCodes.cash) {
      await db.setDefaultDetail(detail.detailCode);
      settings.defaultCashAccDetail = detail.detailCode;
      await db.saveSettings(settings);
    }
    await refresh();
  }

  Future<void> deleteDetail(String detailCode) async {
    await db.deleteDetail(detailCode);
    await refresh();
  }

  Future<void> upsertPerson(Person person) async {
    await db.upsertPerson(person);
    await refresh();
  }

  Future<void> deletePerson(String detailCode) async {
    await db.deletePerson(detailCode);
    await refresh();
  }

  /// کد تفصیلی جدید برای حساب کل
  Future<String> nextDetailCode(String accCode) => db.nextDetailCode(accCode);

  Future<String> nextPersonCode() => db.nextPersonDetailCode();

  // ----------------------------------------------------------- تراکنش‌ها

  Future<void> saveOperation(Operation op) async {
    if (await db.operationById(op.id) == null) {
      await db.insertOperation(op);
    } else {
      await db.updateOperation(op);
    }
    await refresh();
  }

  Future<void> deleteOperation(String id) async {
    await db.deleteOperation(id);
    await refresh();
  }

  Future<void> deleteOperationsBefore(String dbDate) async {
    await db.deleteOperationsBefore(dbDate);
    await refresh();
  }

  Future<void> deleteAllOperations() async {
    await db.deleteAllOperations();
    await refresh();
  }

  // -------------------------------------------------------------- پیامک‌ها

  Future<void> addBankMessage(BankMessage m) async {
    await db.insertBankMessage(m);
    await reloadMessages();
  }

  Future<void> setBankMessageStatus(String id, int status) async {
    await db.updateBankMessageStatus(id, status);
    await reloadMessages();
  }

  Future<void> addBillMessage(BillMessage m) async {
    await db.insertBillMessage(m);
    await reloadMessages();
  }

  Future<void> setBillMessageStatus(String id, int status) async {
    await db.updateBillMessageStatus(id, status);
    await reloadMessages();
  }

  Future<void> clearBankMessages() async {
    await db.deleteBankMessages();
    await reloadMessages();
  }

  Future<void> clearBillMessages() async {
    await db.deleteBillMessages();
    await reloadMessages();
  }

  // -------------------------------------------------------------- پشتیبان

  Future<String> backupPath() async {
    final dir = await getApplicationDocumentsDirectory();
    final backups = Directory('${dir.path}/backups');
    if (!await backups.exists()) await backups.create(recursive: true);
    final name = 'poolamo_backup_${todayJalaliDb()}_${DateTime.now().millisecondsSinceEpoch}.json';
    return '${backups.path}/$name';
  }

  Future<File> createBackup() async {
    final data = await db.exportAll();
    final path = await backupPath();
    final file = File(path);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'app': 'poolamo',
        'version': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'data': data,
      }),
      flush: true,
    );
    settings.lastBackupDate = todayJalaliDb();
    await db.saveSettings(settings);
    notifyListeners();
    return file;
  }

  Future<int> restoreBackup(File file) async {
    final content = await file.readAsString();
    final map = jsonDecode(content);
    if (map is! Map<String, dynamic> || map['data'] is! Map<String, dynamic>) {
      throw const FormatException('فایل پشتیبان معتبر نیست');
    }
    final data = Map<String, dynamic>.from(map['data'] as Map);
    await db.importAll(data);
    await refresh();
    var count = 0;
    for (final v in data.values) {
      if (v is List) count += v.length;
    }
    return count;
  }

  /// خروجی CSV تراکنش‌ها — قابل باز شدن در اکسل
  Future<File> exportCsv({String? from, String? to}) async {
    final dir = await getApplicationDocumentsDirectory();
    final reports = Directory('${dir.path}/reports');
    if (!await reports.exists()) await reports.create(recursive: true);
    final file = File('${reports.path}/transactions_${todayJalaliDb()}.csv');
    final ops = await db.operations(from: from, to: to, limit: 100000);

    const q = '"';
    final buffer = StringBuffer();
    buffer.write('\uFEFF');
    buffer.writeln('تاریخ,ساعت,شرح,مبلغ,بدهکار,بستانکار,تفصیل بدهکار,تفصیل بستانکار,منبع');
    for (final o in ops) {
      final source = switch (o.addedBy) {
        AddedBy.manual => 'دستی',
        AddedBy.smsBank => 'پیامک بانکی',
        AddedBy.smsBill => 'پیامک قبض',
        AddedBy.restore => 'بازیابی',
        AddedBy.excel => 'اکسل',
        _ => 'سایر',
      };
      final description = o.description.replaceAll(q, "'");
      final dbDetail = o.dbDetailTitle ?? '-';
      final crDetail = o.crDetailTitle ?? '-';
      buffer.writeln([
        JalaliDate.fromDb(o.date).toDisplay(),
        o.time,
        '$q$description$q',
        amountToText(o.price),
        o.dbAccTitle,
        o.crAccTitle,
        '$q$dbDetail$q',
        '$q$crDetail$q',
        source,
      ].join(','));
    }
    await file.writeAsString(buffer.toString(), flush: true);
    return file;
  }

  /// شناسه جدید برای تراکنش
  String newOperationId() => _uuid.v4();
}
