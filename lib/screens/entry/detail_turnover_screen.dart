import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/input_widgets.dart';
import 'account_party_picker.dart';

/// گردش یک حساب تفصیلی — معادل CashFlowReportActivity برای یک حساب
class DetailTurnoverScreen extends StatefulWidget {
  const DetailTurnoverScreen({super.key, required this.detail});

  final AccountDetail detail;

  @override
  State<DetailTurnoverScreen> createState() => _DetailTurnoverScreenState();
}

class _DetailTurnoverScreenState extends State<DetailTurnoverScreen> {
  late String from;
  late String to;
  List<TurnoverRow> rows = [];
  BalanceResult? totals;
  double opening = 0;
  double closing = 0;

  @override
  void initState() {
    super.initState();
    final t = todayJalali();
    from = '${t.year}0101';
    to = t.toDb();
    _load();
  }

  Future<void> _load() async {
    final db = context.read<AppState>().db;
    final f = from.length == 6 ? '${from}01' : from;
    final open = await db.detailBalanceBefore(widget.detail.detailCode, f);
    final result = await db.turnover(
      detailCode: widget.detail.detailCode,
      from: f,
      to: to,
      openingBalance: open,
    );
    final sum = await db.detailBalanceInRange(widget.detail.detailCode, f, to);
    if (!mounted) return;
    setState(() {
      // مانده در پایگاه داده به ترتیب زمانی (قدیم به جدید) محاسبه شده است؛
      // برای نمایش، جدیدترین تراکنش در بالای فهرست قرار می‌گیرد.
      rows = result.reversed.toList();
      totals = sum;
      opening = open;
      closing = result.isEmpty ? open : result.last.balance;
    });
  }

  @override
  Widget build(BuildContext context) {
    final balance = closing;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.detail.title),
            Text(
              'گردش حساب • کد ${widget.detail.detailCode}',
              style: TextStyle(fontFamily: 'Vazir', fontSize: 11, color: AppColors.amber),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            onPressed: () => _export(context),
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
                  title: 'مانده پایان دوره',
                  value: numberMask(balance),
                  color: balance >= 0 ? const Color(0xFF1B7A4A) : const Color(0xFFB3261E),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppWidgets.sumCard(
                  title: 'جمع واریز',
                  value: numberMask(totals?.debit ?? 0),
                  color: const Color(0xFF1B7A4A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppWidgets.sumCard(
                  title: 'جمع برداشت',
                  value: numberMask(totals?.credit ?? 0),
                  color: const Color(0xFFB3261E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  const Icon(Icons.date_range, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${JalaliDate.fromDb(from).toDisplay()} تا ${JalaliDate.fromDb(to).toDisplay()}',
                      style: AppWidgets.bodyStyle(size: 12.5),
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
                    child: const Text('تغییر بازه'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            AppWidgets.emptyState(message: 'در این بازه گردشی ثبت نشده است')
          else
            Card(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            flex: 3,
                            child: Text('شرح',
                                style: AppWidgets.bodyStyle(size: 11.5, color: Colors.white))),
                        Expanded(
                            flex: 2,
                            child: Text('تاریخ',
                                textAlign: TextAlign.center,
                                style: AppWidgets.bodyStyle(size: 11.5, color: Colors.white))),
                        Expanded(
                            flex: 2,
                            child: Text('واریز',
                                textAlign: TextAlign.center,
                                style: AppWidgets.bodyStyle(size: 11.5, color: Colors.white))),
                        Expanded(
                            flex: 2,
                            child: Text('برداشت',
                                textAlign: TextAlign.center,
                                style: AppWidgets.bodyStyle(size: 11.5, color: Colors.white))),
                        Expanded(
                            flex: 2,
                            child: Text('مانده',
                                textAlign: TextAlign.center,
                                style: AppWidgets.bodyStyle(size: 11.5, color: Colors.white))),
                      ],
                    ),
                  ),
                  for (var i = 0; i < rows.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        color: i.isEven ? Colors.white : AppColors.scaffold,
                        border: const Border(top: BorderSide(color: AppColors.border, width: 0.5)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              rows[i].description.isEmpty ? '—' : rows[i].description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppWidgets.bodyStyle(size: 11),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              _shortDate(rows[i].date),
                              textAlign: TextAlign.center,
                              style: AppWidgets.bodyStyle(size: 11),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              rows[i].debit == 0 ? '' : numberMask(rows[i].debit),
                              textAlign: TextAlign.center,
                              style: AppWidgets.bodyStyle(
                                  size: 11, color: const Color(0xFF1B7A4A)),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              rows[i].credit == 0 ? '' : numberMask(rows[i].credit),
                              textAlign: TextAlign.center,
                              style: AppWidgets.bodyStyle(
                                  size: 11, color: const Color(0xFFB3261E)),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              numberMask(rows[i].balance),
                              textAlign: TextAlign.center,
                              style: AppWidgets.bodyStyle(size: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _shortDate(String dbDate) {
    final display = JalaliDate.fromDb(dbDate).toDisplay();
    return display.length > 5 ? display.substring(5) : display;
  }

  Future<void> _export(BuildContext context) async {
    final state = context.read<AppState>();
    final file = await state.exportCsv();
    if (!context.mounted) return;
    await Share.shareXFiles([XFile(file.path)], text: 'گزارش گردش ${widget.detail.title}');
  }
}

/// فهرست تراکنش‌ها با فیلتر — معادل SearchOperationsActivity
class OperationsListScreen extends StatefulWidget {
  const OperationsListScreen({
    super.key,
    required this.title,
    this.from,
    this.to,
    this.onlyGroup,
    this.searchText,
    this.detailCode,
  });

  final String title;
  final String? from;
  final String? to;
  final int? onlyGroup;
  final String? searchText;
  final String? detailCode;

  @override
  State<OperationsListScreen> createState() => _OperationsListScreenState();
}

class _OperationsListScreenState extends State<OperationsListScreen> {
  String query = '';
  List<Operation> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = context.read<AppState>().db;
    final result = await db.operations(
      from: widget.from,
      to: widget.to,
      detailCode: widget.detailCode,
      searchText: query.isEmpty ? widget.searchText : query,
      limit: 800,
    );
    final filtered = widget.onlyGroup == null
        ? result
        : result.where((o) {
              final group = o.dbAccCode.isNotEmpty ? o.dbAccCode.substring(0, 1) : '';
              final crGroup = o.crAccCode.isNotEmpty ? o.crAccCode.substring(0, 1) : '';
              return group == '${widget.onlyGroup}' || crGroup == '${widget.onlyGroup}';
            }).toList();
    if (!mounted) return;
    setState(() {
      items = filtered;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'جستجو در شرح یا مبلغ…',
                isDense: true,
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (v) {
                query = v;
                _load();
              },
            ),
          ),
          if (widget.from != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.date_range, size: 15, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${JalaliDate.fromDb(widget.from!).toDisplay()} تا ${JalaliDate.fromDb(widget.to ?? todayJalaliDb()).toDisplay()}',
                    style: AppWidgets.captionStyle(size: 11.5),
                  ),
                ],
              ),
            ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? AppWidgets.emptyState(message: 'تراکنشی با این فیلتر پیدا نشد')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                        itemCount: items.length,
                        itemBuilder: (context, i) => _OperationRow(
                          operation: items[i],
                          onTap: () => _edit(context, items[i]),
                          onDelete: () => _delete(context, items[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, Operation op) async {
    final state = context.read<AppState>();
    final account = state.accountByCode(
      op.dbAccCode.startsWith('7')
          ? op.dbAccCode
          : op.crAccCode.startsWith('6')
              ? op.crAccCode
              : '',
    );
    if (account != null && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoryScreenForEdit(account: account, operation: op)),
      );
      _load();
    } else {
      await _showDetails(context, op);
    }
  }

  Future<void> _showDetails(BuildContext context, Operation op) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(op.description.isEmpty ? 'جزئیات تراکنش' : op.description),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('تاریخ', '${JalaliDate.fromDb(op.date).toDisplay()} — ${op.time}'),
            _row('مبلغ', numberMask(op.price)),
            _row('بدهکار', op.dbAccTitle),
            _row('بستانکار', op.crAccTitle),
            if (op.dbDetailTitle != null) _row('تفصیل بدهکار', op.dbDetailTitle!),
            if (op.crDetailTitle != null) _row('تفصیل بستانکار', op.crDetailTitle!),
            _row('منبع', _sourceLabel(op.addedBy)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(width: 90, child: Text(label, style: AppWidgets.captionStyle())),
            Expanded(child: Text(value, style: AppWidgets.bodyStyle(size: 13))),
          ],
        ),
      );

  String _sourceLabel(int addedBy) => switch (addedBy) {
        AddedBy.manual => 'دستی',
        AddedBy.smsBank => 'پیامک بانکی',
        AddedBy.smsBill => 'پیامک قبض',
        AddedBy.restore => 'بازیابی پشتیبان',
        AddedBy.excel => 'خواندن از اکسل',
        _ => 'سایر',
      };

  Future<void> _delete(BuildContext context, Operation op) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف تراکنش',
      message: 'این تراکنش حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !context.mounted) return;
    await context.read<AppState>().deleteOperation(op.id);
    _load();
  }
}

/// ویرایش تراکنش از مسیر جستجو — صفحه دسته با مقادیر موجود
class CategoryScreenForEdit extends StatelessWidget {
  const CategoryScreenForEdit({super.key, required this.account, required this.operation});

  final Account account;
  final Operation operation;

  @override
  Widget build(BuildContext context) {
    return CategoryScreenForEditBody(account: account, operation: operation);
  }
}

/// نمایش فرم ویرایش — با preload کردن مقادیر
class CategoryScreenForEditBody extends StatefulWidget {
  const CategoryScreenForEditBody({super.key, required this.account, required this.operation});

  final Account account;
  final Operation operation;

  @override
  State<CategoryScreenForEditBody> createState() => _CategoryScreenForEditBodyState();
}

class _CategoryScreenForEditBodyState extends State<CategoryScreenForEditBody> {
  late double amount;
  late JalaliDate date;
  late String time;
  late final TextEditingController _descController;
  AccountDetail? party;
  String? imagePath;

  bool get _isIncome => widget.account.code.startsWith('6');

  @override
  void initState() {
    super.initState();
    final op = widget.operation;
    amount = op.price;
    date = JalaliDate.fromDb(op.date);
    time = op.time;
    _descController = TextEditingController(text: op.description);
    imagePath = op.imagePath;
    _initParty();
  }

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _initParty() async {
    final db = context.read<AppState>().db;
    final code = _isIncome ? widget.operation.dbDetailCode : widget.operation.crDetailCode;
    if (code == null) return;
    final d = await db.accountDetailByCode(code);
    if (mounted && d != null) setState(() => party = d);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text('ویرایش: ${widget.account.title}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AmountField(
            label: 'مبلغ (${state.monetaryUnitTitle})',
            value: amount,
            onChanged: (v) => setState(() => amount = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final picked = await JalaliDatePicker.show(context, initial: date);
                    if (picked != null) setState(() => date = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(date.toDisplay(), style: AppWidgets.bodyStyle(size: 13)),
                  ),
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
            decoration: const InputDecoration(labelText: 'شرح'),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: Text(party?.title ?? 'طرف حساب'),
              trailing: const Icon(Icons.keyboard_arrow_right),
              onTap: () async {
                final picked = await AccountPartyPicker.show(context, selected: party);
                if (picked != null) setState(() => party = picked);
              },
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _save,
            child: const Text('ذخیره تغییرات'),
          ),
          TextButton(
            onPressed: _delete,
            child: const Text('حذف تراکنش', style: TextStyle(color: Color(0xFFB3261E))),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (amount <= 0) {
      AppWidgets.snackBar(context, 'مبلغ باید بیشتر از صفر باشد');
      return;
    }
    final state = context.read<AppState>();
    final op = widget.operation;
    String crAccCode = op.crAccCode;
    String crAccTitle = op.crAccTitle;
    String? crDetail = op.crDetailCode;
    String? crDetailTitle = op.crDetailTitle;
    String dbAccCode = op.dbAccCode;
    String dbAccTitle = op.dbAccTitle;
    String? dbDetail = op.dbDetailCode;
    String? dbDetailTitle = op.dbDetailTitle;

    if (party != null) {
      if (_isIncome) {
        dbAccCode = party!.accCode;
        dbAccTitle = state.accountTitle(party!.accCode);
        dbDetail = party!.detailCode;
        dbDetailTitle = party!.title;
      } else {
        crAccCode = party!.accCode;
        crAccTitle = state.accountTitle(party!.accCode);
        crDetail = party!.detailCode;
        crDetailTitle = party!.title;
      }
    }

    final updated = Operation(
      id: op.id,
      price: amount,
      date: date.toDb(),
      time: time,
      description: _descController.text.trim(),
      crAccCode: crAccCode,
      crAccTitle: crAccTitle,
      dbAccCode: dbAccCode,
      dbAccTitle: dbAccTitle,
      crDetailCode: crDetail,
      crDetailTitle: crDetailTitle,
      dbDetailCode: dbDetail,
      dbDetailTitle: dbDetailTitle,
      monetaryUnit: op.monetaryUnit,
      addedBy: op.addedBy,
      tag: op.tag,
      addTime: op.addTime,
      editTime: nowTimeString(),
      status: op.status,
      imagePath: imagePath,
      operationType: op.operationType,
    );
    await state.saveOperation(updated);
    await state.refresh();
    if (mounted) {
      AppWidgets.snackBar(context, 'تغییرات ذخیره شد');
      Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف تراکنش',
      message: 'این تراکنش حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().deleteOperation(widget.operation.id);
    if (mounted) Navigator.pop(context);
  }
}

class _OperationRow extends StatelessWidget {
  const _OperationRow({required this.operation, required this.onTap, required this.onDelete});

  final Operation operation;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isOutcome = operation.dbAccCode.startsWith('7');
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 38,
                decoration: BoxDecoration(
                  color: isOutcome ? const Color(0xFFB3261E) : const Color(0xFF1B7A4A),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      operation.description.isEmpty ? 'بدون شرح' : operation.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppWidgets.bodyStyle(size: 13),
                    ),
                    Text(
                      '${JalaliDate.fromDb(operation.date).toDisplay()} • ${operation.time}',
                      style: AppWidgets.captionStyle(size: 10.5),
                    ),
                  ],
                ),
              ),
              Text(
                numberMask(operation.price),
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: isOutcome ? const Color(0xFFB3261E) : const Color(0xFF1B7A4A),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.textSecondary),
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
