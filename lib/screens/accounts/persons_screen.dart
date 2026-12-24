import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../entry/transfer_screen.dart';

/// مدیریت اشخاص — معادل CounterPartyActivity/AddPersonActivity
class PersonsScreen extends StatelessWidget {
  const PersonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.persons;
    return Scaffold(
      appBar: AppBar(title: const Text('اشخاص')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, null),
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: items.isEmpty
          ? AppWidgets.emptyState(
              message: 'شخصی تعریف نشده است',
              icon: Icons.people_outline,
              action: ElevatedButton(
                onPressed: () => _edit(context, null),
                child: const Text('افزودن شخص'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final p = items[i];
                final balance = state.detailBalanceSync(p.detailCode);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => PersonDetailScreen(person: p)),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.lightGreen,
                      child: Text(
                        p.name.isNotEmpty ? p.name[0] : '؟',
                        style: const TextStyle(fontFamily: 'Vazir', color: AppColors.primary),
                      ),
                    ),
                    title: Text(p.name, style: AppWidgets.bodyStyle(size: 14.5)),
                    subtitle: Text(
                      '${p.code}${p.code.isEmpty ? '' : ' • '}${p.description}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppWidgets.captionStyle(size: 11),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              numberMask(balance.abs()),
                              style: TextStyle(
                                fontFamily: 'Vazir',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: balance > 0
                                    ? const Color(0xFF1B7A4A)
                                    : balance < 0
                                        ? const Color(0xFFB3261E)
                                        : AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              balance > 0
                                  ? 'بدهکار (طلب شما)'
                                  : balance < 0
                                      ? 'بستانکار (بدهی شما)'
                                      : 'تسویه',
                              style: AppWidgets.captionStyle(size: 9.5),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _edit(context, p),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFB3261E)),
                          onPressed: () => _delete(context, p),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _edit(BuildContext context, Person? person) async {
    final state = context.read<AppState>();
    final code = person?.detailCode ?? await state.nextPersonCode();
    if (!context.mounted) return;
    final name = TextEditingController(text: person?.name ?? '');
    final phone = TextEditingController(text: person?.code ?? '');
    final desc = TextEditingController(text: person?.description ?? '');
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(person == null ? 'افزودن شخص' : 'ویرایش شخص'),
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
                decoration: const InputDecoration(labelText: 'شماره تماس'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'توضیح'),
              ),
              const SizedBox(height: 6),
              Text('کد تفصیلی: $code', style: AppWidgets.captionStyle()),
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
    if (result != true) {
      name.dispose();
      phone.dispose();
      desc.dispose();
      return;
    }
    await state.upsertPerson(Person(
      personId: person?.personId ?? code,
      name: name.text.trim(),
      code: phone.text.trim(),
      description: desc.text.trim(),
      detailCode: code,
      createdAt: person?.createdAt ?? todayJalaliDb(),
      modifiedAt: todayJalaliDb(),
    ));
    name.dispose();
    phone.dispose();
    desc.dispose();
  }

  Future<void> _delete(BuildContext context, Person person) async {
    final state = context.read<AppState>();
    if (await state.db.personHasOperations(person.detailCode)) {
      if (context.mounted) {
        AppWidgets.snackBar(context, 'این شخص دارای گردش است و قابل حذف نیست');
      }
      return;
    }
    if (!context.mounted) return;
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف شخص',
      message: '«${person.name}» حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok) return;
    await state.deletePerson(person.detailCode);
  }
}

/// جزئیات و گردش یک شخص — معادل PersonDetailScreen در نسخه اندروید
class PersonDetailScreen extends StatefulWidget {
  const PersonDetailScreen({super.key, required this.person});

  final Person person;

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  List<Operation> ops = [];
  double balance = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final result = await state.db.operations(detailCode: widget.person.detailCode, limit: 300);
    final b = await state.db.detailBalance(widget.person.detailCode);
    if (!mounted) return;
    setState(() {
      ops = result;
      balance = b;
    });
  }

  Future<void> _deleteOperation(Operation op) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف تراکنش',
      message: 'این تراکنش حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().deleteOperation(op.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.person.name)),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'pay',
            backgroundColor: const Color(0xFFB3261E),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PayReceiveScreen(isPay: true, initialPerson: widget.person),
                ),
              );
              _load();
            },
            icon: const Icon(Icons.arrow_upward),
            label: const Text('پرداخت'),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'receive',
            backgroundColor: const Color(0xFF1B7A4A),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PayReceiveScreen(isPay: false, initialPerson: widget.person),
                ),
              );
              _load();
            },
            icon: const Icon(Icons.arrow_downward),
            label: const Text('دریافت'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 200),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مانده حساب', style: AppWidgets.captionStyle()),
                      const SizedBox(height: 4),
                      Text(
                        numberMask(balance.abs()),
                        style: TextStyle(
                          fontFamily: 'Vazir',
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: balance > 0
                              ? const Color(0xFF1B7A4A)
                              : balance < 0
                                  ? const Color(0xFFB3261E)
                                  : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: balance > 0
                        ? AppColors.lightGreen
                        : balance < 0
                            ? AppColors.lightRed
                            : AppColors.scaffold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    balance > 0
                        ? 'بدهکار (طلب شما)'
                        : balance < 0
                            ? 'بستانکار (بدهی شما)'
                            : 'تسویه / بدون گردش',
                    style: AppWidgets.captionStyle(
                      size: 11.5,
                      color: balance > 0
                          ? const Color(0xFF1B7A4A)
                          : balance < 0
                              ? const Color(0xFFB3261E)
                              : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppWidgets.sectionHeader(
            'گردش‌ها',
            action: Text('${ops.length} تراکنش', style: AppWidgets.captionStyle(size: 11)),
          ),
          if (ops.isEmpty)
            AppWidgets.emptyState(message: 'گردشی برای این شخص ثبت نشده است')
          else
            ...ops.map((o) {
              // وقتی شخص بدهکار است یعنی به شخص پرداخت کرده‌ایم (طلب ما زیاد شده)
              final isPaidToPerson = o.dbDetailCode == widget.person.detailCode;
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    isPaidToPerson ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isPaidToPerson ? const Color(0xFFB3261E) : const Color(0xFF1B7A4A),
                  ),
                  title: Text(
                    o.description.isEmpty
                        ? (isPaidToPerson ? 'پرداخت به شخص' : 'دریافت از شخص')
                        : o.description,
                    style: AppWidgets.bodyStyle(size: 13.5),
                  ),
                  subtitle: Text(
                    '${JalaliDate.fromDb(o.date).toDisplay()} • ${o.time}',
                    style: AppWidgets.captionStyle(size: 10.5),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        numberMask(o.price),
                        style: TextStyle(
                          fontFamily: 'Vazir',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isPaidToPerson
                              ? const Color(0xFFB3261E)
                              : const Color(0xFF1B7A4A),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            size: 18, color: AppColors.textSecondary),
                        onPressed: () => _deleteOperation(o),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
