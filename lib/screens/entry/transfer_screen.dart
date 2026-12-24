import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/input_widgets.dart';
import 'account_party_picker.dart';

/// جیب به جیب — انتقال بین دو حساب دارایی
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  AccountDetail? from;
  AccountDetail? to;
  double amount = 0;
  final _descController = TextEditingController();
  JalaliDate date = todayJalali();
  String time = nowTimeString();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final state = context.read<AppState>();
    final defaultDetail = await state.db.defaultCashDetail();
    final details = [...state.cashAccounts, ...state.bankAccounts];
    if (!mounted) return;
    setState(() {
      from = defaultDetail ?? (details.isNotEmpty ? details.first : null);
      to = details.where((d) => d.detailCode != from?.detailCode).firstOrNull;
    });
  }

  Future<void> _save() async {
    if (amount <= 0) {
      AppWidgets.snackBar(context, 'مبلغ وارد نشده است');
      return;
    }
    if (from == null || to == null) {
      AppWidgets.snackBar(context, 'حساب مبدأ و مقصد را انتخاب کنید');
      return;
    }
    if (from!.detailCode == to!.detailCode) {
      AppWidgets.snackBar(context, 'حساب مبدأ و مقصد نباید مشابه باشند');
      return;
    }
    setState(() => saving = true);
    final state = context.read<AppState>();
    final desc = _descController.text.trim();
    final op = Operation(
      id: state.newOperationId(),
      price: amount,
      date: date.toDb(),
      time: time,
      description: desc.isEmpty
          ? 'جیب به جیب از ${from!.title} به ${to!.title}'
          : desc,
      crAccCode: from!.accCode,
      crAccTitle: state.accountTitle(from!.accCode),
      crDetailCode: from!.detailCode,
      crDetailTitle: from!.title,
      dbAccCode: to!.accCode,
      dbAccTitle: state.accountTitle(to!.accCode),
      dbDetailCode: to!.detailCode,
      dbDetailTitle: to!.title,
      monetaryUnit: state.settings.monetaryUnit,
      addedBy: AddedBy.manual,
      addTime: nowTimeString(),
      operationType: OperationType.internal,
    );
    await state.saveOperation(op);
    await state.refresh();
    if (!mounted) return;
    setState(() {
      saving = false;
      amount = 0;
      _descController.clear();
    });
    AppWidgets.snackBar(context, 'انتقال با موفقیت ثبت شد');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('جیب به جیب')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _SideBox(
                  label: 'از حساب',
                  detail: from,
                  balance: from == null ? null : state.detailBalanceSync(from!.detailCode),
                  icon: Icons.logout,
                  onTap: () async {
                    final picked = await AccountPartyPicker.show(context, selected: from);
                    if (picked != null) setState(() => from = picked);
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.sync_alt, color: AppColors.primary, size: 28),
              ),
              Expanded(
                child: _SideBox(
                  label: 'به حساب',
                  detail: to,
                  balance: to == null ? null : state.detailBalanceSync(to!.detailCode),
                  icon: Icons.login,
                  onTap: () async {
                    final picked = await AccountPartyPicker.show(context, selected: to);
                    if (picked != null) setState(() => to = picked);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AmountField(
            label: 'مبلغ (${state.monetaryUnitTitle})',
            value: amount,
            onChanged: (v) => setState(() => amount = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DateField(
                  date: date,
                  onTap: () async {
                    final picked = await JalaliDatePicker.show(context, initial: date);
                    if (picked != null) setState(() => date = picked);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TimePickerField(
                  label: 'ساعت',
                  time: time,
                  onChanged: (t) => setState(() => time = t),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            decoration: const InputDecoration(labelText: 'شرح (اختیاری)'),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: saving ? null : _save,
            icon: const Icon(Icons.swap_horiz),
            label: const Text('ثبت انتقال'),
          ),
        ],
      ),
    );
  }
}

class _SideBox extends StatelessWidget {
  const _SideBox({
    required this.label,
    required this.detail,
    required this.balance,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final AccountDetail? detail;
  final double? balance;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(label, style: AppWidgets.captionStyle(size: 11)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              detail?.title ?? 'انتخاب حساب',
              style: AppWidgets.bodyStyle(size: 13.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (detail != null && balance != null)
              Text(
                'مانده: ${numberMask(balance!)}',
                style: AppWidgets.captionStyle(size: 10),
              ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});

  final JalaliDate date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تاریخ', style: AppWidgets.captionStyle(size: 11)),
            const SizedBox(height: 4),
            Text(date.toDisplay(), style: AppWidgets.bodyStyle(size: 13)),
          ],
        ),
      ),
    );
  }
}

/// پرداخت به شخص / دریافت از شخص — معادل عملیات pay/take در نسخه اصلی
class PayReceiveScreen extends StatefulWidget {
  const PayReceiveScreen({super.key, required this.isPay, this.initialPerson});

  final bool isPay; // true = پرداخت به شخص، false = دریافت از شخص
  final Person? initialPerson;

  @override
  State<PayReceiveScreen> createState() => _PayReceiveScreenState();
}

class _PayReceiveScreenState extends State<PayReceiveScreen> {
  Person? person;
  AccountDetail? account;
  double amount = 0;
  final _descController = TextEditingController();
  JalaliDate date = todayJalali();
  String time = nowTimeString();
  bool saving = false;

  @override
  void initState() {
    super.initState();
    person = widget.initialPerson;
    _init();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final state = context.read<AppState>();
    final def = await state.db.defaultCashDetail();
    if (!mounted) return;
    setState(() {
      account = def ??
          (state.cashAccounts.isNotEmpty
              ? state.cashAccounts.first
              : (state.bankAccounts.isNotEmpty ? state.bankAccounts.first : null));
    });
  }

  Future<void> _save() async {
    if (amount <= 0) {
      AppWidgets.snackBar(context, 'مبلغ وارد نشده است');
      return;
    }
    if (person == null || account == null) {
      AppWidgets.snackBar(context, 'شخص و حساب را انتخاب کنید');
      return;
    }
    setState(() => saving = true);
    final state = context.read<AppState>();
    final desc = _descController.text.trim();

    final op = Operation(
      id: state.newOperationId(),
      price: amount,
      date: date.toDb(),
      time: time,
      description: desc.isEmpty
          ? '${widget.isPay ? 'پرداخت به' : 'دریافت از'} ${person!.name}'
          : desc,
      crAccCode: widget.isPay ? account!.accCode : AccCodes.debtors,
      crAccTitle: widget.isPay
          ? state.accountTitle(account!.accCode)
          : state.accountTitle(AccCodes.debtors),
      crDetailCode: widget.isPay ? account!.detailCode : person!.detailCode,
      crDetailTitle: widget.isPay ? account!.title : person!.name,
      dbAccCode: widget.isPay ? AccCodes.debtors : account!.accCode,
      dbAccTitle: widget.isPay
          ? state.accountTitle(AccCodes.debtors)
          : state.accountTitle(account!.accCode),
      dbDetailCode: widget.isPay ? person!.detailCode : account!.detailCode,
      dbDetailTitle: widget.isPay ? person!.name : account!.title,
      monetaryUnit: state.settings.monetaryUnit,
      addedBy: AddedBy.manual,
      addTime: nowTimeString(),
      operationType: widget.isPay ? OperationType.pay : OperationType.receive,
    );

    await state.saveOperation(op);
    await state.refresh();
    if (!mounted) return;
    setState(() {
      saving = false;
      amount = 0;
      _descController.clear();
    });
    AppWidgets.snackBar(
      context,
      widget.isPay ? 'پرداخت ثبت شد' : 'دریافت ثبت شد',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final title = widget.isPay ? 'پرداخت به شخص' : 'دریافت از شخص';
    final accent = widget.isPay ? const Color(0xFFB3261E) : const Color(0xFF1B7A4A);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(widget.isPay ? Icons.person_remove : Icons.person_add_alt_1,
                  color: accent),
              title: Text(person?.name ?? 'انتخاب شخص', style: AppWidgets.bodyStyle(size: 14.5)),
              subtitle: Text(
                'مانده: ${_balanceText(state, person?.detailCode ?? '')}',
                style: AppWidgets.captionStyle(size: 11),
              ),
              trailing: const Icon(Icons.keyboard_arrow_right),
              onTap: () async {
                final picked = await PersonPicker.show(
                  context,
                  selectedCode: person?.detailCode,
                );
                if (picked != null) setState(() => person = picked);
              },
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary),
              title: Text(
                widget.isPay ? 'پرداخت از حساب' : 'دریافت به حساب',
                style: AppWidgets.captionStyle(size: 11),
              ),
              subtitle: Text(account?.title ?? 'انتخاب حساب', style: AppWidgets.bodyStyle(size: 14)),
              trailing: const Icon(Icons.keyboard_arrow_right),
              onTap: () async {
                final picked = await AccountPartyPicker.show(context, selected: account);
                if (picked != null) setState(() => account = picked);
              },
            ),
          ),
          const SizedBox(height: 14),
          AmountField(
            label: 'مبلغ (${state.monetaryUnitTitle})',
            value: amount,
            onChanged: (v) => setState(() => amount = v),
            accentColor: accent,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DateField(
                  date: date,
                  onTap: () async {
                    final picked = await JalaliDatePicker.show(context, initial: date);
                    if (picked != null) setState(() => date = picked);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TimePickerField(
                  label: 'ساعت',
                  time: time,
                  onChanged: (t) => setState(() => time = t),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            decoration: InputDecoration(
              labelText: 'شرح (اختیاری)',
              hintText: widget.isPay ? 'مثلاً: قسط، طلب، هزینه مشترک' : 'مثلاً: طلب، وام، مشارکت',
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: saving ? null : _save,
            icon: Icon(widget.isPay ? Icons.arrow_upward : Icons.arrow_downward),
            label: Text(widget.isPay ? 'ثبت پرداخت' : 'ثبت دریافت'),
            style: ElevatedButton.styleFrom(backgroundColor: accent),
          ),
        ],
      ),
    );
  }

  String _balanceText(AppState state, String code) {
    if (code.isEmpty) return '—';
    final b = state.detailBalanceSync(code);
    return '${b < 0 ? '-' : ''}${numberMask(b.abs())}';
  }
}
