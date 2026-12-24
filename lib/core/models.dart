/// مدل‌های داده — معادل کلاس‌های entity و classes نسخه اندروید
library;

/// حساب کل / معین (جدول Accounts)
class Account {
  Account({
    this.localId,
    required this.code,
    required this.title,
    this.accountType = 2,
    this.color,
    this.image,
    this.sort = 0,
    this.explanation = '',
    this.visible = true,
    this.isDefault = false,
    this.status = 0,
    this.tag = '',
  });

  final int? localId;
  final String code;
  final String title;
  final int accountType; // 1 = گروه، 2 = حساب
  final String? color;
  final String? image; // نام آیکن در assets/icons یا مسیر تصویر
  final int sort;
  final String explanation;
  final bool visible;
  final bool isDefault;
  final int status;
  final String tag;

  bool get isGroup => accountType == 1;

  String get groupCode => code.length >= 1 ? code.substring(0, 1) : code;

  /// مسیر آیکن برای نمایش
  String get assetImage => 'assets/icons/${image ?? 'other_expenses'}.png';

  Map<String, Object?> toMap() => {
        'Id': localId,
        'AccountType': accountType,
        'AccCode': code,
        'Description': title,
        'Color': color,
        'Image': image,
        'Sequence': sort,
        'Explanation': explanation,
        'Visibility': visible ? 1 : 0,
        'IsDefault': isDefault ? 1 : 0,
        'Status': status,
        'Tag': tag,
      };

  factory Account.fromMap(Map<String, Object?> m) => Account(
        localId: m['LocalAutoKey'] as int?,
        code: (m['AccCode'] ?? '') as String,
        title: (m['Description'] ?? '') as String,
        accountType: (m['AccountType'] ?? 2) as int,
        color: m['Color'] as String?,
        image: m['Image'] as String?,
        sort: (m['Sequence'] ?? 0) as int,
        explanation: (m['Explanation'] ?? '') as String,
        visible: ((m['Visibility'] ?? 1) as int) == 1,
        isDefault: ((m['IsDefault'] ?? 0) as int) == 1,
        status: (m['Status'] ?? 0) as int,
        tag: (m['Tag'] ?? '') as String,
      );

  Account copyWith({
    String? title,
    String? color,
    String? image,
    int? sort,
    String? explanation,
    bool? visible,
    bool? isDefault,
    int? status,
    String? tag,
  }) =>
      Account(
        localId: localId,
        code: code,
        title: title ?? this.title,
        accountType: accountType,
        color: color ?? this.color,
        image: image ?? this.image,
        sort: sort ?? this.sort,
        explanation: explanation ?? this.explanation,
        visible: visible ?? this.visible,
        isDefault: isDefault ?? this.isDefault,
        status: status ?? this.status,
        tag: tag ?? this.tag,
      );
}

/// حساب تفصیلی (کیف پول / صندوق / حساب بانکی) — جدول AccountDetails
class AccountDetail {
  AccountDetail({
    this.localId,
    required this.accCode,
    required this.detailCode,
    required this.title,
    this.accountType = 1,
    this.accountNo = '',
    this.shabaCode = '',
    this.cardNo = '',
    this.branch = '',
    this.currencyType = 0,
    this.color,
    this.image,
    this.sequence = 0,
    this.visible = true,
    this.isDefault = false,
    this.status = 0,
    this.addDate = '',
    this.tag = '',
  });

  final int? localId;
  final String accCode; // کد حساب کل (مثلاً 101 یا 102)
  final String detailCode; // کد تفصیلی (مثلاً 2310)
  final String title;
  final int accountType; // 1 = نقدی/کیف پول، 2 = بانکی
  final String accountNo;
  final String shabaCode;
  final String cardNo;
  final String branch;
  final int currencyType;
  final String? color;
  final String? image;
  final int sequence;
  final bool visible;
  final bool isDefault;
  final int status;
  final String addDate;
  final String tag;

  bool get isBank => accountType == 2;

  String get assetImage => 'assets/icons/${image ?? 'wallet'}.png';

  Map<String, Object?> toMap() => {
        'Id': localId,
        'AccCode': accCode,
        'DetailCode': detailCode,
        'AccountType': accountType,
        'Description': title,
        'Color': color,
        'Image': image,
        'AccountNo': accountNo,
        'ShabaCode': shabaCode,
        'AccessCardNo': cardNo,
        'BranchInfo': branch,
        'CurrencyType': currencyType,
        'Sequence': sequence,
        'Visibility': visible ? 1 : 0,
        'IsDefault': isDefault ? 1 : 0,
        'Status': status,
        'AddDate': addDate,
        'Tag': tag,
      };

  factory AccountDetail.fromMap(Map<String, Object?> m) => AccountDetail(
        localId: m['LocalAutoKey'] as int?,
        accCode: (m['AccCode'] ?? '') as String,
        detailCode: (m['DetailCode'] ?? '') as String,
        title: (m['Description'] ?? '') as String,
        accountType: (m['AccountType'] ?? 1) as int,
        accountNo: (m['AccountNo'] ?? '') as String,
        shabaCode: (m['ShabaCode'] ?? '') as String,
        cardNo: (m['AccessCardNo'] ?? '') as String,
        branch: (m['BranchInfo'] ?? '') as String,
        currencyType: (m['CurrencyType'] ?? 0) as int,
        color: m['Color'] as String?,
        image: m['Image'] as String?,
        sequence: (m['Sequence'] ?? 0) as int,
        visible: ((m['Visibility'] ?? 1) as int) == 1,
        isDefault: ((m['IsDefault'] ?? 0) as int) == 1,
        status: (m['Status'] ?? 0) as int,
        addDate: (m['AddDate'] ?? '') as String,
        tag: (m['Tag'] ?? '') as String,
      );
}

/// شخص / طرف حساب — جدول PersonInfo
class Person {
  Person({
    this.localId,
    this.personId = '',
    required this.name,
    this.code = '',
    this.color,
    this.image,
    this.description = '',
    this.sequence = 0,
    this.isContact = false,
    this.showInMenu = true,
    this.createdAt = '',
    this.modifiedAt = '',
    this.detailCode = '',
  });

  final int? localId;
  final String personId;
  final String name;
  final String code;
  final String? color;
  final String? image;
  final String description;
  final int sequence;
  final bool isContact;
  final bool showInMenu;
  final String createdAt;
  final String modifiedAt;
  final String detailCode;

  /// کد تفصیلی شخص در حساب 103 (بدهکاران)
  String get debtorDetailCode => detailCode;

  Map<String, Object?> toMap() => {
        'Id': localId,
        'PersonId': personId,
        'PersonName': name,
        'PersonCode': code,
        'PersonColor': color,
        'PersonImage': image,
        'PersonDescription': description,
        'PersonSequence': sequence,
        'IsContact': isContact ? 1 : 0,
        'ShowInMenu': showInMenu ? 1 : 0,
        'CreatedDateTime': createdAt,
        'ModifiedDateTime': modifiedAt,
        'PersonDetailCode': detailCode,
      };

  factory Person.fromMap(Map<String, Object?> m) => Person(
        localId: m['LocalAutoKey'] as int?,
        personId: (m['PersonId'] ?? '') as String,
        name: (m['PersonName'] ?? '') as String,
        code: (m['PersonCode'] ?? '') as String,
        color: m['PersonColor'] as String?,
        image: m['PersonImage'] as String?,
        description: (m['PersonDescription'] ?? '') as String,
        sequence: (m['PersonSequence'] ?? 0) as int,
        isContact: ((m['IsContact'] ?? 0) as int) == 1,
        showInMenu: ((m['ShowInMenu'] ?? 1) as int) == 1,
        createdAt: (m['CreatedDateTime'] ?? '') as String,
        modifiedAt: (m['ModifiedDateTime'] ?? '') as String,
        detailCode: (m['PersonDetailCode'] ?? '') as String,
      );
}

/// تراکنش دفترداری (دوطرفه) — جدول Operations
class Operation {
  Operation({
    this.localId,
    required this.id,
    required this.price,
    required this.date,
    required this.time,
    this.description = '',
    required this.crAccCode,
    required this.crAccTitle,
    required this.dbAccCode,
    required this.dbAccTitle,
    this.crDetailCode,
    this.crDetailTitle,
    this.dbDetailCode,
    this.dbDetailTitle,
    this.monetaryUnit = 0,
    this.addedBy = 0,
    this.tag = '',
    this.addTime = '',
    this.editTime = '',
    this.status = 0,
    this.imagePath,
    this.operationType = 0,
  });

  final int? localId;
  final String id; // UUID
  final double price;
  final String date; // yyyymmdd
  final String time; // HH:mm
  final String description;
  final String crAccCode;
  final String crAccTitle;
  final String dbAccCode;
  final String dbAccTitle;
  final String? crDetailCode;
  final String? crDetailTitle;
  final String? dbDetailCode;
  final String? dbDetailTitle;
  final int monetaryUnit;
  final int addedBy;
  final String tag;
  final String addTime;
  final String editTime;
  final int status;
  final String? imagePath;
  final int operationType;

  /// معکوس کردن بدهکار/بستانکار (Reverse در نسخه اصلی)
  Operation reversed() => Operation(
        localId: localId,
        id: id,
        price: price,
        date: date,
        time: time,
        description: description,
        crAccCode: dbAccCode,
        crAccTitle: dbAccTitle,
        dbAccCode: crAccCode,
        dbAccTitle: crAccTitle,
        crDetailCode: dbDetailCode,
        crDetailTitle: dbDetailTitle,
        dbDetailCode: crDetailCode,
        dbDetailTitle: crDetailTitle,
        monetaryUnit: monetaryUnit,
        addedBy: addedBy,
        tag: tag,
        addTime: addTime,
        editTime: editTime,
        status: status,
        imagePath: imagePath,
        operationType: operationType,
      );

  Map<String, Object?> toMap() => {
        'Id': id,
        'Price': price,
        'Date': date,
        'Time': time,
        'Description': description,
        'CrAccCode': crAccCode,
        'CrAccTitle': crAccTitle,
        'DbAccCode': dbAccCode,
        'DbAccTitle': dbAccTitle,
        'CrAccDetailCode': crDetailCode,
        'CrAccDetailTitle': crDetailTitle,
        'DbAccDetailCode': dbDetailCode,
        'DbAccDetailTitle': dbDetailTitle,
        'MonetaryUnit': monetaryUnit,
        'AddedBy': addedBy,
        'Tag': tag,
        'AddTime': addTime,
        'EditTime': editTime,
        'Status': status,
        'Image': imagePath,
        'OperationType': operationType,
      };

  factory Operation.fromMap(Map<String, Object?> m) => Operation(
        localId: m['LocalAutoKey'] as int?,
        id: (m['Id'] ?? '') as String,
        price: (m['Price'] as num?)?.toDouble() ?? 0,
        date: (m['Date'] ?? '') as String,
        time: (m['Time'] ?? '') as String,
        description: (m['Description'] ?? '') as String,
        crAccCode: (m['CrAccCode'] ?? '') as String,
        crAccTitle: (m['CrAccTitle'] ?? '') as String,
        dbAccCode: (m['DbAccCode'] ?? '') as String,
        dbAccTitle: (m['DbAccTitle'] ?? '') as String,
        crDetailCode: m['CrAccDetailCode'] as String?,
        crDetailTitle: m['CrAccDetailTitle'] as String?,
        dbDetailCode: m['DbAccDetailCode'] as String?,
        dbDetailTitle: m['DbAccDetailTitle'] as String?,
        monetaryUnit: (m['MonetaryUnit'] ?? 0) as int,
        addedBy: (m['AddedBy'] ?? 0) as int,
        tag: (m['Tag'] ?? '') as String,
        addTime: (m['AddTime'] ?? '') as String,
        editTime: (m['EditTime'] ?? '') as String,
        status: (m['Status'] ?? 0) as int,
        imagePath: m['Image'] as String?,
        operationType: (m['OperationType'] ?? 0) as int,
      );
}

/// پیامک بانکی خوانده‌شده — جدول BankMessages
class BankMessage {
  BankMessage({
    this.localId,
    required this.id,
    required this.text,
    required this.sender,
    required this.receivedDate,
    required this.receivedTime,
    this.managedStatus = 0,
    this.operationType = '',
    this.price = '',
    this.smsDate = '',
    this.smsTime = '',
    this.bankName = '',
    this.bankIcon = '',
  });

  final int? localId;
  final String id;
  final String text;
  final String sender;
  final String receivedDate;
  final String receivedTime;
  final int managedStatus;
  final String operationType;
  final String price;
  final String smsDate;
  final String smsTime;
  final String bankName;
  final String bankIcon;

  bool get isManaged => managedStatus == 1 || managedStatus == 3;

  Map<String, Object?> toMap() => {
        'Id': id,
        'SMSText': text,
        'SMSSender': sender,
        'ReceivedDate': receivedDate,
        'ReceivedTime': receivedTime,
        'ManagedStatus': managedStatus,
        'OperationType': operationType,
        'Price': price,
        'SMSDate': smsDate,
        'SMSTime': smsTime,
        'BankName': bankName,
        'BankIcon': bankIcon,
      };

  factory BankMessage.fromMap(Map<String, Object?> m) => BankMessage(
        localId: m['LocalAutoKey'] as int?,
        id: (m['Id'] ?? '') as String,
        text: (m['SMSText'] ?? '') as String,
        sender: (m['SMSSender'] ?? '') as String,
        receivedDate: (m['ReceivedDate'] ?? '') as String,
        receivedTime: (m['ReceivedTime'] ?? '') as String,
        managedStatus: (m['ManagedStatus'] ?? 0) as int,
        operationType: (m['OperationType'] ?? '') as String,
        price: (m['Price'] ?? '') as String,
        smsDate: (m['SMSDate'] ?? '') as String,
        smsTime: (m['SMSTime'] ?? '') as String,
        bankName: (m['BankName'] ?? '') as String,
        bankIcon: (m['BankIcon'] ?? '') as String,
      );
}

/// پیامک قبض — جدول BillMessages
class BillMessage {
  BillMessage({
    this.localId,
    required this.id,
    required this.text,
    required this.sender,
    required this.receivedDate,
    required this.receivedTime,
    this.managedStatus = 0,
    this.periodName = '',
    this.billType = '',
    this.billTypeNumber = 0,
    this.billNumber = '',
    this.payNumber = '',
    this.previousDebt = '',
    this.price = '',
    this.paymentDeadlines = '',
    this.smsDate = '',
    this.smsTime = '',
    this.payDate = '',
    this.payTime = '',
  });

  final int? localId;
  final String id;
  final String text;
  final String sender;
  final String receivedDate;
  final String receivedTime;
  final int managedStatus;
  final String periodName;
  final String billType;
  final int billTypeNumber;
  final String billNumber;
  final String payNumber;
  final String previousDebt;
  final String price;
  final String paymentDeadlines;
  final String smsDate;
  final String smsTime;
  final String payDate;
  final String payTime;

  Map<String, Object?> toMap() => {
        'Id': id,
        'SMSText': text,
        'SMSSender': sender,
        'ReceivedDate': receivedDate,
        'ReceivedTime': receivedTime,
        'ManagedStatus': managedStatus,
        'PeriodName': periodName,
        'BillType': billType,
        'BillTypeNumber': billTypeNumber,
        'BillNumber': billNumber,
        'PayNumber': payNumber,
        'PreviousDebt': price.isEmpty ? null : previousDebt,
        'Price': price,
        'PaymentDeadlines': paymentDeadlines,
        'SMSDate': smsDate,
        'SMSTime': smsTime,
        'PayDate': payDate,
        'PayTime': payTime,
      };

  factory BillMessage.fromMap(Map<String, Object?> m) => BillMessage(
        localId: m['LocalAutoKey'] as int?,
        id: (m['Id'] ?? '') as String,
        text: (m['SMSText'] ?? '') as String,
        sender: (m['SMSSender'] ?? '') as String,
        receivedDate: (m['ReceivedDate'] ?? '') as String,
        receivedTime: (m['ReceivedTime'] ?? '') as String,
        managedStatus: (m['ManagedStatus'] ?? 0) as int,
        periodName: (m['PeriodName'] ?? '') as String,
        billType: (m['BillType'] ?? '') as String,
        billTypeNumber: (m['BillTypeNumber'] ?? 0) as int,
        billNumber: (m['BillNumber'] ?? '') as String,
        payNumber: (m['PayNumber'] ?? '') as String,
        previousDebt: (m['PreviousDebt'] ?? '') as String,
        price: (m['Price'] ?? '') as String,
        paymentDeadlines: (m['PaymentDeadlines'] ?? '') as String,
        smsDate: (m['SMSDate'] ?? '') as String,
        smsTime: (m['SMSTime'] ?? '') as String,
        payDate: (m['PayDate'] ?? '') as String,
        payTime: (m['PayTime'] ?? '') as String,
      );
}

/// تنظیمات برنامه — جدول SystemSettings (یک ردیف)
class AppSettings {
  AppSettings({
    this.monetaryUnit = 0,
    this.enablePassword = false,
    this.passwordHash = '',
    this.secretQuestionNo = -1,
    this.secretQuestionAnswer = '',
    this.useFingerprint = false,
    this.readBankSms = false,
    this.readBillSms = false,
    this.showNotification = true,
    this.soundNotification = true,
    this.defaultOutcomeAccCode = '725',
    this.defaultIncomeAccCode = '601',
    this.defaultOutcomeForBankExpense = '724',
    this.defaultPriceForBankExpense = 0,
    this.defaultCashAccDetail = '2310',
    this.checkSmsPasswordKey = true,
    this.specialNumbers = '',
    this.specialBankAccountNo = '',
    this.specialBillNumber = '',
    this.useRemainUntilDate = true,
    this.backupReminderDays = 3,
    this.lastBackupDate = '',
    this.showStaticIcons = false,
  });

  int monetaryUnit;
  bool enablePassword;
  String passwordHash;
  int secretQuestionNo;
  String secretQuestionAnswer;
  bool useFingerprint;
  bool readBankSms;
  bool readBillSms;
  bool showNotification;
  bool soundNotification;
  String defaultOutcomeAccCode;
  String defaultIncomeAccCode;
  String defaultOutcomeForBankExpense;
  double defaultPriceForBankExpense;
  String defaultCashAccDetail;
  bool checkSmsPasswordKey;
  String specialNumbers;
  String specialBankAccountNo;
  String specialBillNumber;
  bool useRemainUntilDate;
  int backupReminderDays;
  String lastBackupDate;
  bool showStaticIcons;

  Map<String, Object?> toMap() => {
        'MonetaryUnit': monetaryUnit,
        'EnablePassword': enablePassword ? 1 : 0,
        'Password': passwordHash,
        'SecretQuestionNo': secretQuestionNo,
        'SecretQuestionAnswer': secretQuestionAnswer,
        'UseFingerprint': useFingerprint ? 1 : 0,
        'ReadSMSBank': readBankSms ? 1 : 0,
        'ReadBillSMS': readBillSms ? 1 : 0,
        'ShowNotification': showNotification ? 1 : 0,
        'SoundNotification': soundNotification ? 1 : 0,
        'DefaultOutcomeAccCode': defaultOutcomeAccCode,
        'DefaultIncomeAccCode': defaultIncomeAccCode,
        'OutcomeForBankExpense': defaultOutcomeForBankExpense,
        'PriceForBankExpense': defaultPriceForBankExpense,
        'DefaultCashAccDetail': defaultCashAccDetail,
        'CheckSMSPasswordKey': checkSmsPasswordKey ? 1 : 0,
        'SpecialNumbers': specialNumbers,
        'SpecialBankAccountNo': specialBankAccountNo,
        'SpecialBillNumber': specialBillNumber,
        'UseRemainUntilDate': useRemainUntilDate ? 1 : 0,
        'BackupReminderDays': backupReminderDays,
        'LastBackupCheckedDate': lastBackupDate,
        'ShowStaticIcons': showStaticIcons ? 1 : 0,
      };

  factory AppSettings.fromMap(Map<String, Object?> m) => AppSettings(
        monetaryUnit: (m['MonetaryUnit'] ?? 0) as int,
        enablePassword: ((m['EnablePassword'] ?? 0) as int) == 1,
        passwordHash: (m['Password'] ?? '') as String,
        secretQuestionNo: (m['SecretQuestionNo'] ?? -1) as int,
        secretQuestionAnswer: (m['SecretQuestionAnswer'] ?? '') as String,
        useFingerprint: ((m['UseFingerprint'] ?? 0) as int) == 1,
        readBankSms: ((m['ReadSMSBank'] ?? 0) as int) == 1,
        readBillSms: ((m['ReadBillSMS'] ?? 0) as int) == 1,
        showNotification: ((m['ShowNotification'] ?? 1) as int) == 1,
        soundNotification: ((m['SoundNotification'] ?? 1) as int) == 1,
        defaultOutcomeAccCode: (m['DefaultOutcomeAccCode'] ?? '725') as String,
        defaultIncomeAccCode: (m['DefaultIncomeAccCode'] ?? '601') as String,
        defaultOutcomeForBankExpense: (m['OutcomeForBankExpense'] ?? '724') as String,
        defaultPriceForBankExpense: ((m['PriceForBankExpense'] ?? 0) as num).toDouble(),
        defaultCashAccDetail: (m['DefaultCashAccDetail'] ?? '2310') as String,
        checkSmsPasswordKey: ((m['CheckSMSPasswordKey'] ?? 1) as int) == 1,
        specialNumbers: (m['SpecialNumbers'] ?? '') as String,
        specialBankAccountNo: (m['SpecialBankAccountNo'] ?? '') as String,
        specialBillNumber: (m['SpecialBillNumber'] ?? '') as String,
        useRemainUntilDate: ((m['UseRemainUntilDate'] ?? 1) as int) == 1,
        backupReminderDays: (m['BackupReminderDays'] ?? 3) as int,
        lastBackupDate: (m['LastBackupCheckedDate'] ?? '') as String,
        showStaticIcons: ((m['ShowStaticIcons'] ?? 0) as int) == 1,
      );
}

/// نتیجه گزارش: مبلغ بدهکار/بستانکار و مانده
class BalanceResult {
  const BalanceResult({required this.credit, required this.debit});

  final double credit; // جمع بستانکار
  final double debit; // جمع بدهکار

  /// مانده = بدهکار - بستانکار (مطابق getSumByDetailCode)
  double get balance => debit - credit;

  bool get isDebtor => balance > 0;

  String get indicator => balance == 0
      ? '—'
      : balance > 0
          ? 'بد'
          : 'بس';
}

/// سطر گزارش گردش حساب
class TurnoverRow {
  const TurnoverRow({
    required this.date,
    required this.docId,
    required this.description,
    required this.debit,
    required this.credit,
    required this.balance,
  });

  final String date;
  final String docId;
  final String description;
  final double debit;
  final double credit;
  final double balance;
}

/// جمع یک دسته در بازه (برای نمودارها)
class CategorySum {
  const CategorySum({required this.code, required this.title, required this.amount, required this.color});

  final String code;
  final String title;
  final double amount;
  final int color;
}

/// جمع ماهانه (نمودار)
class MonthlySum {
  const MonthlySum({required this.label, required this.income, required this.outcome});

  final String label;
  final double income;
  final double outcome;
}
