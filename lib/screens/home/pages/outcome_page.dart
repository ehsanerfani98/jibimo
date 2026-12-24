import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../providers/app_state.dart';
import '../../accounts/category_edit_screen.dart';
import '../../entry/category_screen.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/category_grid.dart';

/// تب هزینه‌ها — معادل OneFragment
class OutcomePage extends StatelessWidget {
  const OutcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.outcomeCategories;
    final allowEdit = !state.settings.showStaticIcons;
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              const Icon(Icons.touch_app_outlined, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  allowEdit
                      ? 'برای ثبت هزینه روی دسته بزنید؛ با نگه داشتن، دسته‌ها را ویرایش یا جابه‌جا کنید'
                      : 'برای ثبت هزینه روی دسته مورد نظر بزنید',
                  style: AppWidgets.captionStyle(size: 11),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: CategoryGrid(
            items: items,
            allowEdit: allowEdit,
            emptyLabel: 'هیچ دسته هزینه‌ای تعریف نشده است',
            onTap: (account) => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CategoryScreen(account: account)),
            ),
            onEdit: (account) async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryEditScreen(
                    account: account.code.isEmpty ? null : account,
                    presetGroup: AccGroups.outcomes,
                  ),
                ),
              );
              if (context.mounted) context.read<AppState>().refresh();
            },
            onReorder: (ordered) => context.read<AppState>().saveCategoryOrder(ordered),
          ),
        ),
      ],
    );
  }
}
