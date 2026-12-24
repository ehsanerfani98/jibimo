import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/models.dart';
import '../core/sms_parser.dart';
import '../providers/app_state.dart';

/// سرویس خواندن صندوق پیامک اندروید — از طریق MethodChannel
///
/// در نسخه اصلی این کار با `SMSReceiver` و خواندن مستقیم
/// `content://sms/inbox` انجام می‌شد.
class SmsInboxService {
  static const _channel = MethodChannel('com.tadbirsoft.poolamo/sms');

  /// خواندن پیامک‌های N روز گذشته؛ در iOS یا بدون مجوز، لیست خالی برمی‌گردد.
  static Future<List<Map<String, String>>> readInbox({int days = 10}) async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('readInbox', {'days': days});
      if (result == null) return [];
      return result.map((e) => Map<String, String>.from(e as Map)).toList();
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  /// آیا مجوز خواندن پیامک داده شده است؟
  static Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// درخواست مجوز در زمان اجرا
  static Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// فعال/غیرفعال کردن پایش پیامک در پس‌زمینه (سرویس اندروید)
  static Future<void> setMonitoring(bool enabled) async {
    try {
      await _channel.invokeMethod('setMonitoring', {'enabled': enabled});
    } on PlatformException {
      // نادیده گرفتن خطا
    } on MissingPluginException {
      // روی پلتفرم‌های غیر اندروید
    }
  }

  /// دریافت و پاک کردن پیامک‌های دریافتی در پس‌زمینه که هنوز پردازش نشده‌اند
  static Future<List<Map<String, String>>> consumePendingSms() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('consumePendingSms');
      if (result == null) return [];
      return result.map((e) => Map<String, String>.from(e as Map)).toList();
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  static Future<void> Function()? _smsListener;

  /// ثبت شنونده دریافت پیامک جدید از سمت اندروید
  static void setSmsListener(Future<void> Function()? listener) {
    _smsListener = listener;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSms') {
        final cb = _smsListener;
        if (cb != null) await cb();
      }
      return null;
    });
  }
}

/// خواندن و پردازش پیامک‌های صندوق — معادل GetSMSFromInbox در نسخه اصلی
class SmsInboxReader {
  final AppState state;
  final SmsInboxService Function()? serviceFactory;

  SmsInboxReader(this.state, {this.serviceFactory});

  Future<({int scanned, int bank, int bill, int skipped, bool permissionDenied})> scan({
    int days = 10,
    bool manual = true,
  }) async {
    var permitted = await SmsInboxService.hasPermission();
    if (!permitted) {
      permitted = await SmsInboxService.requestPermission();
    }
    if (!permitted) {
      return (scanned: 0, bank: 0, bill: 0, skipped: 0, permissionDenied: true);
    }

    final messages = await SmsInboxService.readInbox(days: days);
    var bankCount = 0;
    var billCount = 0;
    var skipped = 0;

    final db = state.db;
    final banks = (await db.banks())
        .map((b) => SmsBank(
              nameFa: b['fa'] ?? '',
              nameEn: b['en'] ?? '',
              keys: b['keys'] ?? '',
              url: b['url'] ?? '',
              sender: b['sender'] ?? '',
            ))
        .toList();

    final existing = await db.bankMessages();
    final existingTexts = existing.map((e) => e.text).toSet();

    final parser = SmsParser(banks: banks);
    var scanned = 0;
    final stamp = DateTime.now().millisecondsSinceEpoch;

    for (final m in messages) {
      final body = m['body'] ?? '';
      final address = m['address'] ?? '';
      if (body.trim().isEmpty) continue;
      scanned++;
      if (existingTexts.contains(body)) {
        skipped++;
        continue;
      }

      final result = parser.parse(
        text: body,
        sender: address,
        readBankSms: manual ? true : state.settings.readBankSms,
        readBillSms: manual ? true : state.settings.readBillSms,
        checkPasswordKeys: state.settings.checkSmsPasswordKey,
        monetaryUnitFactor: state.monetaryFactor,
        specialNumbers: state.settings.specialNumbers,
        specialBankAccountNo: state.settings.specialBankAccountNo,
        specialBillNumber: state.settings.specialBillNumber,
      );

      switch (result.kind) {
        case SmsKind.bank:
          await state.addBankMessage(BankMessage(
            id: '${stamp}_$bankCount',
            text: body,
            sender: address,
            receivedDate: todayJalaliDb(),
            receivedTime: nowTimeString(),
            managedStatus: MessageStatus.newMessage,
            operationType: result.isIncome ? 'درآمد' : 'هزینه',
            price: result.price.toStringAsFixed(0),
            smsDate: result.smsDate,
            smsTime: result.smsTime,
            bankName: result.bankName,
          ));
          existingTexts.add(body);
          bankCount++;
          break;
        case SmsKind.bill:
          final exists = await db.billMessageExists(result.billNumber, result.payNumber);
          if (!exists) {
            await state.addBillMessage(BillMessage(
              id: '${stamp}_$billCount',
              text: body,
              sender: address,
              receivedDate: todayJalaliDb(),
              receivedTime: nowTimeString(),
              managedStatus: MessageStatus.newMessage,
              billNumber: result.billNumber,
              payNumber: result.payNumber,
              billType: result.billType,
              billTypeNumber: result.billTypeNumber,
              price: result.price.toStringAsFixed(0),
              periodName: result.period,
              smsDate: result.smsDate,
              smsTime: result.smsTime,
            ));
            billCount++;
          }
          break;
        case SmsKind.password:
        case SmsKind.ignored:
        case SmsKind.none:
          skipped++;
          break;
      }
    }
    await state.refresh();
    return (
      scanned: scanned,
      bank: bankCount,
      bill: billCount,
      skipped: skipped,
      permissionDenied: false,
    );
  }
}
