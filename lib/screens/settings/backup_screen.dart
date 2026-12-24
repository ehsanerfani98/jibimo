import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/jalali.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../entry/detail_turnover_screen.dart';

/// ذخیره و بازیابی اطلاعات — معادل بخش backup/restore منوی اصلی
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool busy = false;
  String? lastBackupPath;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('ذخیره و بازیابی')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'تمام اطلاعات صرفاً روی دستگاه شما ذخیره می‌شود و هیچ داده‌ای به سرور فرستاده نمی‌شود. مسئولیت نگهداری اطلاعات با شماست.',
                    style: AppWidgets.captionStyle(size: 11.5, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('پشتیبان‌گیری'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.save_alt, color: AppColors.primary),
            title: const Text('تهیه فایل پشتیبان (JSON)'),
            subtitle: Text(
              state.settings.lastBackupDate.isEmpty
                  ? 'هنوز پشتیبانی تهیه نشده است'
                  : 'آخرین پشتیبان: ${JalaliDate.fromDb(state.settings.lastBackupDate).toDisplay()}',
              style: AppWidgets.captionStyle(size: 11),
            ),
            trailing: busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.chevron_right),
            onTap: busy ? null : () => _createBackup(context),
          ),
          if (lastBackupPath != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                'فایل ذخیره شد در:\n$lastBackupPath',
                style: AppWidgets.captionStyle(size: 10.5),
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.table_view_outlined, color: AppColors.primary),
            title: const Text('خروجی اکسل (CSV)'),
            subtitle: const Text('فایل قابل باز شدن در اکسل — شامل تاریخ، شرح، مبلغ و طرفین'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _exportCsv(context),
          ),
          const SizedBox(height: 12),
          AppWidgets.sectionHeader('بازیابی'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.restore_from_trash, color: AppColors.primary),
            title: const Text('بازیابی از فایل پشتیبان'),
            subtitle: const Text('داده‌های فعلی با داده‌های فایل جایگزین می‌شود'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _restore(context),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('پاک‌سازی'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_sweep_outlined, color: Color(0xFFB3261E)),
            title: const Text('حذف همه تراکنش‌ها'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _deleteAll(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.clear_all, color: Color(0xFFB3261E)),
            title: const Text('حذف پیامک‌های بانکی و قبوض'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _deleteMessages(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
            title: const Text('بازنشانی داده‌های پیش‌فرض'),
            subtitle: const Text('دسته‌ها و حساب‌های پیش‌فرض در صورت حذف، دوباره ساخته می‌شوند'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _reseed(context),
          ),
          const SizedBox(height: 18),
          AppWidgets.sectionHeader('نمایش'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
            title: const Text('همه تراکنش‌ها'),
            subtitle: const Text('نمایش فهرست کامل تراکنش‌ها'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const OperationsListScreen(
                  title: 'همه تراکنش‌ها',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createBackup(BuildContext context) async {
    setState(() => busy = true);
    try {
      final state = context.read<AppState>();
      final file = await state.createBackup();
      if (!mounted) return;
      setState(() => lastBackupPath = file.path);
      final share = await AppWidgets.confirm(
        context,
        title: 'پشتیبان تهیه شد',
        message: 'فایل پشتیبان ساخته شد. آیا می‌خواهید آن را به اشتراک بگذارید؟',
        confirmLabel: 'اشتراک‌گذاری',
      );
      if (share && mounted) {
        await Share.shareXFiles([XFile(file.path)], text: 'پشتیبان پولامو');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _exportCsv(BuildContext context) async {
    setState(() => busy = true);
    try {
      final state = context.read<AppState>();
      final file = await state.exportCsv();
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], text: 'گزارش تراکنش‌های پولامو');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _restore(BuildContext context) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null || picked.files.isEmpty || picked.files.single.path == null) return;
    if (!context.mounted) return;
    final ok = await AppWidgets.confirm(
      context,
      title: 'بازیابی پشتیبان',
      message: 'تمام داده‌های فعلی با داده‌های فایل پشتیبان جایگزین می‌شوند. ادامه می‌دهید؟',
      confirmLabel: 'بازیابی',
    );
    if (!ok || !context.mounted) return;
    setState(() => busy = true);
    try {
      final state = context.read<AppState>();
      final file = File(picked.files.single.path!);
      final count = await state.restoreBackup(file);
      if (!context.mounted) return;
      AppWidgets.snackBar(context, 'بازیابی انجام شد: $count ردیف');
    } catch (_) {
      if (!context.mounted) return;
      AppWidgets.snackBar(context, 'فایل انتخاب شده معتبر نیست');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف همه تراکنش‌ها',
      message: 'این عملیات قابل برگشت نیست. ادامه می‌دهید؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !context.mounted) return;
    await context.read<AppState>().deleteAllOperations();
    if (context.mounted) AppWidgets.snackBar(context, 'همه تراکنش‌ها حذف شد');
  }

  Future<void> _deleteMessages(BuildContext context) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'حذف پیامک‌ها',
      message: 'همه پیامک‌های ذخیره‌شده حذف شوند؟',
      danger: true,
      confirmLabel: 'حذف',
    );
    if (!ok || !context.mounted) return;
    final state = context.read<AppState>();
    await state.clearBankMessages();
    await state.clearBillMessages();
    if (context.mounted) AppWidgets.snackBar(context, 'پیامک‌ها حذف شدند');
  }

  Future<void> _reseed(BuildContext context) async {
    final ok = await AppWidgets.confirm(
      context,
      title: 'بازنشانی داده‌های پیش‌فرض',
      message: 'دسته‌ها و حساب‌های پیش‌فرض در صورت نبود، دوباره ساخته می‌شوند.',
      confirmLabel: 'بازنشانی',
    );
    if (!ok || !context.mounted) return;
    final state = context.read<AppState>();
    await state.db.reseed();
    await state.refresh();
    if (context.mounted) AppWidgets.snackBar(context, 'داده‌های پیش‌فرض بازنشانی شد');
  }
}
