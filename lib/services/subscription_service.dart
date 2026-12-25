import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/subscription_config.dart';

/// سرویس اشتراک ویژه برنامه — پرداخت درون‌برنامه‌ای بازار با flutter_poolakey
class SubscriptionService extends ChangeNotifier {
  SubscriptionService._();

  static final SubscriptionService instance = SubscriptionService._();

  static const _prefsKeyPlan = 'jibimo_subscription_plan';
  static const _prefsKeyUntil = 'jibimo_subscription_until';
  static const _prefsKeyTrialStart = 'jibimo_trial_start';

  bool _connected = false;
  bool _connecting = false;
  bool _initialized = false;
  bool _busy = false;
  int _connectionAttempt = 0;
  String? _error;
  String? _plan;
  DateTime? _until;
  int _trialStartMs = 0;
  bool _trialUsed = false;
  List<SkuDetails> _skus = const [];
  List<PurchaseInfo> _subscriptions = const [];

  bool get connected => _connected;
  bool get connecting => _connecting;
  bool get busy => _busy;
  String? get error => _error;
  String? get plan => _plan;
  DateTime? get until => _until;
  List<SkuDetails> get skus => _skus;
  List<PurchaseInfo> get subscriptions => _subscriptions;

  bool get isActive => _until != null && _until!.isAfter(DateTime.now());

  bool get isAvailable => !kIsWeb && Platform.isAndroid;

  /// آیا دوره رایگان یک‌ماهه هنوز برای این دستگاه استفاده نشده است؟
  bool get canUseTrial => !_trialUsed;

  /// راه‌اندازی اولیه: خواندن وضعیت ذخیره‌شده و اتصال به بازار
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadCache();
    if (!isAvailable) {
      _error = 'خرید اشتراک فقط در نسخه اندروید و از طریق برنامه بازار ممکن است';
      notifyListeners();
      return;
    }
    await _connect();
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _plan = prefs.getString(_prefsKeyPlan);
      final ms = prefs.getInt(_prefsKeyUntil) ?? 0;
      _until = ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
      _trialStartMs = prefs.getInt(_prefsKeyTrialStart) ?? 0;
      _trialUsed = _trialStartMs > 0;
      notifyListeners();
    } catch (_) {
      // کش محلی در دسترس نیست؛ ادامه بدون خطا
    }
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_plan == null || _plan!.isEmpty) {
        await prefs.remove(_prefsKeyPlan);
        await prefs.remove(_prefsKeyUntil);
      } else {
        await prefs.setString(_prefsKeyPlan, _plan!);
        await prefs.setInt(_prefsKeyUntil, _until?.millisecondsSinceEpoch ?? 0);
      }
    } catch (_) {
      // ذخیره کش ناموفق بود
    }
  }

  Future<void> _connect() async {
    if (!isAvailable) return;
    final attempt = ++_connectionAttempt;
    _connecting = true;
    _error = null;
    notifyListeners();
    try {
      await FlutterPoolakey.connect(
        SubscriptionConfig.rsaPublicKey,
        onSucceed: () {
          if (attempt != _connectionAttempt) return;
          _connected = true;
          _connecting = false;
          _error = null;
          notifyListeners();
          refresh();
        },
        onFailed: () {
          if (attempt != _connectionAttempt) return;
          _connected = false;
          _connecting = false;
          _error = 'اتصال به بازار برقرار نشد';
          notifyListeners();
        },
        onDisconnected: () {
          if (attempt != _connectionAttempt) return;
          _connected = false;
          _connecting = false;
          notifyListeners();
          _connect();
        },
      );
      // اگر بازار پاسخ نداد، وضعیت اتصال را ناموفق اعلام کن
      Future<void>.delayed(const Duration(seconds: 6), () {
        if (attempt == _connectionAttempt && _connecting) {
          _connecting = false;
          _error ??=
              'ارتباط با بازار برقرار نشد. مطمئن شوید برنامه بازار نصب و وارد حساب شده‌اید.';
          notifyListeners();
        }
      });
    } on PlatformException catch (e) {
      if (attempt != _connectionAttempt) return;
      _connected = false;
      _connecting = false;
      _error = _messageFor(e);
      notifyListeners();
    } catch (_) {
      if (attempt != _connectionAttempt) return;
      _connected = false;
      _connecting = false;
      _error = 'اتصال به بازار برقرار نشد';
      notifyListeners();
    }
  }

  /// دریافت جزییات محصولات اشتراکی و اشتراک‌های فعال کاربر از بازار
  Future<void> refresh() async {
    if (!isAvailable) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final skus = await FlutterPoolakey.getSubscriptionSkuDetails(SubscriptionConfig.skus);
      final subs = await FlutterPoolakey.getAllSubscribedProducts();
      _skus = skus;
      _subscriptions = subs;
      _applySubscriptions(subs);
      await _saveCache();
    } on PlatformException catch (e) {
      _error = _messageFor(e);
    } catch (_) {
      _error = 'دریافت اطلاعات اشتراک از بازار انجام نشد';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// شروع خرید اشتراک با شناسه محصول
  Future<bool> subscribe(String sku) async {
    if (!isAvailable) {
      _error = 'خرید اشتراک فقط از طریق برنامه بازار در اندروید ممکن است';
      notifyListeners();
      return false;
    }
    if (!_connected) {
      await _connect();
      for (var i = 0; i < 30 && !_connected && _connecting; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await FlutterPoolakey.subscribe(sku, payload: 'jibimo-subscription');
      _busy = false;
      await refresh();
      return isActive;
    } on PlatformException catch (e) {
      _busy = false;
      _error = _messageFor(e);
      notifyListeners();
      return false;
    } catch (_) {
      _busy = false;
      _error = 'پرداخت انجام نشد. دوباره تلاش کنید.';
      notifyListeners();
      return false;
    }
  }

  /// فعال‌سازی دوره رایگان یک‌ماهه — یک‌بار برای هر دستگاه، بدون پرداخت
  Future<bool> activateTrial() async {
    if (_trialUsed) return false;
    final now = DateTime.now();
    _trialStartMs = now.millisecondsSinceEpoch;
    _trialUsed = true;
    _plan = SubscriptionConfig.trialSku;
    _until = now.add(
      SubscriptionConfig.durations[SubscriptionConfig.trialSku] ?? const Duration(days: 30),
    );
    _error = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKeyTrialStart, _trialStartMs);
    } catch (_) {
      // ذخیره ناموفق بود؛ اعتبار تا پایان همین اجرا معتبر می‌ماند
    }
    await _saveCache();
    notifyListeners();
    return true;
  }

  /// بازیابی اشتراک‌های خریداری‌شده از حساب بازار کاربر
  Future<void> restore() async {
    if (!_connected) await _connect();
    await refresh();
  }

  Future<void> disconnect() async {
    if (!isAvailable) return;
    try {
      await FlutterPoolakey.disconnect();
    } catch (_) {
      // نادیده گرفتن خطای قطع اتصال
    }
    _connected = false;
    notifyListeners();
  }

  void _applySubscriptions(List<PurchaseInfo> subs) {
    final active = subs.where((s) => s.purchaseState == PurchaseState.PURCHASED).toList();
    DateTime? bestUntil;
    String? bestPlan;
    for (final s in active) {
      final purchased = s.purchaseTime > 0
          ? DateTime.fromMillisecondsSinceEpoch(s.purchaseTime)
          : DateTime.now();
      final duration =
          SubscriptionConfig.durations[s.productId] ?? const Duration(days: 30);
      final end = purchased.add(duration);
      if (bestUntil == null || end.isAfter(bestUntil)) {
        bestUntil = end;
        bestPlan = s.productId;
      }
    }
    // دوره رایگان درون‌برنامه‌ای — اگر فعال است و از اشتراک پرداختی طولانی‌تر، لحاظ می‌شود
    if (_trialStartMs > 0) {
      final trialEnd = DateTime.fromMillisecondsSinceEpoch(_trialStartMs).add(
        SubscriptionConfig.durations[SubscriptionConfig.trialSku] ?? const Duration(days: 30),
      );
      if (trialEnd.isAfter(DateTime.now()) &&
          (bestUntil == null || trialEnd.isAfter(bestUntil))) {
        bestUntil = trialEnd;
        bestPlan = SubscriptionConfig.trialSku;
      }
    }
    _plan = bestPlan;
    _until = bestUntil;
  }

  String _messageFor(PlatformException e) {
    final raw = '${e.code} ${e.message ?? ''}'.toLowerCase();
    if (raw.contains('cancel')) return 'پرداخت لغو شد';
    if (raw.contains('login') || raw.contains('account')) {
      return 'ابتدا وارد حساب کاربری بازار خود شوید';
    }
    if (raw.contains('install') || raw.contains('bazaar')) {
      return 'برنامه بازار روی دستگاه نصب نیست یا در دسترس نیست';
    }
    final msg = e.message;
    if (msg != null && msg.trim().isNotEmpty) return msg;
    return 'خطا در ارتباط با بازار (${e.code})';
  }
}
