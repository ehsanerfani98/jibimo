import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_colors.dart';
import '../../core/models.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/category_icon_badge.dart';

/// شخصی‌سازی آیکن‌ها — معادل IconSettingActivity (نمایش/مخفی کردن دسته‌ها)
class IconSettingsScreen extends StatefulWidget {
  const IconSettingsScreen({super.key});

  @override
  State<IconSettingsScreen> createState() => _IconSettingsScreenState();
}

class _IconSettingsScreenState extends State<IconSettingsScreen> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('شخصی‌سازی آیکن‌ها')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'برای فعال یا غیرفعال کردن، روی آیکن‌ها کلیک کنید. دسته‌های غیرفعال در صفحه اصلی نمایش داده نمی‌شوند اما داده‌های آن‌ها حذف نمی‌شود.',
              style: AppWidgets.captionStyle(size: 11.5, color: AppColors.primary),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('نمایش آیکن‌ها بدون امکان جابه‌جایی'),
            subtitle: const Text('حالت ویرایش ترتیب غیرفعال می‌شود'),
            value: state.settings.showStaticIcons,
            onChanged: (v) async {
              final s = state.settings..showStaticIcons = v;
              await state.updateSettings(s);
            },
          ),
          const SizedBox(height: 8),
          AppWidgets.sectionHeader('هزینه‌ها'),
          _buildGrid(state.allOutcomeCategories),
          const SizedBox(height: 12),
          AppWidgets.sectionHeader('درآمدها'),
          _buildGrid(state.allIncomeCategories),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Account> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.86,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => _IconChip(
        account: items[i],
        onTap: busy ? null : () => _toggle(items[i]),
      ),
    );
  }

  Future<void> _toggle(Account a) async {
    if (busy) return;
    setState(() => busy = true);
    final state = context.read<AppState>();
    await state.setCategoryVisibility(a.code, !a.visible);
    if (mounted) setState(() => busy = false);
  }
}

class _IconChip extends StatelessWidget {
  const _IconChip({required this.account, required this.onTap});

  final Account account;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: account.visible ? 1 : 0.35,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: account.visible ? AppColors.border : AppColors.textSecondary,
              width: account.visible ? 1 : 1.4,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CategoryIconBadge(
                image: account.image,
                color: resolveCategoryColor(account),
                size: 40,
                elevated: account.visible,
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 28,
                width: double.infinity,
                child: Center(
                  child: Text(
                    account.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppWidgets.captionStyle(size: 10.5).copyWith(height: 1.25),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
