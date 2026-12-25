import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/category_colors.dart';
import '../../core/constants.dart';
import '../../providers/app_state.dart';
import '../../services/sms_monitor.dart';
import '../../services/subscription_service.dart';
import '../../screens/entry/account_party_picker.dart';
import '../../screens/entry/category_screen.dart';
import '../../screens/entry/transfer_screen.dart';
import '../../screens/messages/bank_messages_screen.dart';
import '../../screens/search_screen.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/category_icon_badge.dart';
import 'pages/income_page.dart';
import 'pages/ledger_page.dart';
import 'pages/outcome_page.dart';
import 'pages/reports_page.dart';

/// صفحه اصلی — معادل Main2Activity با چهار تب
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        SmsMonitor.instance.start(context.read<AppState>());
        await _maybeShowWelcome();
      }
    });
  }

  /// راهنمای یک‌باره: همه امکانات با اشتراک فعال در دسترس هستند
  Future<void> _maybeShowWelcome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('jibimo_welcome_shown') == true) return;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope<void>(
          canPop: false,
          child: AlertDialog(
            title: Text('به جیبیمو خوش آمدید', style: AppWidgets.titleStyle(size: 16)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'همه امکانات جیبیمو با اشتراک فعال (آزمایشی یا پرداختی) در '
                  'دسترس است.',
                  style: AppWidgets.bodyStyle(size: 12.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'کاربران جدید می‌توانند از طریق برنامه بازار، اشتراک آزمایشی '
                  'یک‌ماهه را فعال کنند. طرح‌های اشتراک در منوی کناری (اشتراک '
                  'ویژه) و بخش تنظیمات در دسترس هستند.',
                  style: AppWidgets.bodyStyle(size: 12.5),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('متوجه شدم'),
              ),
            ],
          ),
        ),
      );
      await prefs.setBool('jibimo_welcome_shown', true);
    } catch (_) {
      // نمایش راهنما نباید روند عادی برنامه را متوقف کند
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SmsMonitor.instance.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // اگر اشتراک در طول استفاده تمام شده باشد، ورود به صفحه اشتراک
      if (!SubscriptionService.instance.isActive) {
        SmsMonitor.instance.stop();
        Navigator.of(context).pushNamedAndRemoveUntil('/paywall', (_) => false);
        return;
      }
      SmsMonitor.instance.checkPending();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state.unmanagedBankMessages + state.unmanagedBillMessages;

    return DefaultTabController(
      length: 4,
      initialIndex: 0,
      child: Scaffold(
        drawer: const AppDrawer(),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 12,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.titleBack, AppColors.belowTitle],
              ),
            ),
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'جیبیمو',
                style: TextStyle(fontFamily: 'Vazir', fontSize: 16, color: Colors.white),
              ),
            ],
          ),
          actions: [
            if (messages > 0)
              Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none, color: Colors.white),
                    tooltip: 'پیامک‌های جدید',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BankMessagesScreen()),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Color(0xFFB3261E),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$messages',
                        style: const TextStyle(color: Colors.white, fontSize: 9),
                      ),
                    ),
                  ),
                ],
              ),
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              tooltip: 'جستجو',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
            Builder(
              builder: (btnCtx) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white),
                tooltip: 'منو',
                onPressed: () => Scaffold.of(btnCtx).openDrawer(),
              ),
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Color(0xFFC5DDD4),
            indicatorColor: AppColors.amber,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.label,
            labelStyle: TextStyle(fontFamily: 'Vazir', fontSize: 13.5, fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontFamily: 'Vazir', fontSize: 13, fontWeight: FontWeight.w400),
            tabs: [
              Tab(text: 'هزینه‌ها'),
              Tab(text: 'درآمدها'),
              Tab(text: 'حساب کتاب'),
              Tab(text: 'گزارشات'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            OutcomePage(),
            IncomePage(),
            LedgerPage(),
            ReportsPage(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.primary,
          onPressed: () => _quickAction(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  void _quickAction(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('انتخاب نوع عملیات', style: AppWidgets.titleStyle()),
            ),
            ListTile(
              leading: const Icon(Icons.trending_down, color: Color(0xFFB3261E)),
              title: const Text('ثبت هزینه'),
              onTap: () async {
                Navigator.pop(ctx);
                final account = await CategoryPicker.show(
                  context,
                  group: AccGroups.outcomes,
                );
                if (account != null && context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CategoryScreen(account: account)),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.trending_up, color: Color(0xFF1B7A4A)),
              title: const Text('ثبت درآمد'),
              onTap: () async {
                Navigator.pop(ctx);
                final account = await CategoryPicker.show(
                  context,
                  group: AccGroups.incomes,
                );
                if (account != null && context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => CategoryScreen(account: account)),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz, color: AppColors.button),
              title: const Text('جیب به جیب'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TransferScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_upward, color: Color(0xFFB3261E)),
              title: const Text('پرداخت به شخص'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PayReceiveScreen(isPay: true)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_downward, color: Color(0xFF1B7A4A)),
              title: const Text('دریافت از شخص'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PayReceiveScreen(isPay: false)),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
          ),
        ),
      ),
    );
  }
}

/// آیکن دسته با نام و آیکن — استفاده در صفحات مختلف
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.code, this.size = 36});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final account = state.accountByCode(code);
    final color = account != null ? resolveCategoryColor(account) : AppColors.primary;
    return CategoryIconBadge(
      image: account?.image,
      color: color,
      size: size,
      elevated: false,
    );
  }
}

/// برچسب کد حساب (برای نمایش در فرم‌ها)
class CodeBadge extends StatelessWidget {
  const CodeBadge({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        code,
        style: AppWidgets.captionStyle(size: 10.5, color: AppColors.primary),
      ),
    );
  }
}
