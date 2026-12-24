import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/input_widgets.dart';
import '../accounts/person_detail_screen.dart';
import '../entry/detail_turnover_screen.dart';

/// گزارش گردش پول — معادل CashFlowReportActivity (مجموع دارایی + فهرست حساب‌ها)
class CashFlowScreen extends StatefulWidget {
  const CashFlowScreen({super.key});

  @override
  State<CashFlowScreen> createState() => _CashFlowScreenState();
}

class _CashFlowScreenState extends State<CashFlowScreen> {
  String from = '';
  String to = '';
  double totalCash = 0;
  double totalBank = 0;
  List<AccountDetail> details = [];
  Map<String, double> balances = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    final t = todayJalali();
    from = '${t.year}0101';
    to = t.toDb();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final state = context.read<AppState>();
    final db = state.db;
    final cash = await db.accountDetails(type: 1);
    final banks = await db.accountDetails(type: 2);
    final map = <String, double>{};
    var cashSum = 0.0;
    var bankSum = 0.0;
    for (final d in cash) {
      final b = await db.detailBalance(d.detailCode);
      map[d.detailCode] = b;
      cashSum += b;
    }
    for (final d in banks) {
      final b = await db.detailBalance(d.detailCode);
      map[d.detailCode] = b;
      bankSum += b;
    }
    if (!mounted) return;
    setState(() {
      details = [...cash, ...banks];
      balances = map;
      totalCash = cashSum;
      totalBank = bankSum;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('گزارش گردش پول'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            onPressed: () async {
              final file = await state.exportCsv();
              if (!context.mounted) return;
              await Share.shareXFiles([XFile(file.path)], text: 'گزارش تراکنش‌ها');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Row(
            children: [
              Expanded(
                child: AppWidgets.sumCard(
                  title: 'حساب‌های نقدی',
                  value: numberMask(totalCash),
                  color: AppColors.primary,
                  icon: Icons.wallet_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppWidgets.sumCard(
                  title: 'حساب‌های بانکی',
                  value: numberMask(totalBank),
                  color: const Color(0xFF0277BD),
                  icon: Icons.account_balance,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet, color: Colors.white),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('جمع کل دارایی',
                      style: TextStyle(fontFamily: 'Vazir', color: Colors.white, fontSize: 13)),
                ),
                Text(
                  numberMask(totalCash + totalBank),
                  style: const TextStyle(
                    fontFamily: 'Vazir',
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppWidgets.sectionHeader('حساب‌ها'),
          if (loading)
            const Center(
                child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
          else if (details.isEmpty)
            AppWidgets.emptyState(
              message: 'حساب نقدی یا بانکی تعریف نشده است',
              action: ElevatedButton(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/cashAccounts');
                  _load();
                },
                child: const Text('ایجاد حساب'),
              ),
            )
          else
            ...details.map((d) {
              final b = balances[d.detailCode] ?? 0;
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: Icon(
                    d.accountType == 2 ? Icons.account_balance : Icons.wallet_outlined,
                    color: d.accountType == 2 ? const Color(0xFF0277BD) : AppColors.primary,
                  ),
                  title: Text(d.title, style: AppWidgets.bodyStyle(size: 14)),
                  subtitle: Text(
                    '${d.accCode} • ${d.detailCode}',
                    style: AppWidgets.captionStyle(size: 10.5),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        numberMask(b),
                        style: TextStyle(
                          fontFamily: 'Vazir',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: b < 0 ? const Color(0xFFB3261E) : AppColors.textPrimary,
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
                    ],
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DetailTurnoverScreen(detail: d)),
                    );
                    _load();
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// دفتر روزنامه — معادل گزارش journal (فهرست کامل تراکنش‌ها)
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  String from = '';
  String to = '';
  List<Operation> rows = [];
  double totalDebit = 0;
  double totalCredit = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    final t = todayJalali();
    from = '${t.year}${_two(t.month)}01';
    to = t.toDb();
    _load();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _load() async {
    setState(() => loading = true);
    final db = context.read<AppState>().db;
    final result = await db.operations(from: from, to: to, limit: 2000);
    if (!mounted) return;
    setState(() {
      rows = result;
      totalDebit = result.fold<double>(0, (a, o) => a + o.price);
      totalCredit = totalDebit;
      loading = false;
    });
  }

  Future<void> _openOperation(Operation op) async {
    final state = context.read<AppState>();
    final account = state.accountByCode(
      op.dbAccCode.startsWith('7')
          ? op.dbAccCode
          : op.crAccCode.startsWith('6')
              ? op.crAccCode
              : '',
    );
    if (account != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoryScreenForEdit(account: account, operation: op)),
      );
      await _load();
      return;
    }
    final del = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(op.description.isEmpty ? 'جزئیات تراکنش' : op.description),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تاریخ: ${JalaliDate.fromDb(op.date).toDisplay()} — ${op.time}'),
            const SizedBox(height: 4),
            Text('مبلغ: ${numberMask(op.price)}'),
            const SizedBox(height: 4),
            Text('بدهکار: ${op.dbAccTitle}${op.dbDetailTitle == null ? '' : ' / ${op.dbDetailTitle}'}'),
            const SizedBox(height: 4),
            Text('بستانکار: ${op.crAccTitle}${op.crDetailTitle == null ? '' : ' / ${op.crDetailTitle}'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Color(0xFFB3261E))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
    if (del == true && mounted) {
      await state.deleteOperation(op.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دفتر روزنامه')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    const Icon(Icons.menu_book_outlined, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${JalaliDate.fromDb(from).toDisplay()} تا ${JalaliDate.fromDb(to).toDisplay()}',
                        style: AppWidgets.bodyStyle(size: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final range = await DateRangePicker.show(context);
                        if (range != null) {
                          setState(() {
                            from = range.$1;
                            to = range.$2;
                          });
                          _load();
                        }
                      },
                      child: const Text('تغییر'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('تعداد: ${rows.length}',
                      style: AppWidgets.captionStyle(size: 11.5)),
                ),
                Text('جمع: ${numberMask(totalDebit)}',
                    style: AppWidgets.bodyStyle(size: 12)),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? AppWidgets.emptyState(message: 'در این بازه تراکنشی ثبت نشده است')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                        itemCount: rows.length,
                        itemBuilder: (context, i) => _JournalRow(
                          operation: rows[i],
                          onTap: () => _openOperation(rows[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _JournalRow extends StatelessWidget {
  const _JournalRow({required this.operation, required this.onTap});

  final Operation operation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayDate = JalaliDate.fromDb(operation.date).toDisplay();
    final shortDate = displayDate.length > 5 ? displayDate.substring(5) : displayDate;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(shortDate, style: AppWidgets.captionStyle(size: 11)),
                  const SizedBox(width: 8),
                  Text(operation.time, style: AppWidgets.captionStyle(size: 11)),
                  const Spacer(),
                  Text(
                    numberMask(operation.price),
                    style: AppWidgets.bodyStyle(size: 13.5),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _AccountLine(
                        label: 'بد', title: operation.dbAccTitle, detail: operation.dbDetailTitle),
                  ),
                  const Icon(Icons.arrow_left, textDirection: TextDirection.ltr, size: 16, color: AppColors.textSecondary),
                  Expanded(
                    child: _AccountLine(
                        label: 'بس', title: operation.crAccTitle, detail: operation.crDetailTitle),
                  ),
                ],
              ),
              if (operation.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  operation.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppWidgets.captionStyle(size: 11.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountLine extends StatelessWidget {
  const _AccountLine({required this.label, required this.title, this.detail});

  final String label;
  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: AppColors.scaffold,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(label, style: AppWidgets.captionStyle(size: 9)),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            detail == null || detail!.isEmpty ? title : '$title / $detail',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppWidgets.bodyStyle(size: 11),
          ),
        ),
      ],
    );
  }
}

/// بدهکاران و بستانکاران — معادل DebtorsCreditorsReportActivity
class DebtorsScreen extends StatefulWidget {
  const DebtorsScreen({super.key});

  @override
  State<DebtorsScreen> createState() => _DebtorsScreenState();
}

class _DebtorsScreenState extends State<DebtorsScreen> {
  bool showDebtors = true;
  Map<Person, double> balances = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final db = context.read<AppState>().db;
    final persons = await db.persons(onlyVisible: false);
    final map = <Person, double>{};
    for (final p in persons) {
      map[p] = await db.detailBalance(p.detailCode);
    }
    if (!mounted) return;
    setState(() {
      balances = map;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = balances.entries
        .where((e) => showDebtors ? e.value > 0 : e.value < 0)
        .toList()
      ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
    final total = entries.fold<double>(0, (a, e) => a + e.value.abs());

    return Scaffold(
      appBar: AppBar(title: const Text('بدهکاران و بستانکاران')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('بدهکاران من')),
                ButtonSegment(value: false, label: Text('طلبکاران من')),
              ],
              selected: {showDebtors},
              onSelectionChanged: (v) => setState(() => showDebtors = v.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Text(
                  showDebtors ? 'جمع مطالبات:' : 'جمع بدهی:',
                  style: AppWidgets.bodyStyle(size: 13),
                ),
                const Spacer(),
                Text(
                  numberMask(total),
                  style: AppWidgets.bodyStyle(
                    size: 15,
                    color: showDebtors ? const Color(0xFF1B7A4A) : const Color(0xFFB3261E),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : entries.isEmpty
                    ? AppWidgets.emptyState(
                        message: showDebtors
                            ? 'کسی به شما بدهکار نیست'
                            : 'شما به کسی بدهکار نیستید',
                        icon: Icons.check_circle_outline,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                        itemCount: entries.length,
                        itemBuilder: (context, i) {
                          final p = entries[i].key;
                          final b = entries[i].value;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => PersonDetailScreen(person: p)),
                                );
                                _load();
                              },
                              leading: CircleAvatar(
                                backgroundColor: showDebtors
                                    ? AppColors.lightGreen
                                    : AppColors.lightRed,
                                child: Text(
                                  p.name.isNotEmpty ? p.name[0] : '؟',
                                  style: const TextStyle(
                                      fontFamily: 'Vazir', color: AppColors.primary),
                                ),
                              ),
                              title: Text(p.name, style: AppWidgets.bodyStyle(size: 14)),
                              subtitle: Text(
                                p.code.isEmpty ? 'کد ${p.detailCode}' : p.code,
                                style: AppWidgets.captionStyle(size: 10.5),
                              ),
                              trailing: Text(
                                numberMask(b.abs()),
                                style: TextStyle(
                                  fontFamily: 'Vazir',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: showDebtors
                                      ? const Color(0xFF1B7A4A)
                                      : const Color(0xFFB3261E),
                                ),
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
