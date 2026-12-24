import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../services/sms_inbox_service.dart';
import '../../widgets/app_widgets.dart';
import '../entry/account_party_picker.dart';
import 'sms_add_screen.dart';

/// پیامک‌های قبض — معادل BillMessagesActivity
class BillMessagesScreen extends StatefulWidget {
  const BillMessagesScreen({super.key});

  @override
  State<BillMessagesScreen> createState() => _BillMessagesScreenState();
}

class _BillMessagesScreenState extends State<BillMessagesScreen> {
  bool busy = false;
  bool onlyUnmanaged = true;

  Future<void> _scan(BuildContext context) async {
    setState(() => busy = true);
    try {
      final state = context.read<AppState>();
      final reader = SmsInboxReader(state);
      final result = await reader.scan(days: 10);
      if (!context.mounted) return;
      if (result.permissionDenied) {
        AppWidgets.snackBar(context, 'مجوز خواندن پیامک داده نشده است');
        return;
      }
      AppWidgets.snackBar(
        context,
        '${result.scanned} پیامک بررسی شد: ${result.bill} قبض و ${result.bank} بانکی جدید',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('پیامک‌های قبوض'),
        actions: [
          IconButton(
            icon: Icon(onlyUnmanaged ? Icons.filter_alt_off : Icons.filter_alt),
            tooltip: 'نمایش همه / جدیدها',
            onPressed: () => setState(() => onlyUnmanaged = !onlyUnmanaged),
          ),
          IconButton(
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'درج دستی پیامک',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SmsAddScreen()),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<BillMessage>>(
        future: state.db.billMessages(onlyUnmanaged: onlyUnmanaged),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return AppWidgets.emptyState(
              message: 'پیامک قبض جدیدی وجود ندارد',
              icon: Icons.receipt_long_outlined,
              action: Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: busy ? null : () => _scan(context),
                    icon: const Icon(Icons.sync),
                    label: Text(busy ? 'در حال خواندن…' : 'بروزرسانی پیامک‌ها'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SmsAddScreen()),
                    ),
                    child: const Text('درج دستی پیامک'),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              Container(
                width: double.infinity,
                color: AppColors.lightGreen,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'برای ثبت هزینه قبض روی پیامک بزنید',
                  style: AppWidgets.captionStyle(size: 11.5, color: AppColors.primary),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _BillCard(
                    message: items[i],
                    onTap: () => _record(context, items[i]),
                    onIgnore: () => context
                        .read<AppState>()
                        .setBillMessageStatus(items[i].id, MessageStatus.rejected),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _record(BuildContext context, BillMessage m) async {
    final state = context.read<AppState>();
    final defaultDetail = await state.db.defaultCashDetail();
    if (!context.mounted) return;
    AccountDetail? party = defaultDetail ??
        (state.bankAccounts.isNotEmpty ? state.bankAccounts.first : null);

    final billsCategory = state.allOutcomeCategories
        .where((a) => a.code == '708')
        .toList();
    final category = billsCategory.isNotEmpty
        ? billsCategory.first
        : (state.outcomeCategories.isNotEmpty ? state.outcomeCategories.first : null);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('ثبت هزینه قبض ${m.billType}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.periodName, style: AppWidgets.captionStyle()),
              const SizedBox(height: 4),
              Text('شناسه قبض: ${m.billNumber}', style: AppWidgets.captionStyle(size: 11)),
              Text('شناسه پرداخت: ${m.payNumber}', style: AppWidgets.captionStyle(size: 11)),
              const SizedBox(height: 8),
              Text(
                '${numberMask(double.tryParse(m.price) ?? 0)} ${state.monetaryUnitTitle}',
                style: AppWidgets.titleStyle(color: AppColors.primary, size: 18),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                  title: Text(party?.title ?? 'انتخاب حساب',
                      style: AppWidgets.bodyStyle(size: 13.5)),
                  trailing: const Icon(Icons.keyboard_arrow_right),
                  onTap: () async {
                    final picked = await AccountPartyPicker.show(context, selected: party);
                    if (picked != null) setState(() => party = picked);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ثبت هزینه'),
            ),
          ],
        ),
      ),
    );
    if (result != true || !context.mounted) return;
    if (category == null || party == null) {
      AppWidgets.snackBar(context, 'دسته قبض یا حساب نقدی موجود نیست');
      return;
    }
    final price = double.tryParse(m.price) ?? 0;
    final selectedParty = party;
    if (price <= 0) {
      AppWidgets.snackBar(context, 'مبلغ قبض معتبر نیست');
      return;
    }
    if (selectedParty == null) return;
    final op = Operation(
      id: state.newOperationId(),
      price: price,
      date: m.smsDate.isNotEmpty ? m.smsDate : todayJalaliDb(),
      time: m.smsTime.isNotEmpty ? m.smsTime : nowTimeString(),
      description: 'قبض ${m.billType}${m.periodName.isEmpty ? '' : ' ${m.periodName}'}',
      crAccCode: selectedParty.accCode,
      crAccTitle: state.accountTitle(selectedParty.accCode),
      crDetailCode: selectedParty.detailCode,
      crDetailTitle: selectedParty.title,
      dbAccCode: category.code,
      dbAccTitle: category.title,
      monetaryUnit: state.settings.monetaryUnit,
      addedBy: AddedBy.smsBill,
      addTime: nowTimeString(),
      operationType: OperationType.outcome,
      tag: 'bill:${m.billNumber}',
    );
    await state.saveOperation(op);
    await state.setBillMessageStatus(m.id, MessageStatus.managed);
    if (context.mounted) AppWidgets.snackBar(context, 'هزینه قبض در هزینه‌ها ذخیره شد');
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({required this.message, required this.onTap, required this.onIgnore});

  final BillMessage message;
  final VoidCallback onTap;
  final VoidCallback onIgnore;

  @override
  Widget build(BuildContext context) {
    final colors = {
      'آب': const Color(0xFF80D8FF),
      'برق': const Color(0xFFFFCC00),
      'گاز': const Color(0xFF125688),
      'تلفن ثابت': const Color(0xFF822D92),
      'تلفن همراه': const Color(0xFF0D9771),
      'شهرداری ها': const Color(0xFF0D9771),
      'سازمان مالیات': const Color(0xFF0D9771),
      'جرایم راهنمایی و رانندگی': const Color(0xFF0D9771),
    };
    final c = colors[message.billType] ?? const Color(0xFF6B7B76);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    message.billType.isEmpty ? 'قبض' : message.billType,
                    style: AppWidgets.bodyStyle(size: 14),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: message.managedStatus == MessageStatus.managed
                          ? AppColors.lightGreen
                          : AppColors.lightRed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      message.managedStatus == MessageStatus.managed ? 'ثبت شده' : 'جدید',
                      style: AppWidgets.captionStyle(size: 10),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: AppColors.textSecondary),
                    onPressed: onIgnore,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(message.periodName, style: AppWidgets.captionStyle(size: 11)),
              const SizedBox(height: 4),
              Text(
                message.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppWidgets.bodyStyle(size: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'شناسه: ${message.billNumber}',
                    style: AppWidgets.captionStyle(size: 10),
                  ),
                  const Spacer(),
                  Text(
                    numberMask(double.tryParse(message.price) ?? 0),
                    style: const TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB3261E),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// الگوهای پیامک قبض — معادل BillSMSPatternActivity
class SmsPatternScreen extends StatefulWidget {
  const SmsPatternScreen({super.key});

  @override
  State<SmsPatternScreen> createState() => _SmsPatternScreenState();
}

class _SmsPatternScreenState extends State<SmsPatternScreen> {
  final billPattern = TextEditingController();
  final payPattern = TextEditingController();

  @override
  void dispose() {
    billPattern.dispose();
    payPattern.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('الگوی پیامک قبض')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: state.db.smsPatterns(),
        builder: (context, snapshot) {
          final patterns = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'برای تشخیص شناسه قبض و پرداخت، برنامه این عبارت‌ها را با «BillNumber» و «PayNumber» جایگزین می‌کند. در صورت نیاز الگوی جدیدی اضافه کنید.',
                  style: AppWidgets.captionStyle(size: 11.5, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: billPattern,
                      decoration: const InputDecoration(labelText: 'الگوی شناسه قبض', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: payPattern,
                      decoration: const InputDecoration(labelText: 'الگوی شناسه پرداخت', isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () async {
                  if (billPattern.text.trim().isEmpty || payPattern.text.trim().isEmpty) return;
                  await state.db.addSmsPattern(
                    smsType: 1,
                    billPattern: billPattern.text.trim(),
                    payPattern: payPattern.text.trim(),
                  );
                  billPattern.clear();
                  payPattern.clear();
                  setState(() {});
                },
                child: const Text('افزودن الگو'),
              ),
              const SizedBox(height: 20),
              AppWidgets.sectionHeader('الگوهای موجود'),
              ...patterns
                  .where((p) => (p['BillNumberPattern'] as String?)?.isNotEmpty == true)
                  .map((p) => Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.qr_code, color: AppColors.primary),
                          title: Text(
                            '${p['BillNumberPattern']}  /  ${p['PayNumberPattern']}',
                            style: AppWidgets.bodyStyle(size: 13),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                size: 18, color: Color(0xFFB3261E)),
                            onPressed: () async {
                              await state.db.deleteSmsPattern(p['LocalAutoKey'] as int);
                              setState(() {});
                            },
                          ),
                        ),
                      )),
            ],
          );
        },
      ),
    );
  }
}
