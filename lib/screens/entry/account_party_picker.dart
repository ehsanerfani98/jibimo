import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_colors.dart';
import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/category_icon_badge.dart';

/// انتخاب طرف حساب (حساب نقدی/بانکی) — معادل CashAccountPartyActivity
class AccountPartyPicker {
  static Future<AccountDetail?> show(BuildContext context, {AccountDetail? selected}) {
    return showModalBottomSheet<AccountDetail>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PartySheet(selected: selected),
    );
  }
}

class _PartySheet extends StatefulWidget {
  const _PartySheet({this.selected});

  final AccountDetail? selected;

  @override
  State<_PartySheet> createState() => _PartySheetState();
}

class _PartySheetState extends State<_PartySheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cash = state.cashAccounts
        .where((d) => query.isEmpty || d.title.contains(query))
        .toList();
    final banks = state.bankAccounts
        .where((d) => query.isEmpty || d.title.contains(query))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text('انتخاب طرف حساب', style: AppWidgets.titleStyle()),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'جستجوی حساب…',
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              children: [
                if (cash.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Text('حساب‌های نقدی', style: AppWidgets.captionStyle()),
                  ),
                  ...cash.map((d) => _tile(context, d, state, Icons.wallet_outlined)),
                ],
                if (banks.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                    child: Text('حساب‌های بانکی', style: AppWidgets.captionStyle()),
                  ),
                  ...banks.map((d) => _tile(context, d, state, Icons.account_balance)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AccountDetail d, AppState state, IconData icon) {
    final balance = state.detailBalanceSync(d.detailCode);
    final selected = widget.selected?.detailCode == d.detailCode;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: selected ? AppColors.lightGreen : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(d.title, style: AppWidgets.bodyStyle(size: 14)),
        subtitle: Text(
          '${d.accCode} / ${d.detailCode} • مانده: ${numberMask(balance)}',
          style: AppWidgets.captionStyle(size: 10.5),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle, color: AppColors.primary)
            : null,
        onTap: () => Navigator.pop(context, d),
      ),
    );
  }
}

/// انتخاب دسته (حساب) در فرم‌ها — نمایش همه دسته‌های یک گروه
class CategoryPicker {
  static Future<Account?> show(
    BuildContext context, {
    required int group,
    String? selectedCode,
  }) {
    return showModalBottomSheet<Account>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _CategorySheet(group: group, selectedCode: selectedCode),
    );
  }
}

class _CategorySheet extends StatefulWidget {
  const _CategorySheet({required this.group, this.selectedCode});

  final int group;
  final String? selectedCode;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = widget.group == AccGroups.outcomes ? state.outcomeCategories : state.incomeCategories;
    final items = all.where((a) => query.isEmpty || a.title.contains(query)).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text(
                  widget.group == AccGroups.outcomes ? 'انتخاب دسته هزینه' : 'انتخاب دسته درآمد',
                  style: AppWidgets.titleStyle(),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'جستجوی دسته…',
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: GridView.builder(
              controller: controller,
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 110,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final a = items[i];
                return InkWell(
                  onTap: () => Navigator.pop(context, a),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.selectedCode == a.code ? AppColors.lightGreen : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.selectedCode == a.code
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CategoryIconBadge(
                          image: a.image,
                          color: resolveCategoryColor(a),
                          size: 40,
                          elevated: false,
                        ),
                        const SizedBox(height: 4),
                        Text(a.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppWidgets.bodyStyle(size: 11)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// انتخاب شخص
class PersonPicker {
  static Future<Person?> show(BuildContext context, {String? selectedCode}) {
    return showModalBottomSheet<Person>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _PersonSheet(selectedCode: selectedCode),
    );
  }
}

class _PersonSheet extends StatefulWidget {
  const _PersonSheet({this.selectedCode});

  final String? selectedCode;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  String query = '';

  Future<void> _addPerson() async {
    final state = context.read<AppState>();
    final code = await state.nextPersonCode();
    if (!mounted) return;
    final name = TextEditingController();
    final phone = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('افزودن شخص جدید'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'نام شخص'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'نام را وارد کنید' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'شماره تماس (اختیاری)'),
                keyboardType: TextInputType.phone,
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
    );
    if (ok != true) {
      name.dispose();
      phone.dispose();
      return;
    }
    final person = Person(
      personId: code,
      name: name.text.trim(),
      code: phone.text.trim(),
      detailCode: code,
      createdAt: todayJalaliDb(),
      modifiedAt: todayJalaliDb(),
    );
    await state.upsertPerson(person);
    name.dispose();
    phone.dispose();
    if (mounted) Navigator.pop(context, person);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.persons
        .where((p) => query.isEmpty || p.name.contains(query))
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text('انتخاب شخص', style: AppWidgets.titleStyle()),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.person_add_alt, color: AppColors.primary),
                  tooltip: 'افزودن شخص جدید',
                  onPressed: _addPerson,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'جستجوی نام…',
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? AppWidgets.emptyState(
                    message: 'شخصی تعریف نشده است',
                    action: ElevatedButton(
                      onPressed: _addPerson,
                      child: const Text('افزودن شخص'),
                    ),
                  )
                : ListView.builder(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final p = items[i];
                      final balance = state.detailBalanceSync(p.detailCode);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        color: widget.selectedCode == p.detailCode
                            ? AppColors.lightGreen
                            : Colors.white,
                        child: ListTile(
                          leading: const Icon(Icons.person_outline, color: AppColors.primary),
                          title: Text(p.name, style: AppWidgets.bodyStyle(size: 14)),
                          subtitle: Text(
                            'مانده: ${numberMask(balance)}',
                            style: AppWidgets.captionStyle(size: 10.5),
                          ),
                          trailing: widget.selectedCode == p.detailCode
                              ? const Icon(Icons.check_circle, color: AppColors.primary)
                              : null,
                          onTap: () => Navigator.pop(context, p),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
