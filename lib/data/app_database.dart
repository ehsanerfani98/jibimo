/// پایگاه داده SQLite — معادل Accounting.db و سایر پایگاه‌های نسخه اندروید
///
/// در نسخه اصلی داده‌ها در چند فایل جدا (Accounting.db، Persons.db،
/// BankMessages.db، ...) نگهداری می‌شدند؛ در این بازنویسی همه در یک فایل
/// `poolamo.db` با همان نام ستون‌ها قرار گرفته‌اند تا انتقال داده ساده باشد.
library;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../core/models.dart';
import 'seed_data.dart';

class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await open();
    return _db!;
  }

  Future<Database> open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'poolamo.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await seedDatabase(db);
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    // جدول حساب‌ها (کل/معین/گروه)
    await db.execute('''
      CREATE TABLE Accounts (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        AccountType TINYINT DEFAULT 2,
        AccCode TEXT NOT NULL,
        Description TEXT,
        Color TEXT,
        Image TEXT,
        No TINYINT DEFAULT 0,
        Sequence TINYINT DEFAULT 0,
        Explanation TEXT,
        Visibility INTEGER DEFAULT 1,
        IsDefault INTEGER DEFAULT 0,
        Status TINYINT DEFAULT 0,
        Tag TEXT
      )
      ''');
    await db.execute(
        'CREATE UNIQUE INDEX idx_accounts_code ON Accounts(AccCode)',
      );

    // جدول تراکنش‌ها (دفتر روزنامه)
    await db.execute('''
      CREATE TABLE Operations (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        Price NUMERIC,
        Date TEXT,
        Time TEXT,
        Description TEXT,
        CrAccCode TEXT,
        CrAccTitle TEXT,
        DbAccCode TEXT,
        DbAccTitle TEXT,
        CrAccDetailCode TEXT,
        CrAccDetailTitle TEXT,
        DbAccDetailCode TEXT,
        DbAccDetailTitle TEXT,
        MonetaryUnit INTEGER DEFAULT 0,
        AddedBy INTEGER DEFAULT 0,
        Tag TEXT,
        AddTime TEXT,
        EditTime TEXT,
        Status INTEGER DEFAULT 0,
        Image TEXT,
        OperationType INTEGER DEFAULT 0
      )
      ''');
    await db.execute('CREATE INDEX idx_operations_date ON Operations(Date)');
    await db.execute(
      'CREATE INDEX idx_operations_cr_detail ON Operations(CrAccDetailCode)',
    );
    await db.execute(
      'CREATE INDEX idx_operations_db_detail ON Operations(DbAccDetailCode)',
    );
    await db.execute(
      'CREATE INDEX idx_operations_cr_code ON Operations(CrAccCode)',
    );
    await db.execute(
      'CREATE INDEX idx_operations_db_code ON Operations(DbAccCode)',
    );

    // حساب‌های تفصیلی (کیف پول/صندوق/بانک)
    await db.execute('''
      CREATE TABLE AccountDetails (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        AccCode TEXT,
        DetailCode TEXT,
        AccountType TINYINT DEFAULT 1,
        AccountNo TEXT,
        ShabaCode TEXT,
        AccessCardNo TEXT,
        BranchInfo TEXT,
        CurrencyType TINYINT DEFAULT 0,
        Description TEXT,
        Color TEXT,
        Image TEXT,
        Sequence TINYINT DEFAULT 0,
        AddDate TEXT,
        Visibility INTEGER DEFAULT 1,
        IsDefault INTEGER DEFAULT 0,
        Status TINYINT DEFAULT 0,
        Tag TEXT
      )
      ''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_details_code ON AccountDetails(DetailCode)',
    );

    // اشخاص
    await db.execute('''
      CREATE TABLE PersonInfo (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        PersonId TEXT,
        PersonName TEXT,
        PersonCode TEXT,
        PersonColor TEXT,
        PersonImage TEXT,
        PersonDescription TEXT,
        PersonSequence TINYINT DEFAULT 0,
        IsContact INTEGER DEFAULT 0,
        ShowInMenu INTEGER DEFAULT 1,
        CreatedDateTime TEXT,
        ModifiedDateTime TEXT,
        PersonDetailCode TEXT
      )
      ''');

    // پیامک‌های بانکی
    await db.execute('''
      CREATE TABLE BankMessages (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        SMSText TEXT,
        SMSSender TEXT,
        ReceivedDate TEXT,
        ReceivedTime TEXT,
        ManagedStatus INTEGER DEFAULT 0,
        OperationType TEXT,
        Price TEXT,
        SMSDate TEXT,
        SMSTime TEXT,
        BankName TEXT,
        BankIcon TEXT
      )
      ''');
    await db.execute(
      'CREATE INDEX idx_bank_messages_status ON BankMessages(ManagedStatus)',
    );

    // پیامک‌های قبض
    await db.execute('''
      CREATE TABLE BillMessages (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        SMSText TEXT,
        SMSSender TEXT,
        ReceivedDate TEXT,
        ReceivedTime TEXT,
        ManagedStatus INTEGER DEFAULT 0,
        PeriodName TEXT,
        BillType TEXT,
        BillTypeNumber INTEGER DEFAULT 0,
        BillNumber TEXT,
        PayNumber TEXT,
        PreviousDebt TEXT,
        Price TEXT,
        PaymentDeadlines TEXT,
        SMSDate TEXT,
        SMSTime TEXT,
        PayDate TEXT,
        PayTime TEXT
      )
      ''');

    // بانک‌ها (برای تشخیص فرستنده پیامک)
    await db.execute('''
      CREATE TABLE Banks (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        BankNameFa TEXT,
        BankNameEn TEXT,
        BankNameFaKeys TEXT,
        BankUrl TEXT,
        BankIcon TEXT,
        Sender TEXT
      )
      ''');

    // الگوهای پیامک
    await db.execute('''
      CREATE TABLE SMSPatterns (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        Id TEXT,
        SMSType TINYINT DEFAULT 1,
        BillNumberPattern TEXT,
        PayNumberPattern TEXT,
        PatternType INTEGER DEFAULT 1,
        PatternName TEXT,
        PatternRegex TEXT,
        PatternText TEXT
      )
      ''');

    // تنظیمات — یک ردیف
    await db.execute('''
      CREATE TABLE SystemSettings (
        LocalAutoKey INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
        MonetaryUnit INTEGER DEFAULT 0,
        EnablePassword INTEGER DEFAULT 0,
        Password TEXT,
        SecretQuestionNo INTEGER DEFAULT -1,
        SecretQuestionAnswer TEXT,
        UseFingerprint INTEGER DEFAULT 0,
        ReadSMSBank INTEGER DEFAULT 0,
        ReadBillSMS INTEGER DEFAULT 0,
        ShowNotification INTEGER DEFAULT 1,
        SoundNotification INTEGER DEFAULT 1,
        DefaultOutcomeAccCode TEXT,
        DefaultIncomeAccCode TEXT,
        OutcomeForBankExpense TEXT,
        PriceForBankExpense NUMERIC DEFAULT 0,
        DefaultCashAccDetail TEXT,
        CheckSMSPasswordKey INTEGER DEFAULT 1,
        SpecialNumbers TEXT,
        SpecialBankAccountNo TEXT,
        SpecialBillNumber TEXT,
        UseRemainUntilDate INTEGER DEFAULT 1,
        BackupReminderDays INTEGER DEFAULT 3,
        LastBackupCheckedDate TEXT,
        ShowStaticIcons INTEGER DEFAULT 0
      )
      ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  // ---------------------------------------------------------------- تنه‌ها

  Future<void> reseed() async {
    final db = await database;
    await seedDatabase(db, force: true);
  }

  // ---------------------------------------------------------------- حساب‌ها

  Future<List<Account>> accounts({bool includeHidden = true}) async {
    final db = await database;
    final where = includeHidden ? null : 'Visibility = 1';
    final rows = await db.query(
      'Accounts',
      where: where,
      orderBy: 'CAST(Sequence AS INTEGER), CAST(AccCode AS INTEGER)',
    );
    return rows.map(Account.fromMap).toList();
  }

  /// دسته‌های یک گروه (6 = درآمد، 7 = هزینه) — فقط حساب‌های معین
  Future<List<Account>> categoriesOfGroup(int group, {bool includeHidden = false}) async {
    final db = await database;
    final visClause = includeHidden ? '' : ' AND Visibility = 1';
    final rows = await db.query(
      'Accounts',
      where: "AccountType = 2 AND substr(AccCode,1,1) = ?$visClause",
      whereArgs: ['$group'],
      orderBy: 'CAST(Sequence AS INTEGER), CAST(AccCode AS INTEGER)',
    );
    return rows.map(Account.fromMap).toList();
  }

  /// اولین کد آزاد برای دسته جدید در گروه (با در نظر گرفتن دسته‌های مخفی)
  Future<String> nextCategoryCode(int group) async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT AccCode FROM Accounts WHERE AccountType = 2 AND substr(AccCode,1,1) = ? "
      "ORDER BY CAST(AccCode AS INTEGER) DESC LIMIT 1",
      ['$group'],
    );
    if (rows.isEmpty) return '${group}01';
    final last = int.tryParse((rows.first['AccCode'] as String?) ?? '') ?? (group * 100);
    return '${last + 1}';
  }

  Future<Account?> accountByCode(String code) async {
    final db = await database;
    final rows = await db.query('Accounts', where: 'AccCode = ?', whereArgs: [code], limit: 1);
    return rows.isEmpty ? null : Account.fromMap(rows.first);
  }

  Future<List<Account>> accountsByCodes(List<String> codes) async {
    if (codes.isEmpty) return [];
    final db = await database;
    final placeholders = List.filled(codes.length, '?').join(',');
    final rows = await db.query(
      'Accounts',
      where: 'AccCode IN ($placeholders)',
      whereArgs: codes,
    );
    return rows.map(Account.fromMap).toList();
  }

  Future<int> upsertAccount(Account account) async {
    final db = await database;
    final existing = await accountByCode(account.code);
    if (existing == null) {
      return db.insert('Accounts', {
        ...account.toMap()..remove('Id'),
        'Id': account.code,
      });
    }
    return db.update(
      'Accounts',
      account.toMap()..remove('Id'),
      where: 'AccCode = ?',
      whereArgs: [account.code],
    );
  }

  Future<void> deleteAccount(String code) async {
    final db = await database;
    await db.delete('Accounts', where: 'AccCode = ?', whereArgs: [code]);
  }

  Future<void> saveCategoryOrder(List<Account> ordered) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < ordered.length; i++) {
      batch.update(
        'Accounts',
        {'Sequence': i + 1},
        where: 'AccCode = ?',
        whereArgs: [ordered[i].code],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> setAccountVisibility(String code, bool visible) async {
    final db = await database;
    await db.update(
      'Accounts',
      {'Visibility': visible ? 1 : 0},
      where: 'AccCode = ?',
      whereArgs: [code],
    );
  }

  // -------------------------------------------------------- حساب‌های تفصیلی

  Future<List<AccountDetail>> accountDetails({int? type, bool onlyVisible = true}) async {
    final db = await database;
    final clauses = <String>[];
    final args = <Object?>[];
    if (type != null) {
      clauses.add('AccountType = ?');
      args.add(type);
    }
    if (onlyVisible) clauses.add('Visibility = 1');
    final rows = await db.query(
      'AccountDetails',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'CAST(Sequence AS INTEGER), CAST(DetailCode AS INTEGER)',
    );
    return rows.map(AccountDetail.fromMap).toList();
  }

  Future<AccountDetail?> accountDetailByCode(String detailCode) async {
    final db = await database;
    final rows = await db.query(
      'AccountDetails',
      where: 'DetailCode = ?',
      whereArgs: [detailCode],
      limit: 1,
    );
    return rows.isEmpty ? null : AccountDetail.fromMap(rows.first);
  }

  Future<AccountDetail?> defaultCashDetail() async {
    final db = await database;
    final rows = await db.query(
      'AccountDetails',
      where: 'AccCode = ? AND IsDefault = 1 AND Visibility = 1',
      whereArgs: [AccCodes.cash],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AccountDetail.fromMap(rows.first);
  }

  Future<void> setDefaultDetail(String detailCode) async {
    final db = await database;
    await db.update('AccountDetails', {'IsDefault': 0}, where: 'AccCode = ?', whereArgs: [AccCodes.cash]);
    await db.update(
      'AccountDetails',
      {'IsDefault': 1},
      where: 'DetailCode = ?',
      whereArgs: [detailCode],
    );
  }

  Future<int> upsertDetail(AccountDetail detail) async {
    final db = await database;
    final existing = await accountDetailByCode(detail.detailCode);
    if (existing == null) {
      return db.insert('AccountDetails', {
        ...detail.toMap()..remove('Id'),
        'Id': detail.detailCode,
      });
    }
    return db.update(
      'AccountDetails',
      detail.toMap()..remove('Id'),
      where: 'DetailCode = ?',
      whereArgs: [detail.detailCode],
    );
  }

  Future<void> deleteDetail(String detailCode) async {
    final db = await database;
    await db.delete('AccountDetails', where: 'DetailCode = ?', whereArgs: [detailCode]);
  }

  /// آیا این حساب تفصیلی گردش دارد؟
  Future<bool> detailHasOperations(String detailCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM Operations WHERE CrAccDetailCode = ? OR DbAccDetailCode = ?',
      [detailCode, detailCode],
    );
    return ((rows.first['c'] as int?) ?? 0) > 0;
  }

  /// اولین کد تفصیلی آزاد برای یک حساب کل
  Future<String> nextDetailCode(String accCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT DetailCode FROM AccountDetails WHERE AccCode = ? ORDER BY CAST(DetailCode AS INTEGER) DESC LIMIT 1",
      [accCode],
    );
    if (rows.isEmpty) return '${accCode}01';
    final last = (rows.first['DetailCode'] as String?) ?? '${accCode}01';
    final numeric = int.tryParse(last) ?? 0;
    return '${numeric + 1}';
  }

  // ------------------------------------------------------------- اشخاص

  Future<List<Person>> persons({bool onlyVisible = true}) async {
    final db = await database;
    final rows = await db.query(
      'PersonInfo',
      where: onlyVisible ? 'ShowInMenu = 1' : null,
      orderBy: 'CAST(PersonSequence AS INTEGER), PersonName',
    );
    return rows.map(Person.fromMap).toList();
  }

  Future<Person?> personByDetailCode(String detailCode) async {
    final db = await database;
    final rows = await db.query(
      'PersonInfo',
      where: 'PersonDetailCode = ?',
      whereArgs: [detailCode],
      limit: 1,
    );
    return rows.isEmpty ? null : Person.fromMap(rows.first);
  }

  Future<int> upsertPerson(Person person) async {
    final db = await database;
    final data = person.toMap()..remove('Id');
    if ((data['PersonId'] as String?)?.isEmpty ?? true) {
      data['PersonId'] = person.detailCode;
    }
    final existing = await db.query(
      'PersonInfo',
      where: 'PersonDetailCode = ? OR (PersonId IS NOT NULL AND PersonId != "" AND PersonId = ?)',
      whereArgs: [person.detailCode, data['PersonId']],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return db.update(
        'PersonInfo',
        data,
        where: 'LocalAutoKey = ?',
        whereArgs: [existing.first['LocalAutoKey']],
      );
    }
    return db.insert('PersonInfo', data);
  }

  Future<void> deletePerson(String detailCode) async {
    final db = await database;
    await db.delete('PersonInfo', where: 'PersonDetailCode = ?', whereArgs: [detailCode]);
  }

  Future<bool> personHasOperations(String detailCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM Operations WHERE CrAccDetailCode = ? OR DbAccDetailCode = ?',
      [detailCode, detailCode],
    );
    return ((rows.first['c'] as int?) ?? 0) > 0;
  }

  Future<String> nextPersonDetailCode() async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT PersonDetailCode FROM PersonInfo ORDER BY CAST(PersonDetailCode AS INTEGER) DESC LIMIT 1",
    );
    if (rows.isEmpty) return '10301';
    final last = int.tryParse((rows.first['PersonDetailCode'] as String?) ?? '10301') ?? 10300;
    return '${last + 1}';
  }

  // ---------------------------------------------------------- تراکنش‌ها

  Future<int> insertOperation(Operation op) async {
    final db = await database;
    return db.insert('Operations', op.toMap()..remove('Id')..remove('LocalAutoKey')
      ..['Id'] = op.id);
  }

  Future<int> updateOperation(Operation op) async {
    final db = await database;
    return db.update(
      'Operations',
      op.toMap()..remove('Id')..remove('LocalAutoKey'),
      where: 'Id = ?',
      whereArgs: [op.id],
    );
  }

  Future<void> deleteOperation(String id) async {
    final db = await database;
    await db.delete('Operations', where: 'Id = ?', whereArgs: [id]);
  }

  Future<void> deleteOperationsBefore(String dbDate) async {
    final db = await database;
    await db.delete('Operations', where: 'Date < ?', whereArgs: [dbDate]);
  }

  Future<void> deleteAllOperations() async {
    final db = await database;
    await db.delete('Operations');
  }

  Future<Operation?> operationById(String id) async {
    final db = await database;
    final rows = await db.query('Operations', where: 'Id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Operation.fromMap(rows.first);
  }

  /// فهرست تراکنش‌ها با فیلتر
  Future<List<Operation>> operations({
    String? from,
    String? to,
    String? accCode,
    String? detailCode,
    String? searchText,
    int? addedBy,
    int limit = 500,
  }) async {
    final db = await database;
    final clauses = <String>[];
    final args = <Object?>[];

    if (from != null && from.isNotEmpty) {
      clauses.add('Date >= ?');
      args.add(from.replaceAll('/', ''));
    }
    if (to != null && to.isNotEmpty) {
      clauses.add('Date <= ?');
      args.add(to.replaceAll('/', ''));
    }
    if (accCode != null && accCode.isNotEmpty) {
      clauses.add('(CrAccCode = ? OR DbAccCode = ?)');
      args.addAll([accCode, accCode]);
    }
    if (detailCode != null && detailCode.isNotEmpty) {
      clauses.add('(CrAccDetailCode = ? OR DbAccDetailCode = ?)');
      args.addAll([detailCode, detailCode]);
    }
    if (searchText != null && searchText.trim().isNotEmpty) {
      clauses.add('(Description LIKE ? OR Price LIKE ?)');
      final t = '%${searchText.trim()}%';
      args.addAll([t, t]);
    }
    if (addedBy != null) {
      clauses.add('AddedBy = ?');
      args.add(addedBy);
    }

    final rows = await db.query(
      'Operations',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'Date DESC, Time DESC, LocalAutoKey DESC',
      limit: limit,
    );
    return rows.map(Operation.fromMap).toList();
  }

  /// پیشنهاد شرح بر اساس دسته (manageSuggestion)
  Future<List<String>> descriptionSuggestions(String accCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT DISTINCT Description FROM Operations '
      'WHERE (CrAccCode = ? OR DbAccCode = ?) AND Description IS NOT NULL AND Description != "" '
      'ORDER BY LocalAutoKey DESC LIMIT 15',
      [accCode, accCode],
    );
    return rows.map((r) => (r['Description'] as String?) ?? '').where((e) => e.isNotEmpty).toList();
  }

  Future<int> operationsCount() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM Operations');
    return ((rows.first['c'] as int?) ?? 0);
  }

  Future<Operation?> lastOperation() async {
    final db = await database;
    final rows = await db.query(
      'Operations',
      orderBy: 'Date DESC, Time DESC, LocalAutoKey DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Operation.fromMap(rows.first);
  }

  Future<String?> minOperationDate() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT MIN(Date) AS d FROM Operations');
    return rows.first['d'] as String?;
  }

  /// مانده یک حساب تفصیلی (بدون بازه)
  Future<double> detailBalance(String detailCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debtor) - SUM(creditor) AS s FROM ('
      "SELECT SUM(Price) AS creditor, 0 AS debtor FROM Operations WHERE CrAccDetailCode = ? "
      'UNION ALL '
      "SELECT 0 AS creditor, SUM(Price) AS debtor FROM Operations WHERE DbAccDetailCode = ?)",
      [detailCode, detailCode],
    );
    final v = rows.first['s'];
    return v is num ? v.toDouble() : 0;
  }

  /// مانده تا یک تاریخ (مشابه getSumByDetailCode با Date<=)
  Future<double> detailBalanceUntil(String detailCode, String dbDate) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debtor) - SUM(creditor) AS s FROM ('
      "SELECT SUM(Price) AS creditor, 0 AS debtor FROM Operations WHERE CrAccDetailCode = ? AND Date <= ? "
      'UNION ALL '
      "SELECT 0 AS creditor, SUM(Price) AS debtor FROM Operations WHERE DbAccDetailCode = ? AND Date <= ?)",
      [detailCode, dbDate, detailCode, dbDate],
    );
    final v = rows.first['s'];
    return v is num ? v.toDouble() : 0;
  }

  /// مانده قبل از یک تاریخ (Date < dbDate) برای مانده اول دوره
  Future<double> detailBalanceBefore(String detailCode, String dbDate) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debtor) - SUM(creditor) AS s FROM ('
      "SELECT SUM(Price) AS creditor, 0 AS debtor FROM Operations WHERE CrAccDetailCode = ? AND Date < ? "
      'UNION ALL '
      "SELECT 0 AS creditor, SUM(Price) AS debtor FROM Operations WHERE DbAccDetailCode = ? AND Date < ?)",
      [detailCode, dbDate, detailCode, dbDate],
    );
    final v = rows.first['s'];
    return v is num ? v.toDouble() : 0;
  }

  /// مانده یک حساب کل (بدون تفصیل)
  Future<double> accountBalance(String accCode) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debtor) - SUM(creditor) AS s FROM ('
      "SELECT SUM(Price) AS creditor, 0 AS debtor FROM Operations WHERE CrAccCode = ? "
      'UNION ALL '
      "SELECT 0 AS creditor, SUM(Price) AS debtor FROM Operations WHERE DbAccCode = ?)",
      [accCode, accCode],
    );
    final v = rows.first['s'];
    return v is num ? v.toDouble() : 0;
  }

  /// گردش یک حساب تفصیلی در بازه — معادل getSumByDetailCode + فهرست تراکنش‌ها
  Future<List<TurnoverRow>> turnover({
    required String detailCode,
    String? from,
    String? to,
    double openingBalance = 0.0,
  }) async {
    final db = await database;
    final clauses = <String>[];
    final dateArgs = <Object?>[];

    if (from != null && from.isNotEmpty) {
      clauses.add('Date >= ?');
      dateArgs.add(from.replaceAll('/', ''));
    }
    if (to != null && to.isNotEmpty) {
      clauses.add('Date <= ?');
      dateArgs.add(to.replaceAll('/', ''));
    }
    final where = clauses.isEmpty
        ? '(CrAccDetailCode = ? OR DbAccDetailCode = ?)'
        : '(CrAccDetailCode = ? OR DbAccDetailCode = ?) AND ${clauses.join(' AND ')}';

    final rows = await db.rawQuery(
      'SELECT Date, Id, Description, '
      "CASE WHEN DbAccDetailCode = ? THEN Price ELSE 0 END AS debtor, "
      "CASE WHEN CrAccDetailCode = ? THEN Price ELSE 0 END AS creditor "
      'FROM Operations WHERE $where '
      'ORDER BY Date ASC, Time ASC, LocalAutoKey ASC',
      [detailCode, detailCode, detailCode, detailCode, ...dateArgs],
    );

    var balance = openingBalance;
    final out = <TurnoverRow>[];
    for (final r in rows) {
      final debit = ((r['debtor'] as num?) ?? 0).toDouble();
      final credit = ((r['creditor'] as num?) ?? 0).toDouble();
      balance += debit - credit;
      out.add(TurnoverRow(
        date: (r['Date'] as String?) ?? '',
        docId: (r['Id'] as String?) ?? '',
        description: (r['Description'] as String?) ?? '',
        debit: debit,
        credit: credit,
        balance: balance,
      ));
    }
    return out;
  }

  /// جمع یک حساب تفصیلی در بازه
  Future<BalanceResult> detailBalanceInRange(String detailCode, String from, String to) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT SUM(debtor) AS d, SUM(creditor) AS c FROM ('
      "SELECT Price AS creditor, 0 AS debtor FROM Operations "
      'WHERE CrAccDetailCode = ? AND Date >= ? AND Date <= ? '
      'UNION ALL '
      "SELECT 0 AS creditor, Price AS debtor FROM Operations "
      'WHERE DbAccDetailCode = ? AND Date >= ? AND Date <= ?)',
      [detailCode, from, to, detailCode, from, to],
    );
    final r = rows.first;
    return BalanceResult(
      credit: ((r['c'] as num?) ?? 0).toDouble(),
      debit: ((r['d'] as num?) ?? 0).toDouble(),
    );
  }

  /// جمع هزینه/درآمد هر دسته در بازه — برای نمودار آماری
  Future<List<CategorySum>> categorySums({
    required String from,
    required String to,
    required int group,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT a.AccCode AS code, a.Description AS title, '
      "SUM(CASE WHEN o.DbAccCode = a.AccCode THEN o.Price ELSE 0 END) - "
      "SUM(CASE WHEN o.CrAccCode = a.AccCode THEN o.Price ELSE 0 END) AS amount "
      'FROM Accounts a LEFT JOIN Operations o '
      'ON (o.DbAccCode = a.AccCode OR o.CrAccCode = a.AccCode) '
      'AND o.Date >= ? AND o.Date <= ? '
      "WHERE substr(a.AccCode,1,1) = ? AND a.AccountType = 2 AND a.Visibility = 1 "
      'GROUP BY a.AccCode, a.Description '
      'HAVING ABS(amount) > 0 '
      'ORDER BY ABS(amount) DESC',
      [from, to, '$group'],
    );
    return rows
        .map((r) => CategorySum(
              code: (r['code'] as String?) ?? '',
              title: (r['title'] as String?) ?? '',
              amount: ((r['amount'] as num?) ?? 0).toDouble().abs(),
              color: 0xFF186D55,
            ))
        .toList();
  }

  /// جمع ماهانه درآمد و هزینه — برای نمودار مقایسه‌ای
  Future<List<MonthlySum>> monthlySums(String fromYear, String toYear) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT substr(Date,1,4) AS y, substr(Date,5,2) AS m, '
      "SUM(CASE WHEN substr(DbAccCode,1,1) = '7' THEN Price ELSE 0 END) AS outcome, "
      "SUM(CASE WHEN substr(CrAccCode,1,1) = '6' THEN Price ELSE 0 END) AS income "
      'FROM Operations '
      'WHERE substr(Date,1,4) >= ? AND substr(Date,1,4) <= ? '
      'GROUP BY y, m ORDER BY y, m',
      [fromYear, toYear],
    );
    return rows.map((r) {
      final y = (r['y'] as String?) ?? '';
      final m = (r['m'] as String?) ?? '';
      final mi = int.tryParse(m) ?? 1;
      final label = mi >= 1 && mi <= 12 ? kJalaliMonths[mi - 1] : m;
      return MonthlySum(
        label: '$label $y',
        income: ((r['income'] as num?) ?? 0).toDouble(),
        outcome: ((r['outcome'] as num?) ?? 0).toDouble(),
      );
    }).toList();
  }

  /// جمع کلی درآمد/هزینه در بازه
  Future<({double income, double outcome})> totals(String from, String to) async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT SUM(CASE WHEN substr(CrAccCode,1,1) = '6' THEN Price ELSE 0 END) AS income, "
      "SUM(CASE WHEN substr(DbAccCode,1,1) = '7' THEN Price ELSE 0 END) AS outcome "
      'FROM Operations WHERE Date >= ? AND Date <= ?',
      [from, to],
    );
    final r = rows.first;
    return (
      income: ((r['income'] as num?) ?? 0).toDouble(),
      outcome: ((r['outcome'] as num?) ?? 0).toDouble(),
    );
  }

  /// مجموع درآمد و هزینه به تفکیک هر ماه (برای نمودار میله‌ای سال)
  Future<List<MonthlySum>> yearMonthlySums(int jalaliYear) async {
    final db = await database;
    final rows = await db.rawQuery(
      "SELECT substr(Date,5,2) AS m, "
      "SUM(CASE WHEN substr(DbAccCode,1,1) = '7' THEN Price ELSE 0 END) AS outcome, "
      "SUM(CASE WHEN substr(CrAccCode,1,1) = '6' THEN Price ELSE 0 END) AS income "
      'FROM Operations WHERE substr(Date,1,4) = ? GROUP BY m ORDER BY m',
      ['$jalaliYear'],
    );
    final found = {
      for (final r in rows)
        (r['m'] as String?) ?? '': (
              income: ((r['income'] as num?) ?? 0).toDouble(),
              outcome: ((r['outcome'] as num?) ?? 0).toDouble(),
            )
    };
    final out = <MonthlySum>[];
    for (var m = 1; m <= 12; m++) {
      final v = found[m.toString().padLeft(2, '0')] ?? (income: 0.0, outcome: 0.0);
      out.add(MonthlySum(
        label: kJalaliMonths[m - 1],
        income: v.income,
        outcome: v.outcome,
      ));
    }
    return out;
  }

  /// مجموع درآمد/هزینه هر دسته در یک ماه مشخص (نمودار مقایسه‌ای)
  Future<List<CategorySum>> categorySumsForMonth({
    required String yearMonth,
    required int group,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT a.AccCode AS code, a.Description AS title, '
      "SUM(CASE WHEN o.DbAccCode = a.AccCode THEN o.Price ELSE 0 END) - "
      "SUM(CASE WHEN o.CrAccCode = a.AccCode THEN o.Price ELSE 0 END) AS amount "
      'FROM Accounts a LEFT JOIN Operations o '
      'ON (o.DbAccCode = a.AccCode OR o.CrAccCode = a.AccCode) '
      "AND substr(o.Date,1,6) = ? "
      "WHERE substr(a.AccCode,1,1) = ? AND a.AccountType = 2 AND a.Visibility = 1 "
      'GROUP BY a.AccCode, a.Description '
      'HAVING ABS(amount) > 0 '
      'ORDER BY ABS(amount) DESC',
      [yearMonth, '$group'],
    );
    return rows
        .map((r) => CategorySum(
              code: (r['code'] as String?) ?? '',
              title: (r['title'] as String?) ?? '',
              amount: ((r['amount'] as num?) ?? 0).toDouble().abs(),
              color: 0xFF186D55,
            ))
        .toList();
  }

  /// جمع هزینه‌ها به تفکیک ماه برای نمودار خطی یک دسته
  Future<List<MonthlySum>> categoryMonthlySums(String accCode, String fromYear, String toYear) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT substr(Date,1,4) AS y, substr(Date,5,2) AS m, '
      "SUM(CASE WHEN DbAccCode = ? THEN Price ELSE 0 END) - "
      "SUM(CASE WHEN CrAccCode = ? THEN Price ELSE 0 END) AS amount "
      'FROM Operations WHERE (DbAccCode = ? OR CrAccCode = ?) '
      'AND substr(Date,1,4) >= ? AND substr(Date,1,4) <= ? '
      'GROUP BY y, m ORDER BY y, m',
      [accCode, accCode, accCode, accCode, fromYear, toYear],
    );
    return rows.map((r) {
      final y = (r['y'] as String?) ?? '';
      final mi = int.tryParse((r['m'] as String?) ?? '1') ?? 1;
      return MonthlySum(
        label: '${kJalaliMonths[mi - 1]} $y',
        income: 0,
        outcome: ((r['amount'] as num?) ?? 0).toDouble().abs(),
      );
    }).toList();
  }

  /// مانده همه حساب‌های تفصیلی یک حساب کل
  Future<List<MapEntry<AccountDetail, double>>> detailBalances(String accCode) async {
    final details = await accountDetails(onlyVisible: true);
    final result = <MapEntry<AccountDetail, double>>[];
    for (final d in details.where((d) => d.accCode == accCode)) {
      result.add(MapEntry(d, await detailBalance(d.detailCode)));
    }
    return result;
  }

  // ------------------------------------------------------------- پیامک‌ها

  Future<int> insertBankMessage(BankMessage m) async {
    final db = await database;
    return db.insert('BankMessages', m.toMap()..remove('LocalAutoKey'));
  }

  Future<List<BankMessage>> bankMessages({bool onlyUnmanaged = false}) async {
    final db = await database;
    final rows = await db.query(
      'BankMessages',
      where: onlyUnmanaged ? 'ManagedStatus = 0' : null,
      orderBy: 'ReceivedDate DESC, LocalAutoKey DESC',
    );
    return rows.map(BankMessage.fromMap).toList();
  }

  Future<void> updateBankMessageStatus(String id, int status) async {
    final db = await database;
    await db.update(
      'BankMessages',
      {'ManagedStatus': status},
      where: 'Id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteBankMessages() async {
    final db = await database;
    await db.delete('BankMessages');
  }

  Future<void> deleteBankMessage(String id) async {
    final db = await database;
    await db.delete('BankMessages', where: 'Id = ?', whereArgs: [id]);
  }

  Future<int> insertBillMessage(BillMessage m) async {
    final db = await database;
    return db.insert('BillMessages', m.toMap()..remove('LocalAutoKey'));
  }

  Future<List<BillMessage>> billMessages({bool onlyUnmanaged = false}) async {
    final db = await database;
    final rows = await db.query(
      'BillMessages',
      where: onlyUnmanaged ? 'ManagedStatus = 0' : null,
      orderBy: 'ReceivedDate DESC, LocalAutoKey DESC',
    );
    return rows.map(BillMessage.fromMap).toList();
  }

  Future<void> updateBillMessageStatus(String id, int status) async {
    final db = await database;
    await db.update(
      'BillMessages',
      {'ManagedStatus': status},
      where: 'Id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteBillMessages() async {
    final db = await database;
    await db.delete('BillMessages');
  }

  Future<int> bankMessagesUnmanagedCount() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM BankMessages WHERE ManagedStatus = 0',
    );
    return ((rows.first['c'] as int?) ?? 0);
  }

  Future<int> billMessagesUnmanagedCount() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM BillMessages WHERE ManagedStatus = 0',
    );
    return ((rows.first['c'] as int?) ?? 0);
  }

  Future<bool> billMessageExists(String billNumber, String payNumber) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM BillMessages WHERE BillNumber = ? AND PayNumber = ?',
      [billNumber, payNumber],
    );
    return ((rows.first['c'] as int?) ?? 0) > 0;
  }

  // --------------------------------------------------------------- بانک‌ها

  Future<List<Map<String, String>>> banks() async {
    final db = await database;
    final rows = await db.query('Banks');
    return rows
        .map((r) => {
              'fa': (r['BankNameFa'] as String?) ?? '',
              'en': (r['BankNameEn'] as String?) ?? '',
              'keys': (r['BankNameFaKeys'] as String?) ?? '',
              'url': (r['BankUrl'] as String?) ?? '',
              'icon': (r['BankIcon'] as String?) ?? '',
              'sender': (r['Sender'] as String?) ?? '',
            })
        .toList();
  }

  // -------------------------------------------------------------- تنظیمات

  Future<AppSettings> settings() async {
    final db = await database;
    final rows = await db.query('SystemSettings', limit: 1);
    if (rows.isEmpty) return AppSettings();
    return AppSettings.fromMap(rows.first);
  }

  Future<void> saveSettings(AppSettings s) async {
    final db = await database;
    final rows = await db.query('SystemSettings', limit: 1);
    if (rows.isEmpty) {
      await db.insert('SystemSettings', s.toMap());
    } else {
      final id = rows.first['LocalAutoKey'];
      await db.update('SystemSettings', s.toMap(), where: 'LocalAutoKey = ?', whereArgs: [id]);
    }
  }

  Future<List<Map<String, Object?>>> smsPatterns({int? type}) async {
    final db = await database;
    final rows = await db.query(
      'SMSPatterns',
      where: type == null ? null : 'SMSType = ?',
      whereArgs: type == null ? null : [type],
    );
    return rows;
  }

  Future<void> addSmsPattern({
    required int smsType,
    required String billPattern,
    required String payPattern,
  }) async {
    final db = await database;
    await db.insert('SMSPatterns', {
      'SMSType': smsType,
      'BillNumberPattern': billPattern,
      'PayNumberPattern': payPattern,
    });
  }

  Future<void> deleteSmsPattern(int localAutoKey) async {
    final db = await database;
    await db.delete('SMSPatterns', where: 'LocalAutoKey = ?', whereArgs: [localAutoKey]);
  }

  Future<List<Map<String, Object?>>> bankPasswordPatterns() async {
    final db = await database;
    return db.query('SMSPatterns', where: 'PatternType = 1');
  }

  // ------------------------------------------------------------- پشتیبان

  static const _backupTables = <String>{
    'Accounts',
    'Operations',
    'AccountDetails',
    'PersonInfo',
    'BankMessages',
    'BillMessages',
    'SMSPatterns',
    'SystemSettings',
  };

  Future<Map<String, List<Map<String, Object?>>>> exportAll() async {
    final db = await database;
    return {
      'Accounts': await db.query('Accounts'),
      'Operations': await db.query('Operations'),
      'AccountDetails': await db.query('AccountDetails'),
      'PersonInfo': await db.query('PersonInfo'),
      'BankMessages': await db.query('BankMessages'),
      'BillMessages': await db.query('BillMessages'),
      'SMSPatterns': await db.query('SMSPatterns'),
      'SystemSettings': await db.query('SystemSettings'),
    };
  }

  Future<void> importAll(Map<String, dynamic> data) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final entry in data.entries) {
        if (!_backupTables.contains(entry.key)) continue;
        final rows = entry.value;
        if (rows is List) {
          await txn.delete(entry.key);
          for (final row in rows) {
            if (row is Map) {
              final clean = Map<String, Object?>.from(row)..remove('LocalAutoKey');
              await txn.insert(
                entry.key,
                clean,
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }
      }
    });
  }
}
