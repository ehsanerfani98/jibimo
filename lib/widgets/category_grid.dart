import 'package:flutter/material.dart';

import '../../core/category_colors.dart';
import '../../core/models.dart';
import 'app_widgets.dart';
import 'category_icon_badge.dart';

/// جدول آیکن‌های دسته‌بندی — معادل DynamicGridView + AdapterDynamicSquare
/// پشتیبانی از حالت ویرایش (کلیک طولانی) و جابه‌جایی با کشیدن
class CategoryGrid extends StatefulWidget {
  const CategoryGrid({
    super.key,
    required this.items,
    required this.onTap,
    required this.onEdit,
    required this.onReorder,
    this.crossAxisCount = 3,
    this.emptyLabel,
    this.allowEdit = true,
  });

  final List<Account> items;
  final void Function(Account account) onTap;
  final void Function(Account account) onEdit;
  final Future<void> Function(List<Account> ordered) onReorder;
  final int crossAxisCount;
  final String? emptyLabel;
  final bool allowEdit;

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  List<Account> _items = [];
  bool _editMode = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _items = List<Account>.from(widget.items);
  }

  @override
  void didUpdateWidget(covariant CategoryGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _items = List<Account>.from(widget.items);
      _dirty = false;
    }
    if (!widget.allowEdit && _editMode) {
      _editMode = false;
      _dirty = false;
    }
  }

  void _enterEdit() {
    if (!widget.allowEdit) return;
    setState(() => _editMode = true);
  }

  void _cancel() {
    setState(() {
      _editMode = false;
      _dirty = false;
      _items = List<Account>.from(widget.items);
    });
  }

  Future<void> _save() async {
    await widget.onReorder(_items);
    if (!mounted) return;
    setState(() {
      _editMode = false;
      _dirty = false;
    });
  }

  void _swap(int from, int to) {
    if (from == to) return;
    setState(() {
      final moved = _items.removeAt(from);
      _items.insert(to > from ? to - 1 : to, moved);
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      return AppWidgets.emptyState(
        message: widget.emptyLabel ?? 'دسته‌ای تعریف نشده است',
        action: ElevatedButton(
          onPressed: () => widget.onEdit(Account(code: '', title: '')),
          child: const Text('افزودن دسته'),
        ),
      );
    }
    return Stack(
      children: [
        GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.crossAxisCount,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.90,
          ),
          itemCount: _items.length + 1,
          itemBuilder: (context, index) {
            if (index == _items.length) {
              return _AddTile(
                highlight: _editMode,
                onTap: () => widget.onEdit(Account(code: '', title: '')),
              );
            }
            final item = _items[index];
            final tile = _buildTile(context, item, index);
            if (!_editMode) {
              return GestureDetector(
                onTap: () => widget.onTap(item),
                onLongPress: widget.allowEdit ? _enterEdit : null,
                child: tile,
              );
            }
            return DragTarget<Account>(
              onWillAcceptWithDetails: (details) => details.data.code != item.code,
              onAcceptWithDetails: (details) {
                final fromIndex = _items.indexWhere((a) => a.code == details.data.code);
                if (fromIndex >= 0) _swap(fromIndex, index);
              },
              builder: (context, _, __) => LongPressDraggable<Account>(
                data: item,
                feedback: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 104,
                    height: 114,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.primary, width: 1.6),
                      boxShadow: AppWidgets.softShadow(),
                    ),
                    child: _CategoryTile(account: item, dragging: true),
                  ),
                ),
                childWhenDragging: Opacity(opacity: 0.35, child: tile),
                child: GestureDetector(
                  onTap: () => widget.onEdit(item),
                  child: tile,
                ),
              ),
            );
          },
        ),
        if (_editMode)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancel,
                      child: const Text('بستن'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _dirty ? _save : null,
                      child: Text(_dirty ? 'ذخیره ترتیب' : 'برای ویرایش روی دسته بزنید'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTile(BuildContext context, Account item, int index) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _editMode ? AppColors.primary : AppColors.border,
          width: _editMode ? 1.6 : 1,
        ),
        boxShadow: AppWidgets.softShadow(),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: _CategoryTile(account: item),
          ),
          if (_editMode)
            const Positioned(
              top: 5,
              left: 5,
              child: Icon(Icons.drag_indicator, size: 17, color: AppColors.primary),
            ),
          if (_editMode)
            Positioned(
              top: 5,
              right: 5,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.edit_outlined, size: 14, color: AppColors.primary),
              ),
            ),
          if (!item.visible)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'مخفی',
                    style: TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.account, this.dragging = false});

  final Account account;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    final badgeColor = resolveCategoryColor(account);
    return SizedBox.expand(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CategoryIconBadge(
              image: account.image,
              color: badgeColor,
              size: dragging ? 46 : 50,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              width: double.infinity,
              child: Center(
                child: Text(
                  account.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppWidgets.bodyStyle(size: dragging ? 11.5 : 12).copyWith(
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap, this.highlight = false});

  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.lightGreen.withOpacity(highlight ? 1 : 0.6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlight ? AppColors.primary : AppColors.border,
            width: highlight ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.add_circle_outline, size: 30, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            const SizedBox(
              height: 34,
              width: double.infinity,
              child: Center(
                child: Text(
                  'جدید',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazir',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
