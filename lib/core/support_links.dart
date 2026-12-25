import 'package:flutter/services.dart';

/// لینک پشتیبانی تلگرام
const String kTelegramSupportUrl = 'https://t.me/jibimoappsupport';

const MethodChannel _channel = MethodChannel('jibimo.shetabito.ir/sms');

/// باز کردن لینک پشتیبانی تلگرام در تلگرام یا مرورگر گوشی
Future<bool> openTelegramSupport() async {
  try {
    return await _channel.invokeMethod<bool>(
          'openUrl',
          {'url': kTelegramSupportUrl},
        ) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
