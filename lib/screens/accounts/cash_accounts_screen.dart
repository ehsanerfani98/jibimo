import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';

/// مدیریت کیف پول/صندوق — معادل CashAccountPartyActivity + CreateWalletActivity
class CashAccountsScreen extends StatelessWidget {
  const CashAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.cashAccounts;
    return Scaffold(
      appBar: AppBar(title: const Text('حساب‌های نقدی')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, null),
        child: const Icon(Icons.add),
      ),
      body: items.isEmpty
          ? AppWidgets.emptyState(
              message: 'کیف پول یا صندوقی تعریف نشده است',
              icon: Icons.wallet_outlined,
              action: ElevatedButton(
                onPressed: () => _edit(context, null),
                child: const Text('ایجاد کیف پول'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final d = items[i];
                final balance = state.detailBalanceSync(d.detailCode);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      d.isDefault ? Icons.star : Icons.wallet_outlined,
                      color: d.isDefault ? AppColors.amber : AppColors.primary,
                    ),
                    title: Text(d.title, style: AppWidgets.bodyStyle(size: 14.5)),
                    subtitle: Text(
                      'کد ${d.detailCode}${d.isDefault ? ' • پیش‌فرض' : ''} • مانده: ${numberMask(balance)}',
                      style: AppWidgets.captionStyle(size: 11),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _edit(context, d),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFB3261E)),
                          onPressed: () => _delete(context, d),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, AccountDetail? detail) async {
    final state = context.read<AppState>();
    final code = detail?.detailCode ?? await state.nextDetailCode(AccCodes.cash);
    final title = TextEditingController(text: detail?.title ?? '');
    final accountNo = TextEditingController(text: detail?.accountNo ?? '');
    final formKey = GlobalKey<FormState>();
    var makeDefault = detail?.isDefault ?? false;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(detail == null ? 'ایجاد کیف پول/صندوق' : 'ویرایش کیف پول'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'نام کیف پول/صندوق'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'نام را وارد کنید' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: accountNo,
                  decoration: const InputDecoration(labelText: 'شماره/کد (اختیاری)'),
                ),
                const SizedBox(height: 6),
                Text('کد تفصیلی: $code', style: AppWidgets.captionStyle()),
                if (detail != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('حساب پیش‌فرض'),
                    value: makeDefault,
                    onChanged: (v) => setState(() => makeDefault = v),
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
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    await state.upsertDetail(AccountDetail(
      accCode: AccCodes.cash,
      detailCode: code,
      title: title.text.trim(),
      accountNo: accountNo.text.trim(),
      isDefault: makeDefault,
      image: detail?.image ?? 'wallet',
      addDate: detail?.addDate ?? todayJalaliDb(),
    ));
  }

  Future<void> _delete(BuildContext context, AccountDetail detail) async {
    final state = context.read<AppState>();
    if (await state.db.detailHasOperations(detail.detailCode)) {
      AppWidgets.snackBar(context, 'این حساب دارای گردش است و قابل حذف نیست');
      return;
    }
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف حساب',
      message: '«${detail.title}» حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok) return;
    await state.deleteDetail(detail.detailCode);
  }
}

/// مدیریت حساب‌های بانکی — معادل CreateBankAccountActivity
class BankAccountsScreen extends StatelessWidget {
  const BankAccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.bankAccounts;
    return Scaffold(
      appBar: AppBar(title: const Text('حساب‌های بانکی')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, null),
        child: const Icon(Icons.add),
      ),
      body: items.isEmpty
          ? AppWidgets.emptyState(
              message: 'حساب بانکی تعریف نشده است',
              icon: Icons.account_balance,
              action: ElevatedButton(
                onPressed: () => _edit(context, null),
                child: const Text('افزودن حساب بانکی'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final d = items[i];
                final balance = state.detailBalanceSync(d.detailCode);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.account_balance, color: AppColors.primary),
                    title: Text(d.title, style: AppWidgets.bodyStyle(size: 14.5)),
                    subtitle: Text(
                      '${d.accountNo}${d.shabaCode.isEmpty ? '' : ' • شبا: ${d.shabaCode}'}\n'
                      'مانده: ${numberMask(balance)}',
                      style: AppWidgets.captionStyle(size: 10.5),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _edit(context, d),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFB3261E)),
                          onPressed: () => _delete(context, d),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, AccountDetail? detail) async {
    final state = context.read<AppState>();
    final code = detail?.detailCode ?? await state.nextDetailCode(AccCodes.bank);
    final title = TextEditingController(text: detail?.title ?? '');
    final accountNo = TextEditingController(text: detail?.accountNo ?? '');
    final shaba = TextEditingController(text: detail?.shabaCode ?? '');
    final card = TextEditingController(text: detail?.cardNo ?? '');
    final branch = TextEditingController(text: detail?.branch ?? '');
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(detail == null ? 'افزودن حساب بانکی' : 'ویرایش حساب بانکی'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'عنوان حساب'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'عنوان را وارد کنید' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: accountNo,
                  decoration: const InputDecoration(labelText: 'شماره حساب/کارتی'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: shaba,
                  decoration: const InputDecoration(labelText: 'شماره شبا'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: card,
                  decoration: const InputDecoration(labelText: 'شماره کارت'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: branch,
                  decoration: const InputDecoration(labelText: 'نام شعبه'),
                ),
                const SizedBox(height: 6),
                Text('کد تفصیلی: $code', style: AppWidgets.captionStyle()),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    if (result != true) return;
    await state.upsertDetail(AccountDetail(
      accCode: AccCodes.bank,
      detailCode: code,
      title: title.text.trim(),
      accountNo: accountNo.text.trim(),
      shabaCode: shaba.text.trim(),
      cardNo: card.text.trim(),
      branch: branch.text.trim(),
      accountType: 2,
      image: detail?.image ?? 'bank',
      addDate: detail?.addDate ?? todayJalaliDb(),
    ));
  }

  Future<void> _delete(BuildContext context, AccountDetail detail) async {
    final state = context.read<AppState>();
    if (await state.db.detailHasOperations(detail.detailCode)) {
      AppWidgets.snackBar(context, 'این حساب دارای گردش است و قابل حذف نیست');
      return;
    }
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف حساب بانکی',
      message: '«${detail.title}» حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok) return;
    await state.deleteDetail(detail.detailCode);
  }
}
