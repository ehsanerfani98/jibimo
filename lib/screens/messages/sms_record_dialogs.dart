import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../entry/account_party_picker.dart';

/// دیالوگ ثبت تراکنش از پیامک بانکی — مشترک بین فهرست پیامک‌ها و پاپ‌آپ دریافت پیامک
Future<bool> recordBankSms(BuildContext context, BankMessage m) async {
  final state = context.read<AppState>();
  final isIncome = m.operationType == 'درآمد';
  final price = double.tryParse(m.price) ?? 0;

  final amount = TextEditingController(text: price.toStringAsFixed(0));
  final desc = TextEditingController(text: '${m.bankName} - پیامک');
  final detail = await state.db.defaultCashDetail();
  if (!context.mounted) {
    amount.dispose();
    desc.dispose();
    return false;
  }
  AccountDetail? party =
      detail ?? (state.bankAccounts.isNotEmpty ? state.bankAccounts.first : null);
  Account? category = isIncome
      ? (state.incomeCategories.isNotEmpty ? state.incomeCategories.first : null)
      : (state.outcomeCategories.isNotEmpty ? state.outcomeCategories.first : null);

  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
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
                    if (picked != null) setDialogState(() => category = picked);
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
                    if (picked != null) setDialogState(() => party = picked);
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
  if (result != true || !context.mounted) return false;

  final value = double.tryParse(amountText) ?? 0;
  if (value <= 0 || category == null || party == null) {
    AppWidgets.snackBar(context, 'مبلغ، دسته و حساب را مشخص کنید');
    return false;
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
  return true;
}

/// دیالوگ ثبت هزینه قبض از پیامک
Future<bool> recordBillSms(BuildContext context, BillMessage m) async {
  final state = context.read<AppState>();
  final defaultDetail = await state.db.defaultCashDetail();
  if (!context.mounted) return false;
  AccountDetail? party = defaultDetail ??
      (state.bankAccounts.isNotEmpty ? state.bankAccounts.first : null);

  final billsCategory = state.allOutcomeCategories.where((a) => a.code == '708').toList();
  final category = billsCategory.isNotEmpty
      ? billsCategory.first
      : (state.outcomeCategories.isNotEmpty ? state.outcomeCategories.first : null);

  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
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
                  if (picked != null) setDialogState(() => party = picked);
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
  if (result != true || !context.mounted) return false;
  if (category == null || party == null) {
    AppWidgets.snackBar(context, 'دسته قبض یا حساب نقدی موجود نیست');
    return false;
  }
  final price = double.tryParse(m.price) ?? 0;
  final selectedParty = party!;
  if (price <= 0) {
    AppWidgets.snackBar(context, 'مبلغ قبض معتبر نیست');
    return false;
  }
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
  return true;
}
