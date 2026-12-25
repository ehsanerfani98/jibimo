import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/support_links.dart';
import '../../providers/app_state.dart';
import '../../services/sms_inbox_service.dart';
import '../../services/subscription_service.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/input_widgets.dart';
import '../../widgets/terms_dialog.dart';
import 'backup_screen.dart';
import 'lock_helpers.dart';
import 'subscription_screen.dart';

/// تنظیمات برنامه — معادل SystemSettingActivity
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings settings;
  late final TextEditingController _specialBankCtrl;
  late final TextEditingController _specialNumbersCtrl;
  late final TextEditingController _specialBillCtrl;

  @override
  void initState() {
    super.initState();
    settings = context.read<AppState>().settings;
    _specialBankCtrl = TextEditingController(text: settings.specialBankAccountNo);
    _specialNumbersCtrl = TextEditingController(text: settings.specialNumbers);
    _specialBillCtrl = TextEditingController(text: settings.specialBillNumber);
  }

  @override
  void dispose() {
    _specialBankCtrl.dispose();
    _specialNumbersCtrl.dispose();
    _specialBillCtrl.dispose();
    super.dispose();
  }

  /// ثبت خودکار پیامک‌ها بخشی از اشتراک ویژه است؛ بدون اشتراک فعال،
  /// با پذیرش کاربر باز می‌شود تا طرح‌های اشتراک را ببیند.
  Future<bool> _requireSubscriptionForSms(BuildContext context) async {
    if (context.read<SubscriptionService>().isActive) return true;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('اشتراک ویژه لازم است', style: AppWidgets.titleStyle(size: 15)),
        content: Text(
          'ثبت خودکار پیامک‌های بانکی و قبوض بخشی از اشتراک ویژه جیبیمو است. '
          'با اولین اشتراک، دوره آزمایشی رایگان یک‌ماهه بازار نیز فعال می‌شود. '
          'ثبت دستی عملیات‌ها بدون اشتراک هم به‌طور کامل در دسترس است.',
          style: AppWidgets.captionStyle(size: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('بعداً'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('مشاهده طرح‌ها'),
          ),
        ],
      ),
    );
    if (go == true && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
      );
    }
    return false;
  }

  Future<void> _save() async {
    settings.specialBankAccountNo = _specialBankCtrl.text.trim();
    settings.specialNumbers = _specialNumbersCtrl.text.trim();
    settings.specialBillNumber = _specialBillCtrl.text.trim();
    await context.read<AppState>().updateSettings(settings);
    await SmsInboxService.setMonitoring(settings.readBankSms || settings.readBillSms);
    if (mounted) AppWidgets.snackBar(context, 'تنظیمات ذخیره شد');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final subActive = context.watch<SubscriptionService>().isActive;
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          AppWidgets.sectionHeader('عمومی'),
          _DropdownField<MonetaryUnit>(
            label: 'واحد پول',
            value: state.monetaryUnit,
            items: MonetaryUnit.values,
            labelOf: (u) => u.title,
            onChanged: (v) {
              setState(() => settings.monetaryUnit = v.index);
              _save();
            },
          ),
          const SizedBox(height: 8),
          _DropdownField<String>(
            label: 'هزینه پیش‌فرض',
            value: settings.defaultOutcomeAccCode,
            items: state.outcomeCategories.map((a) => a.code).toList(),
            labelOf: (c) => state.accountTitle(c),
            onChanged: (v) {
              setState(() => settings.defaultOutcomeAccCode = v);
              _save();
            },
          ),
          const SizedBox(height: 8),
          _DropdownField<String>(
            label: 'درآمد پیش‌فرض',
            value: settings.defaultIncomeAccCode,
            items: state.incomeCategories.map((a) => a.code).toList(),
            labelOf: (c) => state.accountTitle(c),
            onChanged: (v) {
              setState(() => settings.defaultIncomeAccCode = v);
              _save();
            },
          ),
          const SizedBox(height: 8),
          _DropdownField<String>(
            label: 'حساب نقدی پیش‌فرض',
            value: settings.defaultCashAccDetail,
            items: state.cashAccounts.map((d) => d.detailCode).toList(),
            labelOf: (c) =>
                state.cashAccounts
                    .where((d) => d.detailCode == c)
                    .map((d) => d.title)
                    .firstOrNull ??
                c,
            onChanged: (v) {
              setState(() => settings.defaultCashAccDetail = v);
              _save();
            },
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('پیامک‌ها'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('خواندن پیامک‌های بانکی'),
            subtitle: Text(
              subActive
                  ? 'پیامک‌های واریز/برداشت بانکی را در پس‌زمینه بررسی و برای ثبت تراکنش پاپ‌آپ نمایش می‌دهد'
                  : 'قابلیت ویژه — نیاز به اشتراک فعال دارد',
            ),
            value: settings.readBankSms,
            onChanged: (v) async {
              if (v && !await _requireSubscriptionForSms(context)) return;
              if (v) await SmsInboxService.requestPermission();
              setState(() => settings.readBankSms = v);
              await _save();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('خواندن پیامک‌های قبوض'),
            subtitle: Text(
              subActive
                  ? 'پیامک‌های قبض را در پس‌زمینه بررسی و برای ثبت هزینه پاپ‌آپ نمایش می‌دهد'
                  : 'قابلیت ویژه — نیاز به اشتراک فعال دارد',
            ),
            value: settings.readBillSms,
            onChanged: (v) async {
              if (v && !await _requireSubscriptionForSms(context)) return;
              if (v) await SmsInboxService.requestPermission();
              setState(() => settings.readBillSms = v);
              await _save();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('عدم خواندن پیامک حاوی رمز'),
            subtitle: const Text('پیامک‌های رمز پویا/کد تأیید نادیده گرفته می‌شوند'),
            value: settings.checkSmsPasswordKey,
            onChanged: (v) {
              setState(() => settings.checkSmsPasswordKey = v);
              _save();
            },
          ),
          TextField(
            controller: _specialBankCtrl,
            decoration: const InputDecoration(
              labelText: 'شماره حساب‌های ویژه (جدا با ویرگول)',
              helperText: 'پیامک این شماره حساب/کارت خوانده نمی‌شود',
              isDense: true,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _specialNumbersCtrl,
            decoration: const InputDecoration(
              labelText: 'شماره فرستنده‌های ویژه (جدا با ویرگول)',
              helperText: 'پیامک این شماره‌ها بدون توجه به نام بانک پردازش می‌شود',
              isDense: true,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _specialBillCtrl,
            decoration: const InputDecoration(
              labelText: 'شناسه قبض‌های نادیده‌شده (جدا با ویرگول)',
              isDense: true,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('ذخیره فیلترهای پیامک'),
            ),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('اعلان‌ها'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('نمایش اعلان پیامک'),
            value: settings.showNotification,
            onChanged: (v) {
              setState(() => settings.showNotification = v);
              _save();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('صدای اعلان'),
            value: settings.soundNotification,
            onChanged: (v) {
              setState(() => settings.soundNotification = v);
              _save();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('نمایش مانده تا تاریخ در گردش حساب‌ها'),
            value: settings.useRemainUntilDate,
            onChanged: (v) {
              setState(() => settings.useRemainUntilDate = v);
              _save();
            },
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('امنیت'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline, color: AppColors.primary),
            title: Text(settings.enablePassword ? 'تغییر رمز ورود' : 'فعال‌سازی رمز ورود'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _setPassword(context),
          ),
          if (settings.enablePassword)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_open_outlined, color: Color(0xFFB3261E)),
              title: const Text('غیرفعال‌سازی رمز ورود'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _disablePassword(context),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ورود با اثر انگشت'),
            subtitle: const Text('در دستگاه‌های دارای حسگر اثر انگشت'),
            value: settings.useFingerprint,
            onChanged: (v) async {
              if (v) {
                final ok = await LockHelpers.authenticate(context, 'فعال‌سازی ورود با اثر انگشت');
                if (!ok) return;
              }
              setState(() => settings.useFingerprint = v);
              _save();
            },
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('داده‌ها'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cleaning_services_outlined, color: Color(0xFFB3261E)),
            title: const Text('حذف عملیات قبل از یک تاریخ'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _deleteBefore(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_forever_outlined, color: Color(0xFFB3261E)),
            title: const Text('حذف همه تراکنش‌ها'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _deleteAll(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.settings_backup_restore, color: AppColors.primary),
            title: const Text('ذخیره و بازیابی اطلاعات'),
            subtitle: Text(settings.lastBackupDate.isEmpty
                ? 'هنوز پشتیبان تهیه نشده'
                : 'آخرین پشتیبان: ${JalaliDate.fromDb(settings.lastBackupDate).toDisplay()}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupScreen()),
            ),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('اشتراک'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.primary),
            title: const Text('اشتراک ویژه برنامه'),
            subtitle: const Text('خرید و مدیریت اشتراک از طریق برنامه بازار'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
            ),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('درباره'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
            title: const Text('قوانین و حریم خصوصی'),
            subtitle: const Text('مشاهده متن قوانین و شرایط استفاده از برنامه'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showTermsDialog(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.telegram, color: AppColors.primary),
            title: const Text('پشتیبانی تلگرام'),
            subtitle: const Text(kTelegramSupportUrl),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final ok = await openTelegramSupport();
              if (!ok && context.mounted) {
                AppWidgets.snackBar(context, 'باز کردن لینک پشتیبانی ممکن نشد');
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline, color: AppColors.primary),
            title: const Text('درباره ما'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/about'),
          ),
        ],
      ),
    );
  }

  Future<void> _setPassword(BuildContext context) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(settings.enablePassword ? 'رمز جدید' : 'تعیین رمز ورود'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'این رمز در شروع برنامه پرسیده می‌شود. در صورت فراموشی، دسترسی به داده‌ها از طریق برنامه ممکن نیست.',
              style: AppWidgets.captionStyle(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(labelText: 'رمز (۴ تا ۶ رقم)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    final value = controller.text.trim();
    controller.dispose();
    if (ok != true) return;
    if (value.length < 4) {
      if (context.mounted) AppWidgets.snackBar(context, 'رمز باید حداقل ۴ رقم باشد');
      return;
    }
    setState(() {
      settings.passwordHash = LockHelpers.hash(value);
      settings.enablePassword = true;
    });
    await _save();
  }

  Future<void> _disablePassword(BuildContext context) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'غیرفعال‌سازی رمز ورود',
      message: 'قفل برنامه غیرفعال شود؟',
      danger: true,
      confirmLabel: 'غیرفعال کن',
    );
    if (!ok) return;
    setState(() {
      settings.enablePassword = false;
      settings.passwordHash = '';
      settings.useFingerprint = false;
    });
    await _save();
  }

  Future<void> _deleteBefore(BuildContext context) async {
    final picked = await JalaliDatePicker.show(context, initial: todayJalali());
    if (picked == null || !context.mounted) return;
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف عملیات',
      message: 'تمام تراکنش‌های قبل از ${picked.toDisplay()} حذف شوند؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !context.mounted) return;
    await context.read<AppState>().deleteOperationsBefore(picked.toDb());
    if (context.mounted) AppWidgets.snackBar(context, 'عملیات‌های قبل از تاریخ حذف شد');
  }

  Future<void> _deleteAll(BuildContext context) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف همه تراکنش‌ها',
      message: 'تمام تراکنش‌ها حذف می‌شوند و قابل بازیابی نیستند. ادامه می‌دهید؟',
      danger: true,
      confirmLabel: 'حذف همه',
    );
    if (!ok || !context.mounted) return;
    await context.read<AppState>().deleteAllOperations();
    if (context.mounted) AppWidgets.snackBar(context, 'همه تراکنش‌ها حذف شد');
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      value: items.contains(value) ? value : (items.isNotEmpty ? items.first : null),
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final item in items)
          DropdownMenuItem(
            value: item,
            child: Text(labelOf(item), style: AppWidgets.bodyStyle(size: 13)),
          ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
