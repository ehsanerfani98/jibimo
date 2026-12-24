import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../core/sms_parser.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';

/// درج دستی پیامک و پردازش آن — جایگزین «ارسال نمونه پیامک» در نسخه اصلی
class SmsAddScreen extends StatefulWidget {
  const SmsAddScreen({super.key});

  @override
  State<SmsAddScreen> createState() => _SmsAddScreenState();
}

class _SmsAddScreenState extends State<SmsAddScreen> {
  final text = TextEditingController();
  final sender = TextEditingController();
  SmsResult? result;

  @override
  void dispose() {
    text.dispose();
    sender.dispose();
    super.dispose();
  }

  Future<void> _parse() async {
    final state = context.read<AppState>();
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
    final parsed = parser.parse(
      text: text.text,
      sender: sender.text,
      readBankSms: true,
      readBillSms: true,
      checkPasswordKeys: state.settings.checkSmsPasswordKey,
      monetaryUnitFactor: state.monetaryFactor,
      specialNumbers: state.settings.specialNumbers,
      specialBankAccountNo: state.settings.specialBankAccountNo,
      specialBillNumber: state.settings.specialBillNumber,
    );
    if (!mounted) return;
    setState(() => result = parsed);
  }

  Future<void> _save() async {
    final r = result;
    if (r == null || !r.hasResult) return;
    final state = context.read<AppState>();
    if (r.kind == SmsKind.bill) {
      await state.addBillMessage(BillMessage(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        text: text.text,
        sender: sender.text,
        receivedDate: todayJalaliDb(),
        receivedTime: nowTimeString(),
        billNumber: r.billNumber,
        payNumber: r.payNumber,
        billType: r.billType,
        billTypeNumber: r.billTypeNumber,
        price: r.price.toStringAsFixed(0),
        periodName: r.period,
        smsDate: r.smsDate,
        smsTime: r.smsTime,
      ));
      if (!mounted) return;
      AppWidgets.snackBar(context, 'پیامک قبض ذخیره شد');
      Navigator.pop(context);
      return;
    }
    if (r.kind == SmsKind.bank) {
      await state.addBankMessage(BankMessage(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        text: text.text,
        sender: sender.text,
        receivedDate: todayJalaliDb(),
        receivedTime: nowTimeString(),
        operationType: r.isIncome ? 'درآمد' : 'هزینه',
        price: r.price.toStringAsFixed(0),
        smsDate: r.smsDate,
        smsTime: r.smsTime,
        bankName: r.bankName,
      ));
      if (!mounted) return;
      AppWidgets.snackBar(context, 'پیامک بانکی ذخیره شد');
      Navigator.pop(context);
      return;
    }
    if (mounted) {
      AppWidgets.snackBar(context, 'این پیامک قابل پردازش نیست');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    return Scaffold(
      appBar: AppBar(title: const Text('درج پیامک')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: sender,
            decoration: const InputDecoration(
              labelText: 'شماره فرستنده (اختیاری)',
              hintText: 'مثلاً 09830009419',
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: text,
            decoration: const InputDecoration(
              labelText: 'متن پیامک',
              alignLabelWithHint: true,
              hintText: 'متن کامل پیامک بانکی یا قبض را اینجا بچسبانید',
            ),
            maxLines: 6,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: text.text.trim().isEmpty ? null : _parse,
                  icon: const Icon(Icons.manage_search),
                  label: const Text('پردازش'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: (r != null && r.hasResult) ? _save : null,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('ذخیره'),
                ),
              ),
            ],
          ),
          if (r != null) ...[
            const SizedBox(height: 18),
            if (!r.hasResult)
              AppWidgets.emptyState(
                message: r.kind == SmsKind.password
                    ? 'این پیامک حاوی رمز/کد تأیید است و بانکی محسوب نمی‌شود'
                    : 'پیکربندی این پیامک با هیچ بانک یا الگوی قبضی مطابقت ندارد',
                icon: Icons.info_outline,
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            r.kind == SmsKind.bill ? Icons.receipt_long : Icons.account_balance,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            r.kind == SmsKind.bill ? 'پیامک قبض' : 'پیامک بانکی — ${r.bankName}',
                            style: AppWidgets.titleStyle(size: 14),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (r.kind == SmsKind.bill) ...[
                        _line('نوع قبض', r.billType),
                        _line('شناسه قبض', r.billNumber),
                        _line('شناسه پرداخت', r.payNumber),
                        _line('دوره', r.period),
                      ] else ...[
                        _line('نوع عملیات', r.operationTypeLabel),
                        _line('بانک', r.bankName),
                      ],
                      _line('مبلغ', numberMask(r.price)),
                      if (r.smsDate.isNotEmpty)
                        _line('تاریخ پیامک', JalaliDate.fromDb(r.smsDate).toDisplay()),
                      if (r.smsTime.isNotEmpty) _line('ساعت', r.smsTime),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(width: 100, child: Text(label, style: AppWidgets.captionStyle())),
            Expanded(child: Text(value, style: AppWidgets.bodyStyle(size: 13))),
          ],
        ),
      );
}
