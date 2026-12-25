import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/support_links.dart';
import '../../providers/app_state.dart';
import '../../screens/accounts/cash_accounts_screen.dart';
import '../../screens/accounts/persons_screen.dart';
import '../../screens/entry/transfer_screen.dart';
import '../../screens/help/help_screen.dart';
import '../../screens/messages/bank_messages_screen.dart';
import '../../screens/messages/bill_messages_screen.dart';
import '../../screens/reports/charts_screen.dart';
import '../../screens/reports/cash_flow_screen.dart';
import '../../screens/settings/backup_screen.dart';
import '../../screens/settings/icon_settings_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/settings/subscription_screen.dart';
import 'app_widgets.dart';

/// منوی کناری — معادل activity_main_drawer.xml نسخه اندروید
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return NavigationDrawer(
      backgroundColor: Colors.white,
      onDestinationSelected: (_) {},
      children: [
        Container(
          width: double.infinity,
          color: AppColors.titleBack,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 16,
            bottom: 18,
            left: 20,
            right: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'جیبیمو',
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 22,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'واحد پول: ${state.monetaryUnitTitle}',
                style: const TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 12,
                  color: Color(0xFFCFE0D9),
                ),
              ),
            ],
          ),
        ),
        _Section(
          icon: Icons.sms_outlined,
          title: 'پیامک‌ها',
          children: [
            _Item(
              label: 'پیامک‌های بانکی',
              badge: state.unmanagedBankMessages,
              onTap: () => _open(context, const BankMessagesScreen()),
            ),
            _Item(
              label: 'پیامک‌های قبوض',
              badge: state.unmanagedBillMessages,
              onTap: () => _open(context, const BillMessagesScreen()),
            ),
            _Item(
              label: 'تنظیم الگوی پیامک قبض',
              onTap: () => _open(context, const SmsPatternScreen()),
            ),
          ],
        ),
        _Section(
          icon: Icons.bar_chart_outlined,
          title: 'گزارشات',
          children: [
            _Item(
              label: 'نمودار آماری',
              onTap: () => _open(context, const ChartsScreen()),
            ),
            _Item(
              label: 'نمودار مقایسه‌ای',
              onTap: () => _open(context, const ComparativeScreen()),
            ),
            _Item(
              label: 'نمودار مقایسه هزینه/درآمد',
              onTap: () => _open(context, const ComparativeScreen(showIncomeOutcome: true)),
            ),
            _Item(
              label: 'گزارش گردش پول',
              onTap: () => _open(context, const CashFlowScreen()),
            ),
            _Item(
              label: 'دفتر روزنامه',
              onTap: () => _open(context, const JournalScreen()),
            ),
            _Item(
              label: 'بدهکاران و بستانکاران',
              onTap: () => _open(context, const DebtorsScreen()),
            ),
          ],
        ),
        _Section(
          icon: Icons.settings_outlined,
          title: 'تنظیمات',
          children: [
            _Item(
              label: 'تنظیمات',
              onTap: () => _open(context, const SettingsScreen()),
            ),
            _Item(
              label: 'شخصی‌سازی آیکن‌ها',
              onTap: () => _open(context, const IconSettingsScreen()),
            ),
            _Item(
              label: 'اشتراک ویژه',
              onTap: () => _open(context, const SubscriptionScreen()),
            ),
          ],
        ),
        _Section(
          icon: Icons.more_horiz,
          title: 'سایر امکانات',
          children: [
            _Item(
              label: 'جستجوی اطلاعات',
              onTap: () => _open(context, const SearchScreen()),
            ),
            _Item(
              label: 'حساب‌های نقدی',
              onTap: () => _open(context, const CashAccountsScreen()),
            ),
            _Item(
              label: 'حساب‌های بانکی',
              onTap: () => _open(context, const BankAccountsScreen()),
            ),
            _Item(
              label: 'اشخاص',
              onTap: () => _open(context, const PersonsScreen()),
            ),
            _Item(
              label: 'جیب به جیب',
              onTap: () => _open(context, const TransferScreen()),
            ),
            _Item(
              label: 'ذخیره و بازیابی',
              onTap: () => _open(context, const BackupScreen()),
            ),
            _Item(
              label: 'راهنما',
              onTap: () => _open(context, const HelpScreen()),
            ),
            _Item(
              label: 'درباره ما',
              onTap: () => _open(context, const AboutScreen()),
            ),
          ],
        ),
        _Section(
          icon: Icons.support_agent,
          title: 'پشتیبانی',
          children: [
            _Item(
              label: 'پشتیبانی تلگرام',
              icon: Icons.telegram,
              onTap: () => _openSupport(context),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openSupport(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.pop(context);
    final ok = await openTelegramSupport();
    if (!ok) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('باز کردن لینک پشتیبانی ممکن نشد')),
      );
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(title, style: AppWidgets.titleStyle(size: 14.5)),
      childrenPadding: const EdgeInsets.only(bottom: 6),
      shape: Border.all(color: Colors.transparent),
      collapsedShape: Border.all(color: Colors.transparent),
      children: children,
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.label, this.onTap, this.badge = 0, this.icon});

  final String label;
  final VoidCallback? onTap;
  final int badge;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(right: 64, left: 16),
      leading: icon == null ? null : Icon(icon, size: 18, color: AppColors.textSecondary),
      title: Text(label, style: AppWidgets.bodyStyle(size: 13.5)),
      trailing: badge > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFB3261E),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11)),
            )
          : null,
      onTap: onTap,
    );
  }
}

/// کلاس کمکی برای نمایش آیتم‌های فهرست درآمد/هزینه در «حساب کتاب»
class AccountTypeChip extends StatelessWidget {
  const AccountTypeChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazir',
            fontSize: 13,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// نمایش گروه حساب به صورت متن
class GroupBadge extends StatelessWidget {
  const GroupBadge({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final title = AccCodes.titles[code] ?? AccGroups.titles[int.tryParse(code)] ?? '';
    if (title.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(title, style: AppWidgets.captionStyle(size: 10, color: AppColors.primary)),
    );
  }
}
