import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import '../../widgets/app_widgets.dart';

/// ابزارهای قفل برنامه — معادل FingerprintHandler در نسخه اصلی
class LockHelpers {
  static String hash(String value) {
    final bytes = utf8.encode('poolamo::$value');
    return sha256.convert(bytes).toString();
  }

  static bool verify(String raw, String stored) => hash(raw) == stored;

  /// احراز هویت با اثر انگشت یا قفل امنیتی دستگاه با پیام‌های فارسی و مدیریت خطا
  static Future<bool> authenticate(BuildContext context, String reason) async {
    final auth = LocalAuthentication();
    try {
      final supported = await auth.isDeviceSupported();
      final canCheck = await auth.canCheckBiometrics;
      if (!supported && !canCheck) {
        if (context.mounted) {
          AppWidgets.snackBar(
            context,
            'دستگاه شما از احراز هویت بیومتریک پشتیبانی نمی‌کند',
          );
        }
        return false;
      }

      return await auth.authenticate(
        localizedReason: reason,
        authMessages: const [
          AndroidAuthMessages(
            signInTitle: 'احراز هویت با اثر انگشت',
            biometricHint: 'انگشت خود را روی حسگر قرار دهید',
            biometricNotRecognized: 'اثر انگشت شناسایی نشد، دوباره تلاش کنید',
            biometricSuccess: 'تأیید شد',
            cancelButton: 'انصراف',
            deviceCredentialsRequiredTitle: 'قفل دستگاه تنظیم نشده است',
            deviceCredentialsSetupDescription:
                'ابتدا از تنظیمات گوشی، اثر انگشت یا قفل صفحه را فعال کنید',
            goToSettingsButton: 'تنظیمات',
            goToSettingsDescription:
                'اثر انگشتی روی دستگاه ثبت نشده است. از تنظیمات گوشی آن را اضافه کنید',
          ),
        ],
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (e) {
      if (context.mounted) {
        final msg = switch (e.code) {
          auth_error.notEnrolled =>
            'هیچ اثر انگشتی در تنظیمات گوشی ثبت نشده است',
          auth_error.passcodeNotSet =>
            'ابتدا قفل صفحه یا اثر انگشت گوشی را در تنظیمات فعال کنید',
          auth_error.notAvailable =>
            'حسگر اثر انگشت در حال حاضر در دسترس نیست',
          auth_error.lockedOut =>
            'تلاش‌های ناموفق زیاد بود؛ چند لحظه بعد دوباره امتحان کنید',
          auth_error.permanentlyLockedOut =>
            'حسگر اثر انگشت قفل شده است؛ یک‌بار قفل گوشی را باز کنید',
          _ => 'خطا در فعال‌سازی اثر انگشت (${e.message ?? e.code})',
        };
        AppWidgets.snackBar(context, msg);
      }
      return false;
    } catch (_) {
      if (context.mounted) {
        AppWidgets.snackBar(context, 'احراز هویت با اثر انگشت انجام نشد');
      }
      return false;
    }
  }
}
