import 'dart:async';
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

  bool _connected = false;
  bool _connecting = false;
  Future<void>? _initFuture;
  bool _busy = false;
  int _connectionAttempt = 0;
  String? _error;
  String? _plan;
  DateTime? _until;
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

  /// راه‌اندازی اولیه: خواندن وضعیت ذخیره‌شده و اتصال به بازار
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    await _loadCache();
    if (!isAvailable) {
      _error = 'خرید اشتراک فقط در نسخه اندروید و از طریق برنامه بازار ممکن است';
      notifyListeners();
      return;
    }
    // اتصال به بازار نباید مسیر شروع برنامه را متوقف کند؛ در پس‌زمینه انجام می‌شود
    unawaited(_connect());
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _plan = prefs.getString(_prefsKeyPlan);
      final ms = prefs.getInt(_prefsKeyUntil) ?? 0;
      _until = ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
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
    // اگر بازار پاسخ نداد، وضعیت اتصال را ناموفق اعلام کن
    Timer(const Duration(seconds: 8), () {
      if (attempt == _connectionAttempt && _connecting && !_connected) {
        _connecting = false;
        _error ??=
            'ارتباط با بازار برقرار نشد. مطمئن شوید برنامه بازار نصب و وارد حساب شده‌اید.';
        notifyListeners();
      }
    });
    // نکته مهم: متد connect این کتابخانه در سمت اندروید نتیجه را برنمی‌گرداند،
    // بنابراین هرگز نباید روی Future آن await کرد؛ نتیجه از طریق کالبک‌ها می‌آید.
    try {
      FlutterPoolakey.connect(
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
      ).catchError((Object e) {
        if (attempt != _connectionAttempt) return;
        _connected = false;
        _connecting = false;
        _error = e is PlatformException
            ? _messageFor(e)
            : 'اتصال به بازار برقرار نشد';
        notifyListeners();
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

  /// تلاش دوباره برای اتصال به بازار
  Future<void> reconnect() async {
    await _connect();
    if (_connected) await refresh();
  }

  /// دریافت جزییات محصولات اشتراکی و اشتراک‌های فعال کاربر از بازار
  Future<void> refresh() async {
    if (!isAvailable) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final skus = await FlutterPoolakey.getSubscriptionSkuDetails(SubscriptionConfig.skus)
          .timeout(const Duration(seconds: 15));
      final subs = await FlutterPoolakey.getAllSubscribedProducts()
          .timeout(const Duration(seconds: 15));
      _skus = skus;
      _subscriptions = subs;
      _applySubscriptions(subs);
      await _saveCache();
    } on PlatformException catch (e) {
      _error = _messageFor(e);
    } on TimeoutException {
      _error = 'پاسخی از بازار دریافت نشد. دوباره تلاش کنید.';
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
      for (var i = 0; i < 90 && !_connected && _connecting; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    if (!_connected) {
      _error ??=
          'ارتباط با بازار برقرار نشد. مطمئن شوید برنامه بازار نصب و وارد حساب شده‌اید.';
      notifyListeners();
      return false;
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

  /// بازیابی اشتراک‌های خریداری‌شده از حساب بازار کاربر
  Future<void> restore() async {
    if (!_connected) await _connect();
    await refresh();
  }

  Future<void> disconnect() async {
    if (!isAvailable) return;
    try {
      await FlutterPoolakey.disconnect().timeout(const Duration(seconds: 5));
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
      // برای هر شناسه ناشناخته، مدت دوره آزمایشی (۱ ماه) لحاظ می‌شود.
      final duration = SubscriptionConfig.durations[s.productId] ??
          SubscriptionConfig.trialDuration;
      final end = purchased.add(duration);
      if (bestUntil == null || end.isAfter(bestUntil)) {
        bestUntil = end;
        bestPlan = s.productId;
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
