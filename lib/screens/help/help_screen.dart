import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../core/support_links.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../entry/detail_turnover_screen.dart';

/// درباره ما — معادل AboutUsActivity
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درباره ما')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              children: [
                Icon(Icons.account_balance_wallet, color: Colors.white, size: 44),
                SizedBox(height: 10),
                Text(
                  'جیبیمو',
                  style: TextStyle(
                    fontFamily: 'Vazir',
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'مدیریت دخل و خرج روزانه',
                  style: TextStyle(fontFamily: 'Vazir', fontSize: 12, color: Color(0xFFCFE0D9)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'این محصول به منظور مدیریت دخل و خرج منزل و اشخاص تهیه شده و کار با آن بسیار آسان است. '
            'پاسخ به دو سؤال «چقدر درآمد داشتم؟» و «چطور خرجشون کردم؟» هدف اصلی برنامه است.',
            style: TextStyle(fontFamily: 'Vazir', fontSize: 13.5, height: 1.9),
          ),
          const SizedBox(height: 14),
          const Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.language, color: AppColors.primary),
                  title: Text('وب‌سایت'),
                  subtitle: Text('www.tadbir.biz'),
                ),
                ListTile(
                  leading: Icon(Icons.email_outlined, color: AppColors.primary),
                  title: Text('ایمیل'),
                  subtitle: Text('tadbir.biz@gmail.com'),
                ),
                ListTile(
                  leading: Icon(Icons.phone_outlined, color: AppColors.primary),
                  title: Text('تلفن'),
                  subtitle: Text('۰۵۱-۳۶۰۱۹۲۵۱-۵'),
                ),
                ListTile(
                  leading: Icon(Icons.location_on_outlined, color: AppColors.primary),
                  title: Text('آدرس'),
                  subtitle:
                      Text('بلوار وکیل‌آباد - خیابان جلال آل احمد - ابتدای جلال ۱۱ - پلاک ۹۷'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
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
          ),
          const SizedBox(height: 14),
          const Text(
            'نسخه بازنویسی‌شده با Flutter — بازسازی مهندسی معکوس از نسخه اندروید (build 490)',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Vazir', fontSize: 10.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// راهنمای برنامه — معادل UserManualActivity
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const tips = <_Tip>[
      _Tip(Icons.touch_app_outlined, 'ثبت عملیات',
          'روی هر آیکن هزینه یا درآمد در صفحه اصلی بزنید تا فرم ثبت باز شود. مبلغ، تاریخ و طرف حساب را مشخص کنید و ذخیره کنید.'),
      _Tip(Icons.drag_indicator, 'تغییر ترتیب و ویرایش دسته‌ها',
          'آیکن مورد نظر را نگه دارید تا حالت ویرایش فعال شود؛ با کشیدن ترتیب آن را عوض کنید یا برای ویرایش روی دسته بزنید.'),
      _Tip(Icons.paste, 'پیوست تصویر',
          'در فرم ثبت تراکنش می‌توانید تصویر رسید را پیوست کنید. تصاویر در حافظه دستگاه ذخیره می‌شوند.'),
      _Tip(Icons.calculate_outlined, 'ماشین‌حساب',
          'در فیلد مبلغ، دکمه ۰۰۰ سه صفر اضافه می‌کند و می‌توانید با +، −، × و ÷ محاسبه کنید.'),
      _Tip(Icons.sms_outlined, 'پیامک‌های بانکی',
          'از منوی «پیامک‌های بانکی» می‌توانید پیامک‌های ده روز گذشته را بخوانید و با یک ضربه به تراکنش تبدیل کنید.'),
      _Tip(Icons.receipt_long_outlined, 'قبوض',
          'پیامک‌های قبض شناسه قبض/پرداخت را تشخیص می‌دهند و به عنوان هزینه در دسته «قبوض» ثبت می‌شوند.'),
      _Tip(Icons.search, 'جستجو',
          'از منوی «جستجوی اطلاعات» می‌توانید تراکنش‌ها را بر اساس شرح، مبلغ یا بازه تاریخ پیدا و ویرایش کنید.'),
      _Tip(Icons.backup_outlined, 'پشتیبان‌گیری',
          'از «ذخیره و بازیابی» فایل پشتیبان تهیه کنید. پیشنهاد می‌شود حداقل ماهی یک بار پشتیبان بگیرید.'),
      _Tip(Icons.lock_outline, 'قفل برنامه',
          'در تنظیمات می‌توانید رمز ورود یا اثر انگشت را فعال کنید تا دیگران به اطلاعات شما دسترسی نداشته باشند.'),
      _Tip(Icons.star_outline, 'حمایت',
          'اگر برنامه را مفید می‌دانید، با معرفی آن به دیگران و ارسال نظرات خود به بهتر شدن آن کمک کنید.'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('راهنما')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final tip in tips)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(tip.icon, color: AppColors.primary),
                title: Text(tip.title, style: AppWidgets.bodyStyle(size: 14)),
                subtitle: Text(tip.body, style: AppWidgets.captionStyle(size: 11.5)),
                isThreeLine: true,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            'تاریخ امروز: ${todayJalaliString()}',
            textAlign: TextAlign.center,
            style: AppWidgets.captionStyle(size: 11),
          ),
        ],
      ),
    );
  }
}

class _Tip {
  const _Tip(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;
}

/// جستجوی اطلاعات — معادل SearchOperationsActivity
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  List<Operation> results = [];
  bool searched = false;
  bool loading = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    setState(() => loading = true);
    final db = context.read<AppState>().db;
    final list = await db.operations(searchText: controller.text, limit: 200);
    if (!mounted) return;
    setState(() {
      results = list;
      searched = true;
      loading = false;
    });
  }

  Future<void> _openResult(Operation o) async {
    final state = context.read<AppState>();
    final account = state.accountByCode(
      o.dbAccCode.startsWith('7')
          ? o.dbAccCode
          : o.crAccCode.startsWith('6')
              ? o.crAccCode
              : '',
    );
    if (account != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoryScreenForEdit(account: account, operation: o)),
      );
      await _search();
      return;
    }
    final del = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(o.description.isEmpty ? 'جزئیات تراکنش' : o.description),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تاریخ: ${JalaliDate.fromDb(o.date).toDisplay()} — ${o.time}'),
            const SizedBox(height: 4),
            Text('مبلغ: ${numberMask(o.price)}'),
            const SizedBox(height: 4),
            Text('بدهکار: ${o.dbAccTitle}${o.dbDetailTitle == null ? '' : ' / ${o.dbDetailTitle}'}'),
            const SizedBox(height: 4),
            Text('بستانکار: ${o.crAccTitle}${o.crDetailTitle == null ? '' : ' / ${o.crDetailTitle}'}'),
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
      await state.deleteOperation(o.id);
      await _search();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('جستجوی اطلاعات')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'شرح یا مبلغ تراکنش…',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : !searched
                    ? AppWidgets.emptyState(
                        message: 'عبارت مورد نظر را وارد کنید و جستجو را بزنید',
                        icon: Icons.search,
                      )
                    : results.isEmpty
                        ? AppWidgets.emptyState(message: 'نتیجه‌ای پیدا نشد', icon: Icons.search_off)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                            itemCount: results.length,
                            itemBuilder: (context, i) {
                              final o = results[i];
                              final outcome = o.dbAccCode.startsWith('7');
                              return Card(
                                margin: const EdgeInsets.only(bottom: 6),
                                child: ListTile(
                                  onTap: () => _openResult(o),
                                  leading: Icon(
                                    outcome ? Icons.trending_down : Icons.trending_up,
                                    color: outcome
                                        ? const Color(0xFFB3261E)
                                        : const Color(0xFF1B7A4A),
                                  ),
                                  title: Text(
                                    o.description.isEmpty ? 'بدون شرح' : o.description,
                                    style: AppWidgets.bodyStyle(size: 13.5),
                                  ),
                                  subtitle: Text(
                                    '${JalaliDate.fromDb(o.date).toDisplay()} • ${o.dbAccTitle} / ${o.crAccTitle}',
                                    style: AppWidgets.captionStyle(size: 10.5),
                                  ),
                                  trailing: Text(
                                    numberMask(o.price),
                                    style: AppWidgets.bodyStyle(size: 13),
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
