import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_terms.dart';
import '../core/constants.dart';
import '../providers/app_state.dart';
import '../services/subscription_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/first_run_dialog.dart';
import '../widgets/terms_dialog.dart';

/// صفحه شروع — پذیرش قوانین، مقداردهی پایگاه داده و هدایت به قفل یا خانه
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      final state = context.read<AppState>();
      // بررسی وضعیت اشتراک کاربر با هر بار باز شدن برنامه (الزام مستندات بازار:
      // «با هر بار باز شدن برنامه باید اطلاعات اشتراک او دریافت شود»)
      final subscription = context.read<SubscriptionService>();
      await state.init();
      // خواندن کش اشتراک حداکثر ۳ ثانیه؛ شروع برنامه نباید منتظر بازار بماند
      await subscription.init().timeout(const Duration(seconds: 3), onTimeout: () {});
      if (!mounted) return;
      // الزام کافه‌بازار: پذیرش قوانین و حریم خصوصی باید پیش از ورود به
      // برنامه و هرگونه دسترسی به داده‌های حساس، با اقدام صریح کاربر
      // (فشردن دکمه) گرفته شود.
      final accepted = await AppTerms.acceptedVersion();
      if (!mounted) return;
      if (accepted < AppTerms.currentVersion) {
        final ok = await _requireConsent();
        if (!ok || !mounted) return;
        await AppTerms.accept();
        if (!mounted) return;
      }
      // پاپ‌آپ تنظیمات اولیه (انتخاب واحد پول و اجازه خواندن پیامک) در اولین ورود
      final setupDone = await FirstRunDialog.isDone();
      if (!mounted) return;
      if (!setupDone && state.monetaryUnit == MonetaryUnit.notSet) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const FirstRunDialog(),
        );
        if (!mounted) return;
      }
      // همه امکانات برنامه فقط با اشتراک فعال (آزمایشی یا پرداختی) در دسترس است
      if (!subscription.isActive) {
        Navigator.of(context).pushReplacementNamed('/paywall');
        return;
      }
      final locked = state.isLocked;
      Navigator.of(context).pushReplacementNamed(locked ? '/lock' : '/home');
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  /// نمایش پاپ‌آپ پذیرش قوانین تا زمان پذیرش یا خروج کاربر از برنامه
  ///
  /// دکمه بازگشت به‌عنوان پذیرش در نظر گرفته نمی‌شود (الزام بازار).
  Future<bool> _requireConsent() async {
    while (true) {
      final ok = await showTermsDialog(context, consent: true);
      if (!mounted) return false;
      if (ok) return true;
      final exit = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope<bool>(
          canPop: false,
          child: AlertDialog(
            title: Text('عدم پذیرش قوانین', style: AppWidgets.titleStyle(size: 15)),
            content: Text(
              'برای استفاده از جیبیمو باید با قوانین و حریم خصوصی موافقت کنید. '
              'در صورت عدم پذیرش، برنامه بسته می‌شود.',
              style: AppWidgets.captionStyle(size: 12),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('مشاهده دوباره قوانین'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('خروج از برنامه'),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return false;
      if (exit == true) {
        await SystemNavigator.pop();
        return false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.titleBack,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 84,
                height: 84,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'جیبیمو',
              style: TextStyle(
                fontFamily: 'Vazir',
                fontSize: 28,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 26),
            if (error == null)
              const CircularProgressIndicator(color: Colors.white70, strokeWidth: 2)
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'خطا در راه‌اندازی: $error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Vazir', color: Color(0xFFFFCDD2), fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
