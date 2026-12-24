import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/category_colors.dart';
import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/category_icon_badge.dart';
import '../../widgets/input_widgets.dart';
import '../home/home_screen.dart' show CodeBadge;
import 'account_party_picker.dart';

/// فرم ثبت/ویرایش عملیات — معادل AccountActivity
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.account});

  final Account account;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  double amount = 0;
  late JalaliDate date;
  String time = '';
  String description = '';
  AccountDetail? party;
  String? imagePath;
  bool saving = false;
  String? editingId;
  final _descController = TextEditingController();
  List<Operation> history = [];
  double monthSum = 0;

  bool get isIncome =>
      widget.account.code.startsWith('6') || widget.account.code == SpecialCodes.saleAssets;
  bool get isBuyAssets => widget.account.code == SpecialCodes.buyAssets;
  bool get isSellAssets => widget.account.code == SpecialCodes.saleAssets;

  Color get accent =>
      isIncome ? const Color(0xFF1B7A4A) : const Color(0xFFB3261E);

  @override
  void initState() {
    super.initState();
    date = todayJalali();
    time = nowTimeString();
    _load();
  }

  @override
  void dispose() {
    _descController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    party = await state.db.defaultCashDetail() ??
        (state.cashAccounts.isNotEmpty ? state.cashAccounts.first : null);
    if (party == null && state.bankAccounts.isNotEmpty) party = state.bankAccounts.first;
    await _refreshHistory();
  }

  Future<void> _refreshHistory() async {
    final state = context.read<AppState>();
    final now = todayJalali();
    final monthStart = '${now.year}${_two(now.month)}01';
    final monthEnd = '${now.year}${_two(now.month)}31';
    final journalCode = _journalCode;
    final ops = await state.db.operations(
      accCode: journalCode,
      limit: 200,
    );
    final monthOps = await state.db.operations(
      accCode: journalCode,
      from: monthStart,
      to: monthEnd,
      limit: 200,
    );
    double sum = 0;
    for (final o in monthOps) {
      sum += _signedAmount(o);
    }
    if (!mounted) return;
    setState(() {
      history = ops;
      monthSum = sum;
    });
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  /// کد حساب واقعی این دسته در دفتر روزنامه (خرید/فروش اموال روی حساب اموال ثبت می‌شوند)
  String get _journalCode => isBuyAssets || isSellAssets ? AccCodes.property : widget.account.code;

  /// مبلغ با علامت از دید این دسته
  double _signedAmount(Operation o) {
    if (o.dbAccCode == _journalCode) return o.price;
    if (o.crAccCode == _journalCode) return -o.price;
    return 0;
  }

  Future<void> _save() async {
    if (amount <= 0) {
      AppWidgets.snackBar(context, 'مبلغ وارد نشده است');
      return;
    }
    if (party == null) {
      AppWidgets.snackBar(context, 'لطفا طرف حساب را انتخاب کنید');
      return;
    }
    if (saving) return;
    setState(() => saving = true);

    final state = context.read<AppState>();
    final now = todayJalali();

    String dbCode;
    String dbTitle;
    String? dbDetail;
    String? dbDetailTitle;
    String crCode;
    String crTitle;
    String? crDetail;
    String? crDetailTitle;

    final assetCode = party!.accCode;
    final assetTitle = state.accountTitle(assetCode);
    final detail = party!.detailCode;
    final detailTitle = party!.title;

    if (isBuyAssets) {
      dbCode = AccCodes.property;
      dbTitle = state.accountTitle(AccCodes.property);
      dbDetail = null;
      dbDetailTitle = null;
      crCode = assetCode;
      crTitle = assetTitle;
      crDetail = detail;
      crDetailTitle = detailTitle;
    } else if (isSellAssets) {
      crCode = AccCodes.property;
      crTitle = state.accountTitle(AccCodes.property);
      crDetail = null;
      crDetailTitle = null;
      dbCode = assetCode;
      dbTitle = assetTitle;
      dbDetail = detail;
      dbDetailTitle = detailTitle;
    } else if (isIncome) {
      crCode = widget.account.code;
      crTitle = widget.account.title;
      crDetail = null;
      crDetailTitle = null;
      dbCode = assetCode;
      dbTitle = assetTitle;
      dbDetail = detail;
      dbDetailTitle = detailTitle;
    } else {
      dbCode = widget.account.code;
      dbTitle = widget.account.title;
      dbDetail = null;
      dbDetailTitle = null;
      crCode = assetCode;
      crTitle = assetTitle;
      crDetail = detail;
      crDetailTitle = detailTitle;
    }

    final wasEditing = editingId != null;
    final op = Operation(
      id: editingId ?? state.newOperationId(),
      price: amount,
      date: date.toDb(),
      time: time,
      description: description,
      crAccCode: crCode,
      crAccTitle: crTitle,
      crDetailCode: crDetail,
      crDetailTitle: crDetailTitle,
      dbAccCode: dbCode,
      dbAccTitle: dbTitle,
      dbDetailCode: dbDetail,
      dbDetailTitle: dbDetailTitle,
      monetaryUnit: state.settings.monetaryUnit,
      addedBy: AddedBy.manual,
      addTime: nowTimeString(),
      operationType: isIncome ? OperationType.income : OperationType.outcome,
      imagePath: imagePath,
      tag: '${now.year}',
    );

    await state.saveOperation(op);
    await state.refresh();

    if (!mounted) return;
    setState(() {
      saving = false;
      amount = 0;
      description = '';
      _descController.clear();
      imagePath = null;
      editingId = null;
      date = todayJalali();
      time = nowTimeString();
    });
    AppWidgets.snackBar(
      context,
      wasEditing ? 'تغییرات ذخیره شد' : 'عملیات با موفقیت ثبت شد',
    );
    await _refreshHistory();
  }

  void _edit(Operation op) {
    setState(() {
      editingId = op.id;
      amount = op.price;
      date = JalaliDate.fromDb(op.date);
      time = op.time;
      description = op.description;
      imagePath = op.imagePath;
      _descController.text = op.description;
    });
    _loadPartyFor(op);
    _scrollToTop();
  }

  Future<void> _loadPartyFor(Operation op) async {
    final state = context.read<AppState>();
    final detailCode = isIncome ? op.dbDetailCode : op.crDetailCode;
    if (detailCode == null) return;
    final d = await state.db.accountDetailByCode(detailCode);
    if (mounted && d != null) setState(() => party = d);
  }

  void _scrollToTop() {
    _controller.animateTo(0,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  final _controller = ScrollController();

  Future<void> _delete(Operation op) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف عملیات',
      message: 'آیا این تراکنش حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok) return;
    final state = context.read<AppState>();
    await state.deleteOperation(op.id);
    await _refreshHistory();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (file == null) return;
    final docs = await getApplicationDocumentsDirectory();
    final images = Directory('${docs.path}/images');
    if (!await images.exists()) await images.create(recursive: true);
    final target = '${images.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(file.path).copy(target);
    if (!mounted) return;
    setState(() => imagePath = target);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final title = widget.account.title;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isIncome ? 'درآمد: $title' : 'هزینه: $title'),
            if (widget.account.explanation.isNotEmpty)
              Text(
                widget.account.explanation,
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 10.5,
                  color: AppColors.amber,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'سابقه این دسته',
            onPressed: _scrollToBottom,
          ),
        ],
      ),
      body: ListView(
        controller: _controller,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Row(
            children: [
              CategoryIconBadge(
                image: widget.account.image,
                color: resolveCategoryColor(widget.account),
                size: 52,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppWidgets.titleStyle()),
                    Text(
                      'جمع ${todayJalali().monthName}: ${numberMask(monthSum.abs())} ${state.monetaryUnitTitle}',
                      style: AppWidgets.captionStyle(size: 11.5),
                    ),
                  ],
                ),
              ),
              CodeBadge(code: widget.account.code),
            ],
          ),
          const SizedBox(height: 18),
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
                  label: 'تاریخ',
                  date: date,
                  accent: accent,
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
              labelText: 'شرح',
              hintText: 'مثلاً: خرید هفتگی',
              suffixIcon: Icon(Icons.edit_note, color: accent),
            ),
            textInputAction: TextInputAction.done,
            onChanged: (v) => description = v,
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<String>>(
            future: state.db.descriptionSuggestions(widget.account.code),
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <String>[];
              if (items.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemCount: items.length > 6 ? 6 : items.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, i) => ActionChip(
                    label: Text(items[i],
                        style: AppWidgets.bodyStyle(size: 11.5)),
                    onPressed: () => setState(() {
                      description = items[i];
                      _descController.text = items[i];
                    }),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _PartyRow(
            party: party,
            isIncome: isIncome,
            onTap: () async {
              final picked = await AccountPartyPicker.show(context, selected: party);
              if (picked != null) setState(() => party = picked);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: Text(imagePath == null ? 'پیوست تصویر' : 'تصویر پیوست شد'),
                ),
              ),
              if (imagePath != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFB3261E)),
                  onPressed: () => setState(() => imagePath = null),
                ),
              ],
            ],
          ),
          if (imagePath != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(imagePath!),
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 100,
                  color: AppColors.scaffold,
                  child: const Center(child: Text('تصویر در دسترس نیست')),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(editingId == null ? 'ثبت عملیات' : 'ذخیره تغییرات'),
            style: ElevatedButton.styleFrom(backgroundColor: accent),
          ),
          if (editingId != null)
            TextButton(
              onPressed: () => setState(() {
                editingId = null;
                amount = 0;
                description = '';
                _descController.clear();
                imagePath = null;
              }),
              child: const Text('انصراف از ویرایش'),
            ),
          const SizedBox(height: 26),
          AppWidgets.sectionHeader(
            'سابقه این دسته',
            action: Text(
              '${history.length} تراکنش',
              style: AppWidgets.captionStyle(size: 11.5),
            ),
          ),
          if (history.isEmpty)
            AppWidgets.emptyState(message: 'هنوز تراکنشی در این دسته ثبت نشده است', icon: Icons.receipt_long_outlined)
          else
            ...history.map((o) => _OperationTile(
                  operation: o,
                  amount: _signedAmount(o),
                  onTap: () => _edit(o),
                  onDelete: () => _delete(o),
                )),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    _controller.animateTo(
      _controller.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.date, required this.accent, required this.onTap});

  final String label;
  final JalaliDate date;
  final Color accent;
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
            Text(label, style: AppWidgets.captionStyle(size: 11)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 15, color: accent),
                const SizedBox(width: 6),
                Text(date.toDisplay(), style: AppWidgets.bodyStyle(size: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({required this.party, required this.isIncome, required this.onTap});

  final AccountDetail? party;
  final bool isIncome;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.scaffold,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(isIncome ? Icons.login : Icons.logout, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isIncome ? 'واریز به حساب' : 'پرداخت از حساب',
                    style: AppWidgets.captionStyle(size: 10.5),
                  ),
                  Text(
                    party?.title ?? 'انتخاب حساب…',
                    style: AppWidgets.bodyStyle(size: 14),
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile({
    required this.operation,
    required this.amount,
    required this.onTap,
    required this.onDelete,
  });

  final Operation operation;
  final double amount;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 38,
                decoration: BoxDecoration(
                  color: amount >= 0
                      ? const Color(0xFF1B7A4A)
                      : const Color(0xFFB3261E),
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
                      style: AppWidgets.bodyStyle(size: 13.5),
                    ),
                    Text(
                      '${JalaliDate.fromDb(operation.date).toDisplay()} • ${operation.time}',
                      style: AppWidgets.captionStyle(size: 10.5),
                    ),
                  ],
                ),
              ),
              Text(
                numberMask(amount.abs()),
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: amount >= 0
                      ? const Color(0xFF1B7A4A)
                      : const Color(0xFFB3261E),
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
