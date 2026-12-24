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

/// پیامک‌های بانکی — معادل BankMessagesActivity/ManageBankSMSActivity
class BankMessagesScreen extends StatefulWidget {
  const BankMessagesScreen({super.key});

  @override
  State<BankMessagesScreen> createState() => _BankMessagesScreenState();
}

class _BankMessagesScreenState extends State<BankMessagesScreen> {
  bool busy = false;
  bool onlyUnmanaged = true;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('پیامک‌های بانکی'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) async {
              switch (v) {
                case 'scan':
                  _scan(context);
                  break;
                case 'manual':
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SmsAddScreen()),
                  );
                  break;
                case 'clear':
                  final ok = await AppWidgets.confirm(
                    context,
                    title: 'حذف پیامک‌ها',
                    message: 'تمام پیامک‌های بانکی حذف شوند؟',
                    danger: true,
                    confirmLabel: 'حذف',
                  );
                  if (ok && context.mounted) {
                    context.read<AppState>().clearBankMessages();
                  }
                  break;
                case 'toggle':
                  setState(() => onlyUnmanaged = !onlyUnmanaged);
                  break;
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: 'scan', child: Text('خواندن پیامک‌های ۱۰ روز گذشته')),
              PopupMenuItem(value: 'manual', child: Text('درج دستی پیامک')),
              PopupMenuItem(value: 'toggle', child: Text('نمایش همه / فقط مدیریت‌نشده')),
              PopupMenuItem(value: 'clear', child: Text('حذف پیامک‌ها')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<BankMessage>>(
        future: state.db.bankMessages(onlyUnmanaged: onlyUnmanaged),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return AppWidgets.emptyState(
              message: 'پیامک بانکی جدیدی وجود ندارد',
              icon: Icons.sms_outlined,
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
                  'برای ثبت تراکنش روی هر پیامک بزنید. پیامک‌های مدیریت‌شده در «نمایش همه» قابل مشاهده‌اند.',
                  style: AppWidgets.captionStyle(size: 11.5, color: AppColors.primary),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) => _BankSmsCard(
                    message: items[i],
                    onTap: () => _confirm(context, items[i]),
                    onIgnore: () => context
                        .read<AppState>()
                        .setBankMessageStatus(items[i].id, MessageStatus.rejected),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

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
        '${result.scanned} پیامک بررسی شد: ${result.bank} بانکی و ${result.bill} قبض جدید',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _confirm(BuildContext context, BankMessage m) async {
    final state = context.read<AppState>();
    final isIncome = m.operationType == 'درآمد';
    final price = double.tryParse(m.price) ?? 0;

    final amount = TextEditingController(text: price.toStringAsFixed(0));
    final desc = TextEditingController(text: '${m.bankName} - پیامک');
    final detail = await state.db.defaultCashDetail();
    if (!context.mounted) {
      amount.dispose();
      desc.dispose();
      return;
    }
    AccountDetail? party =
        detail ?? (state.bankAccounts.isNotEmpty ? state.bankAccounts.first : null);
    Account? category = isIncome
        ? (state.incomeCategories.isNotEmpty ? state.incomeCategories.first : null)
        : (state.outcomeCategories.isNotEmpty ? state.outcomeCategories.first : null);

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('ثبت ${isIncome ? 'درآمد' : 'هزینه'} از پیامک'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.bankName, style: AppWidgets.bodyStyle(size: 13, color: AppColors.primary)),
                const SizedBox(height: 4),
                Text(
                  m.text,
                  style: AppWidgets.captionStyle(size: 10.5),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'مبلغ'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: desc,
                  decoration: const InputDecoration(labelText: 'شرح'),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    dense: true,
                    title: Text(category?.title ?? 'انتخاب دسته',
                        style: AppWidgets.bodyStyle(size: 13.5)),
                    trailing: const Icon(Icons.keyboard_arrow_right),
                    onTap: () async {
                      final picked = await CategoryPicker.show(
                        context,
                        group: isIncome ? AccGroups.incomes : AccGroups.outcomes,
                        selectedCode: category?.code,
                      );
                      if (picked != null) setState(() => category = picked);
                    },
                  ),
                ),
                const SizedBox(height: 6),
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
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ثبت تراکنش'),
            ),
          ],
        ),
      ),
    );
    final amountText = amount.text;
    final descText = desc.text;
    amount.dispose();
    desc.dispose();
    if (result != true || !context.mounted) return;

    final value = double.tryParse(amountText) ?? 0;
    if (value <= 0 || category == null || party == null) {
      AppWidgets.snackBar(context, 'مبلغ، دسته و حساب را مشخص کنید');
      return;
    }

    final op = Operation(
      id: state.newOperationId(),
      price: value,
      date: m.smsDate.isNotEmpty ? m.smsDate : todayJalaliDb(),
      time: m.smsTime.isNotEmpty ? m.smsTime : nowTimeString(),
      description: descText,
      crAccCode: isIncome ? category!.code : party!.accCode,
      crAccTitle: isIncome ? category!.title : state.accountTitle(party!.accCode),
      crDetailCode: isIncome ? null : party!.detailCode,
      crDetailTitle: isIncome ? null : party!.title,
      dbAccCode: isIncome ? party!.accCode : category!.code,
      dbAccTitle: isIncome ? state.accountTitle(party!.accCode) : category!.title,
      dbDetailCode: isIncome ? party!.detailCode : null,
      dbDetailTitle: isIncome ? party!.title : null,
      monetaryUnit: state.settings.monetaryUnit,
      addedBy: AddedBy.smsBank,
      addTime: nowTimeString(),
      operationType: isIncome ? OperationType.income : OperationType.outcome,
      tag: 'sms:${m.id}',
    );
    await state.saveOperation(op);
    await state.setBankMessageStatus(m.id, MessageStatus.managed);
    if (context.mounted) AppWidgets.snackBar(context, 'تراکنش از پیامک ثبت شد');
  }
}

class _BankSmsCard extends StatelessWidget {
  const _BankSmsCard({required this.message, required this.onTap, required this.onIgnore});

  final BankMessage message;
  final VoidCallback onTap;
  final VoidCallback onIgnore;

  String _formatDate() {
    if (message.smsDate.isNotEmpty) {
      return JalaliDate.fromDb(message.smsDate).toDisplay();
    }
    if (message.receivedDate.length >= 8) {
      return '${message.receivedDate.substring(0, 4)}/${message.receivedDate.substring(4, 6)}/${message.receivedDate.substring(6, 8)}';
    }
    return message.receivedDate;
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = message.operationType == 'درآمد';
    final color = isIncome ? const Color(0xFF1B7A4A) : const Color(0xFFB3261E);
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
                  Icon(isIncome ? Icons.trending_up : Icons.trending_down,
                      size: 18, color: color),
                  const SizedBox(width: 6),
                  Text(message.bankName.isEmpty ? 'بانک' : message.bankName,
                      style: AppWidgets.bodyStyle(size: 13.5)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: message.isManaged ? AppColors.lightGreen : AppColors.lightRed,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      message.isManaged ? 'ثبت شده' : 'جدید',
                      style: AppWidgets.captionStyle(size: 10),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: AppColors.textSecondary),
                    onPressed: onIgnore,
                    tooltip: 'نادیده گرفتن',
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                message.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppWidgets.bodyStyle(size: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _formatDate(),
                    style: AppWidgets.captionStyle(size: 10.5),
                  ),
                  const Spacer(),
                  Text(
                    numberMask(double.tryParse(message.price) ?? 0),
                    style: TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: color,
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
