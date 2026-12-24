/// موتور پردازش پیامک بانکی/قبض — پورت مستقیم منطق Global.ManageNewMessage،
/// checkBillSMS، ManageBankSMSPrice و توابع کمکی در نسخه اندروید.
library;

import '../core/jalali.dart';
import 'sms_rules.dart';

/// نتیجه پردازش یک پیامک
class SmsResult {
  const SmsResult({
    this.kind = SmsKind.none,
    this.bankName = '',
    this.price = 0,
    this.isIncome = false,
    this.billNumber = '',
    this.payNumber = '',
    this.billType = '',
    this.billTypeNumber = 0,
    this.period = '',
    this.smsDate = '',
    this.smsTime = '',
    this.amountText = '',
  });

  final SmsKind kind;
  final String bankName;
  final double price;
  final bool isIncome;
  final String billNumber;
  final String payNumber;
  final String billType;
  final int billTypeNumber;
  final String period;
  final String smsDate; // yyyymmdd
  final String smsTime; // HH:mm
  final String amountText; // مبلغ خام استخراج‌شده

  bool get hasResult => kind != SmsKind.none;

  String get operationTypeLabel => isIncome ? 'درآمد' : 'هزینه';
}

enum SmsKind { none, bank, bill, password, ignored }

/// یک بانک برای تطبیق فرستنده
class SmsBank {
  const SmsBank({
    required this.nameFa,
    required this.nameEn,
    required this.keys,
    required this.url,
    required this.sender,
  });

  final String nameFa;
  final String nameEn;
  final String keys;
  final String url;
  final String sender;
}

class SmsParser {
  SmsParser({
    required this.banks,
    this.passwordKeys = kPasswordKeys,
  });

  final List<SmsBank> banks;
  final List<String> passwordKeys;

  /// اعمال تبدیل‌های نسخه اصلی: ارقام فارسی/عربی → لاتین، ي/ك → ی/ک
  static String normalizePersian(String input) {
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = input.trim().replaceAll('ي', 'ی').replaceAll('ك', 'ک');
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
    }
    return out;
  }

  /// استخراج مبلغ — معادل ManageBankSMSPrice
  static String extractAmount(String text) {
    // بهبود نسبت به نسخه اصلی: جداکننده فارسی «،» و ارقام فارسی نیز پشتیبانی می‌شود
    final cleaned = '${normalizePersian(text)} '
        .replaceAll('،', ',')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'[^0-9,/.:]'), ' ');
    final match = RegExp(r'(\d+(,\d{3})+)').firstMatch(cleaned);
    if (match == null) return '';
    return match.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// آیا متن شامل هر یک از کلیدواژه‌هاست؟
  static bool containsKeys(String text, List<String> keys) =>
      keys.any((k) => k.trim().isNotEmpty && text.contains(k));

  bool _hasFilterKeys(String text) => containsKeys(text, SmsKeys.filterKeys);

  /// شماره حساب/کارت در متن (برای فیلتر شماره‌های ویژه)
  static String extractAccountNo(String text) {
    var replaced = normalizePersian(text)
        .replaceAll('\n', ' ')
        .replaceAll(':', '')
        .replaceAll('x', ' ')
        .replaceAll('*', ' ');
    for (final k in SmsKeys.accountKeys) {
      replaced = replaced.replaceAll(k, ' BankAccountNo');
    }
    for (final k in SmsKeys.cardKeys) {
      replaced = replaced.replaceAll(k, ' AccessCardNo');
    }
    final account = RegExp(r'BankAccountNo\s*(\d+[/.-]*\d+)+\s').firstMatch(replaced);
    final card = RegExp(r'AccessCardNo\s*(\d+[/.-]*\d+)+\s').firstMatch(replaced);
    final acc = account?.group(0)?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
    if (acc.isNotEmpty) return acc;
    return card?.group(0)?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';
  }

  bool _isPasswordSms(String text) {
    if (text.contains('رمز') &&
        (text.contains('تایید') || text.contains('تأیید'))) {
      return true;
    }
    for (final k in passwordKeys) {
      if (k != 'رمز' && text.contains(k)) return true;
    }
    // الگوی ramz + ارقام (معادل ManageBankSMSHasPassword)
    final compact = '$text '.replaceAll(':', '').replaceAll('،', '').replaceAll(',', '').replaceAll('رمز', 'ramz').replaceAll(' ', '');
    return RegExp(r'ramz[0-9]{4,10}').hasMatch(compact) ||
        RegExp(r'ramz\n[0-9]{4,10}').hasMatch(compact);
  }

  /// تشخیص بانک از شماره فرستنده یا متن — معادل getBank/getBankFromMessage
  SmsBank? detectBank(String sender, String text, String specialNumbers) {
    var localNumber = '';
    if (RegExp(r'^00989\d{9}$').hasMatch(sender)) localNumber = '0${sender.substring(4)}';
    if (RegExp(r'^\+989\d{9}$').hasMatch(sender)) localNumber = '0${sender.substring(3)}';
    if (RegExp(r'^09\d{9}$').hasMatch(sender)) localNumber = sender;
    if (RegExp(r'^989\d{9}$').hasMatch(sender)) localNumber = '0${sender.substring(2)}';

    SmsBank? result;
    if (localNumber.isNotEmpty && specialNumbers.contains(localNumber)) {
      result = _fromText(text);
    }
    result ??= _fromSender(localNumber.isEmpty ? sender : localNumber);
    result ??= _fromText(text);
    if (result != null && _hasFilterKeys(text)) return null;
    return result;
  }

  SmsBank? _fromSender(String number) {
    if (number.isEmpty) return null;
    for (final b in banks) {
      for (final s in b.sender.split(',')) {
        if (s.trim().isNotEmpty && number.contains(s.trim())) return b;
      }
    }
    return null;
  }

  SmsBank? _fromText(String text) {
    final head = text.length > 30 ? text.substring(0, 30) : text;
    for (final b in banks) {
      if (b.keys.trim().isNotEmpty) {
        for (final k in b.keys.split(',')) {
          if (k.trim().isNotEmpty && head.contains(k.trim())) return b;
        }
      } else if (head.contains(b.nameFa)) {
        return b;
      }
      if (b.url.trim().isNotEmpty && containsKeys(text, b.url.split(','))) {
        return b;
      }
    }
    return null;
  }

  /// تعیین نوع عملیات پیامک بانکی — معادل منطق ManageBankSMSActivity
  String _operationType(String text, String amount) {
    if (text.contains(SmsKeys.specialOutcomeKey)) return 'هزینه';

    final tail = amount.length > 3 ? amount.substring(amount.length - 4) : amount;
    final hasMinus = RegExp(r'(^|\n|\s)[-−]\s*[0-9,]*$tail').hasMatch(text) ||
        text.contains('-$amount') ||
        text.contains('$amount-');
    if (hasMinus) return 'هزینه';

    final hasPlus = RegExp(r'(^|\n|\s)\+\s*[0-9,]*$tail').hasMatch(text) ||
        text.contains('$amount+') ||
        text.contains('+$amount');
    if (hasPlus) return 'درآمد';

    if (containsKeys(text, SmsKeys.outcomeKeys)) return 'هزینه';
    if (containsKeys(text, SmsKeys.incomeKeys)) return 'درآمد';
    return text.contains('+') ? 'درآمد' : 'هزینه';
  }

  /// استخراج تاریخ/ساعت از متن پیامک
  static ({String date, String time}) extractDateTime(String text) {
    final cleaned = normalizePersian(text).replaceAll('\n', ' ');
    String time = '';
    final timeMatch = RegExp(r'\d{2}:\d{2}').firstMatch(cleaned);
    if (timeMatch != null) time = timeMatch.group(0)!;

    var date = '';
    final fullDate = RegExp(r'1[34]\d{2}[/\-.,]\d{1,2}[/\-.,]\d{1,2}').firstMatch(cleaned);
    if (fullDate != null) {
      final digits = fullDate.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length == 8) date = digits;
    }
    if (date.isEmpty) {
      final md = RegExp(r'(^|\s)(\d{2})[/\-,](\d{1,2})[/\-,](\d{1,2})(_|\s|-)?\d{2}:\d{2}')
          .firstMatch(cleaned);
      if (md != null) {
        final digits = md.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.length >= 8) {
          final y = digits.substring(0, 2);
          final rest = digits.substring(2, 8);
          date = '14$y$rest';
        }
      }
    }
    return (date: date, time: time);
  }

  /// پردازش اصلی
  SmsResult parse({
    required String text,
    required String sender,
    required bool readBankSms,
    required bool readBillSms,
    required bool checkPasswordKeys,
    required double monetaryUnitFactor,
    String specialNumbers = '',
    String specialBankAccountNo = '',
    String specialBillNumber = '',
  }) {
    final normalized = normalizePersian(text).replaceAll('*', '');
    if (normalized.trim().isEmpty) return const SmsResult();

    // ۱) پیامک قبض
    if (containsKeys(normalized, SmsKeys.billKeysA) && containsKeys(normalized, SmsKeys.billKeysB)) {
      if (!readBillSms) return const SmsResult();
      final bill = _parseBill(normalized);
      if (bill == null) return const SmsResult();
      if (specialBillNumber.isNotEmpty && specialBillNumber.contains(bill.billNumber)) {
        return const SmsResult(kind: SmsKind.ignored);
      }
      return bill;
    }

    // ۲) پیامک بانکی
    if (!readBankSms) return const SmsResult();

    if (checkPasswordKeys && _isPasswordSms(normalized)) {
      return const SmsResult(kind: SmsKind.password);
    }

    final bank = detectBank(sender, normalized, specialNumbers);
    if (bank == null) return const SmsResult(kind: SmsKind.none);

    if (_hasFilterKeys(normalized)) return const SmsResult(kind: SmsKind.ignored);

    final amountText = extractAmount(normalized);
    if (amountText.isEmpty) return const SmsResult(kind: SmsKind.none);

    final accountNo = extractAccountNo(normalized);
    if (accountNo.isNotEmpty && specialBankAccountNo.contains(accountNo)) {
      return const SmsResult(kind: SmsKind.ignored);
    }

    final rawPrice = double.tryParse(amountText) ?? 0;
    final price = rawPrice * monetaryUnitFactor;
    final opType = _operationType(normalized, amountText);
    final dateTime = extractDateTime(normalized);

    return SmsResult(
      kind: SmsKind.bank,
      bankName: bank.nameFa,
      price: price,
      isIncome: opType == 'درآمد',
      amountText: amountText,
      smsDate: dateTime.date,
      smsTime: dateTime.time,
    );
  }

  /// پردازش پیامک قبض — پورت checkBillSMS
  SmsResult? _parseBill(String text) {
    var replaced = '$text '.replaceAll(':', '');
    for (var i = 0; i < SmsKeys.billKeysA.length && i < SmsKeys.billKeysB.length; i++) {
      replaced = replaced
          .replaceAll(SmsKeys.billKeysA[i], 'BillNumber')
          .replaceAll(SmsKeys.billKeysB[i], 'PayNumber');
    }
    final compact = replaced.replaceAll(' ', '');

    final billMatch = RegExp(r'BillNumber[0-9]{6,13}').firstMatch(compact);
    final payMatch = RegExp(r'PayNumber[0-9]{6,13}').firstMatch(compact);
    if (billMatch == null || payMatch == null) return null;

    final billNumber = billMatch.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
    final payNumber = payMatch.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
    if (billNumber.isEmpty || payNumber.isEmpty) return null;

    return SmsResult(
      kind: SmsKind.bill,
      billNumber: billNumber,
      payNumber: payNumber,
      billType: _billType(text, billNumber),
      billTypeNumber: _billTypeNumber(billNumber),
      price: _billPrice(payNumber),
      period: _billPeriod(payNumber),
      smsTime: nowTimeString(),
      smsDate: todayJalaliDb(),
    );
  }

  String _billType(String text, String billNumber) {
    try {
      final digit = int.parse(billNumber.substring(billNumber.length - 2, billNumber.length - 1));
      if ((digit == 9 || digit == 0) &&
          (text.contains('بیمه عمر') || text.contains('عمر'))) {
        return 'بیمه عمر';
      }
      if (digit >= 1 && digit <= SmsKeys.billServiceTypes.length) {
        return SmsKeys.billServiceTypes[digit - 1];
      }
      return 'سایر';
    } catch (_) {
      return '';
    }
  }

  int _billTypeNumber(String billNumber) {
    try {
      return int.parse(billNumber.substring(billNumber.length - 2, billNumber.length - 1));
    } catch (_) {
      return 0;
    }
  }

  /// قیمت قبض — معادل getBillPrice: حذف ۵ رقم آخر و ضرب در ۱۰۰۰
  double _billPrice(String payNumber) {
    try {
      final base = payNumber.substring(0, payNumber.length - 5);
      return (double.tryParse(base) ?? 0) * 1000;
    } catch (_) {
      return 0;
    }
  }

  /// دوره قبض — معادل getBillPeriod
  String _billPeriod(String payNumber) {
    try {
      final year = todayJalali().year.toString();
      final period = 'دوره ${payNumber.substring(payNumber.length - 4, payNumber.length - 2)}';
      return '$period سال ${year.substring(2, 3)}${payNumber.substring(payNumber.length - 5, payNumber.length - 4)}';
    } catch (_) {
      return '';
    }
  }
}
