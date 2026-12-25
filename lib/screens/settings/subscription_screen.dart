import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/jalali.dart';
import '../../core/subscription_config.dart';
import '../../providers/app_state.dart';
import '../../services/sms_monitor.dart';
import '../../services/subscription_service.dart';
import '../../widgets/app_widgets.dart';

/// صفحه اشتراک ویژه — خرید و بازیابی اشتراک از طریق برنامه بازار
///
/// اگر [gate] برابر true باشد، این صفحه به‌عنوان دروازه ورود به برنامه
/// نمایش داده می‌شود و تا فعال شدن اشتراک، کاربر به برنامه راه ندارد.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, this.gate = false});

  final bool gate;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = context.read<SubscriptionService>();
      await service.init();
      if (service.connected) await service.refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<SubscriptionService>();
    final state = context.watch<AppState>();
    if (widget.gate && service.isActive && !_leaving) {
      _leaving = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(
          AppState.instance.isLocked ? '/lock' : '/home',
        );
      });
    }
    final skus = service.skus;
    final plans = skus.isNotEmpty
        ? skus
            .map((s) => (
                  sku: s.sku,
                  title: s.title.isNotEmpty ? s.title : SubscriptionConfig.planTitle(s.sku),
                  description:
                      s.description.isNotEmpty ? s.description : SubscriptionConfig.planDescription(s.sku),
                  price: s.price,
                ))
            .toList()
        : SubscriptionConfig.skus
            .map((sku) => (
                  sku: sku,
                  title: SubscriptionConfig.planTitle(sku),
                  description: SubscriptionConfig.planDescription(sku),
                  price: '',
                ))
            .toList();
    // ترتیب ثابت: ابتدا اشتراک آزمایشی، سپس سه‌ماهه، شش‌ماهه و سالانه
    plans.sort((a, b) => _planOrder(a.sku).compareTo(_planOrder(b.sku)));

    return PopScope(
      canPop: !widget.gate,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('اشتراک ویژه'),
        automaticallyImplyLeading: !widget.gate,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        service.isActive
                            ? Icons.workspace_premium
                            : Icons.lock_outline,
                        color: service.isActive
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.isActive
                                  ? 'اشتراک شما فعال است'
                                  : widget.gate
                                      ? 'برای استفاده از جیبیمو اشتراک لازم است'
                                      : 'اشتراک فعالی ندارید',
                              style: AppWidgets.titleStyle(size: 15),
                            ),
                            if (service.isActive) ...[
                              const SizedBox(height: 4),
                              Text(
                                service.plan == null || service.plan!.isEmpty
                                    ? ''
                                    : SubscriptionConfig.planTitle(service.plan!),
                                style: AppWidgets.captionStyle(size: 12, color: AppColors.primary),
                              ),
                              if (service.until != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'معتبر تا ${JalaliDate.fromDb(_toJalaliDb(service.until!)).toDisplay()}',
                                  style: AppWidgets.captionStyle(size: 11.5),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'هیچ بخشی از برنامه رایگان نیست و همه امکانات فقط با اشتراک فعال '
                    '(آزمایشی یا پرداختی) در دسترس است. پرداخت از طریق برنامه '
                    'کافه‌بازار انجام می‌شود؛ برنامه بازار باید روی دستگاه نصب و '
                    'وارد حساب بازار شما باشد. کاربران جدید می‌توانند از طریق بازار '
                    'اشتراک آزمایشی یک‌ماهه را فعال کنند.',
                    style: AppWidgets.captionStyle(size: 11.5),
                  ),
                ],
              ),
            ),
          ),
          if (service.error != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightRed,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFB3261E), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      service.error!,
                      style: AppWidgets.captionStyle(size: 11.5, color: const Color(0xFFB3261E)),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppWidgets.sectionHeader('طرح‌های اشتراک'),
          if (service.connecting)
            Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text('در حال اتصال به بازار…', style: AppWidgets.captionStyle(size: 11.5)),
              ],
            )
          else if (!service.connected)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: service.busy ? null : () => service.reconnect(),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('تلاش دوباره برای اتصال به بازار'),
              ),
            ),
          const SizedBox(height: 8),
          for (final plan in plans)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.title, style: AppWidgets.bodyStyle(size: 14.5)),
                      if (plan.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(plan.description, style: AppWidgets.captionStyle(size: 11.5)),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              plan.price.isEmpty ? '' : plan.price,
                              style: AppWidgets.titleStyle(color: AppColors.primary, size: 15),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: service.busy || !service.isAvailable
                                ? null
                                : () => _buy(plan.sku, plan.title),
                            child: Text(
                              service.plan == plan.sku && service.isActive
                                  ? 'تمدید اشتراک'
                                  : plan.sku == SubscriptionConfig.trialSku
                                      ? 'فعال‌سازی اشتراک آزمایشی'
                                      : 'خرید اشتراک',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: service.busy || !service.isAvailable
                ? null
                : () => service.restore(),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('بررسی و بازیابی اشتراک‌های خریداری‌شده'),
          ),
          const SizedBox(height: 8),
          if (!service.isAvailable)
            Text(
              'خرید اشتراک فقط در نسخه اندروید و از طریق برنامه بازار در دسترس است.',
              textAlign: TextAlign.center,
              style: AppWidgets.captionStyle(size: 11),
            )
          else
            Text(
              'واحد پول فعلی برنامه: ${state.monetaryUnitTitle}',
              textAlign: TextAlign.center,
              style: AppWidgets.captionStyle(size: 11),
            ),
          if (widget.gate) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => SystemNavigator.pop(),
              child: const Text('خروج از برنامه'),
            ),
          ],
        ],
      ),
      ),
    );
  }

  Future<void> _buy(String sku, String title) async {
    final service = context.read<SubscriptionService>();
    final ok = await service.subscribe(sku);
    if (!mounted) return;
    if (ok) {
      AppWidgets.snackBar(context, 'اشتراک «$title» با موفقیت فعال شد');
      // پس از فعال شدن اشتراک، پایش پیامک‌ها دوباره راه‌اندازی می‌شود
      // تا بدون خروج از برنامه، ثبت خودکار از همین لحظه کار کند.
      await SmsMonitor.instance.start(context.read<AppState>());
    } else if (service.error != null) {
      AppWidgets.snackBar(context, service.error!);
    }
  }

  int _planOrder(String sku) {
    final i = SubscriptionConfig.skus.indexOf(sku);
    return i < 0 ? SubscriptionConfig.skus.length : i;
  }

  String _toJalaliDb(DateTime dt) {
    final j = gregorianToJalali(dt.year, dt.month, dt.day);
    return j.toDb();
  }
}
