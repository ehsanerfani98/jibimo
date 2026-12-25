import 'package:flutter/widgets.dart';

import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/models.dart';
import '../core/navigation.dart';
import '../core/sms_parser.dart';
import '../providers/app_state.dart';
import 'subscription_service.dart';
import '../screens/messages/sms_record_dialogs.dart';
import 'sms_inbox_service.dart';

/// پایش پیامک‌های بانکی و قبوض در پس‌زمینه
///
/// پیامک‌های دریافتی توسط سرویس اندروید در صف ذخیره می‌شوند و به محض
/// دریافت یا بازگشت برنامه به کاربر، پردازش و پاپ‌آپ ثبت تراکنش باز می‌شود.
class SmsMonitor {
  SmsMonitor._();

  static final SmsMonitor instance = SmsMonitor._();

  AppState? _state;
  bool _listenerInstalled = false;
  bool _processing = false;
  bool _recheck = false;

  Future<void> start(AppState state) async {
    _state = state;
    // ثبت خودکار پیامک‌ها بخشی از اشتراک ویژه است؛ بدون اشتراک فعال،
    // پایش پیامک غیرفعال می‌ماند (مجوزی هم درخواست نمی‌شود).
    if (!SubscriptionService.instance.isActive) {
      await SmsInboxService.setMonitoring(false);
      return;
    }
    final enabled = state.settings.readBankSms || state.settings.readBillSms;
    if (enabled) {
      final permitted = await SmsInboxService.hasPermission();
      if (!permitted) await SmsInboxService.requestPermission();
    }
    await SmsInboxService.setMonitoring(enabled);
    if (!_listenerInstalled) {
      _listenerInstalled = true;
      SmsInboxService.setSmsListener(checkPending);
    }
    await checkPending();
  }

  void stop() {
    _state = null;
  }

  Future<void> checkPending() async {
    if (_state == null) return;
    if (_processing) {
      _recheck = true;
      return;
    }
    _processing = true;
    try {
      do {
        _recheck = false;
        final pending = await SmsInboxService.consumePendingSms();
        for (final item in pending) {
          final state = _state;
          if (state == null) return;
          await _handle(state, item['sender'] ?? '', item['body'] ?? '');
        }
      } while (_recheck);
    } finally {
      _processing = false;
    }
  }

  Future<void> _handle(AppState state, String sender, String body) async {
    if (body.trim().isEmpty) return;
    // اگر اشتراک در طول استفاده تمام شود، پردازش پیامک‌ها متوقف می‌شود.
    if (!SubscriptionService.instance.isActive) return;
    if (!state.settings.readBankSms && !state.settings.readBillSms) return;

    final banks = (await state.db.banks())
        .map((b) => SmsBank(
              nameFa: b['fa'] ?? '',
              nameEn: b['en'] ?? '',
              keys: b['keys'] ?? '',
              url: b['url'] ?? '',
              sender: b['sender'] ?? '',
            ))
        .toList();
    final parser = SmsParser(banks: banks);
    final result = parser.parse(
      text: body,
      sender: sender,
      readBankSms: state.settings.readBankSms,
      readBillSms: state.settings.readBillSms,
      checkPasswordKeys: state.settings.checkSmsPasswordKey,
      monetaryUnitFactor: state.monetaryFactor,
      specialNumbers: state.settings.specialNumbers,
      specialBankAccountNo: state.settings.specialBankAccountNo,
      specialBillNumber: state.settings.specialBillNumber,
    );

    final stamp = DateTime.now().millisecondsSinceEpoch;

    if (result.kind == SmsKind.bank) {
      final existing = await state.db.bankMessages();
      if (existing.any((e) => e.text == body)) return;
      final message = BankMessage(
        id: '${stamp}_bank',
        text: body,
        sender: sender,
        receivedDate: todayJalaliDb(),
        receivedTime: nowTimeString(),
        managedStatus: MessageStatus.newMessage,
        operationType: result.isIncome ? 'درآمد' : 'هزینه',
        price: result.price.toStringAsFixed(0),
        smsDate: result.smsDate,
        smsTime: result.smsTime,
        bankName: result.bankName,
      );
      await state.addBankMessage(message);
      await _showPopup((ctx) => recordBankSms(ctx, message));
    } else if (result.kind == SmsKind.bill) {
      final exists = await state.db.billMessageExists(result.billNumber, result.payNumber);
      if (exists) return;
      final message = BillMessage(
        id: '${stamp}_bill',
        text: body,
        sender: sender,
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
      );
      await state.addBillMessage(message);
      await _showPopup((ctx) => recordBillSms(ctx, message));
    }
  }

  Future<void> _showPopup(Future<bool> Function(BuildContext ctx) show) async {
    // کمی صبر تا ناوبری آماده باشد
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final ctx = appNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await show(ctx);
  }
}
