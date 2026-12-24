import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_colors.dart';
import '../../core/constants.dart';
import '../../core/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/category_icon_badge.dart';

/// افزودن/ویرایش دسته — معادل AddCategoryActivity
class CategoryEditScreen extends StatefulWidget {
  const CategoryEditScreen({super.key, this.account, this.presetGroup});

  final Account? account;
  final int? presetGroup;

  @override
  State<CategoryEditScreen> createState() => _CategoryEditScreenState();
}

class _CategoryEditScreenState extends State<CategoryEditScreen> {
  late TextEditingController title;
  late TextEditingController explanation;
  late int group;
  late String icon;
  late Color selectedColor;
  late bool visible;
  late int sort;
  String? code;
  String? error;

  /// آیکن‌های موجود در assets/icons
  static const List<String> icons = [
    'food', 'vegetables', 'butcher', 'traffic', 'cosmetics', 'home', 'education',
    'bills', 'clothes', 'drugs', 'car', 'kitchen_utensils', 'fun', 'restaurant',
    'travel', 'internet', 'wallet', 'giftbox', 'card_payment', 'assets', 'repairs',
    'hand_payment', 'charity', 'bank_interest', 'other_expenses', 'party',
    'savings_box', 'money_bag', 'hand_money', 'cash', 'subsidy', 'bank_profit',
    'house_rent', 'house_sale', 'money_bags', 'loan', 'add_category', 'add_person',
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.account;
    title = TextEditingController(text: a?.title ?? '');
    explanation = TextEditingController(text: a?.explanation ?? '');
    group = a?.groupCode.isNotEmpty == true
        ? int.tryParse(a!.groupCode) ?? widget.presetGroup ?? AccGroups.outcomes
        : widget.presetGroup ?? AccGroups.outcomes;
    icon = a?.image ?? (group == AccGroups.incomes ? 'money_bag' : 'other_expenses');
    selectedColor = a != null
        ? resolveCategoryColor(a)
        : (group == AccGroups.incomes
            ? const Color(0xFF186D55)
            : kCategoryColorPalette.first);
    visible = a?.visible ?? true;
    sort = a?.sort ?? 0;
    code = a?.code;
  }

  @override
  void dispose() {
    title.dispose();
    explanation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (title.text.trim().isEmpty) {
      setState(() => error = 'عنوان دسته وارد نشده است');
      return;
    }
    final state = context.read<AppState>();
    final accCode = code ?? await state.nextCategoryCode(group);
    await state.upsertCategory(Account(
      code: accCode,
      title: title.text.trim(),
      accountType: 2,
      color: colorToHex(selectedColor),
      image: icon,
      explanation: explanation.text.trim(),
      visible: visible,
      sort: sort,
    ));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final state = context.read<AppState>();
    if (code == null) {
      Navigator.pop(context);
      return;
    }
    final ops = await state.db.operations(accCode: code, limit: 1);
    if (!mounted) return;
    if (ops.isNotEmpty) {
      AppWidgets.snackBar(context, 'این دسته دارای تراکنش است و قابل حذف نیست');
      return;
    }
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف دسته',
      message: 'این دسته حذف شود؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok) return;
    await state.deleteCategory(code!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.account != null;
    final previewTitle = title.text.trim().isEmpty ? 'پیش‌نمایش دسته' : title.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'ویرایش دسته' : 'دسته جدید'),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFFFCDD2)),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.lightRed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                error!,
                style: AppWidgets.bodyStyle(size: 12, color: const Color(0xFFB3261E)),
              ),
            ),
          // پیش‌نمایش زنده آیکن و رنگ انتخاب‌شده
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selectedColor.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                CategoryIconBadge(
                  image: icon,
                  color: selectedColor,
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(previewTitle, style: AppWidgets.titleStyle(size: 15)),
                      const SizedBox(height: 2),
                      Text(
                        group == AccGroups.incomes ? 'دسته درآمد' : 'دسته هزینه',
                        style: AppWidgets.captionStyle(size: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          TextField(
            controller: title,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'عنوان دسته'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: group,
            decoration: const InputDecoration(labelText: 'نوع دسته'),
            items: const [
              DropdownMenuItem(value: AccGroups.outcomes, child: Text('هزینه')),
              DropdownMenuItem(value: AccGroups.incomes, child: Text('درآمد')),
            ],
            onChanged: isEditing ? null : (v) => setState(() => group = v ?? AccGroups.outcomes),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: explanation,
            decoration: const InputDecoration(
              labelText: 'توضیح (راهنمای دسته)',
              alignLabelWithHint: true,
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('نمایش در منوی اصلی'),
            value: visible,
            onChanged: (v) => setState(() => visible = v),
          ),
          const SizedBox(height: 8),
          AppWidgets.sectionHeader('رنگ آیکن'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final c in kCategoryColorPalette)
                  GestureDetector(
                    key: ValueKey('color_${colorToHex(c)}'),
                    onTap: () => setState(() => selectedColor = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selectedColor.value == c.value
                              ? Colors.black87
                              : Colors.white,
                          width: selectedColor.value == c.value ? 2.5 : 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: c.withOpacity(0.32),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: selectedColor.value == c.value
                          ? const Icon(Icons.check, color: Colors.white, size: 20)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppWidgets.sectionHeader('آیکن'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 64,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemCount: icons.length,
              itemBuilder: (context, i) {
                final selected = icon == icons[i];
                return InkWell(
                  onTap: () => setState(() => icon = icons[i]),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? selectedColor : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: CategoryIconBadge(
                      image: icons[i],
                      color: selected ? selectedColor : const Color(0xFF78909C),
                      size: 46,
                      elevated: selected,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _save,
            child: Text(isEditing ? 'ذخیره تغییرات' : 'افزودن دسته'),
          ),
        ],
      ),
    );
  }
}
