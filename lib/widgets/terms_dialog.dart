import 'package:flutter/material.dart';

import '../core/app_terms.dart';
import 'app_widgets.dart';

/// نمایش متن قوانین و شرایط استفاده و حریم خصوصی
///
/// [consent] = true : پاپ‌آپ پذیرش پیش از ورود به برنامه — بستن با دکمه
/// بازگشت یا لمس بیرون کادر ممکن نیست و فقط با پذیرش صریح (دکمه «می‌پذیرم»)
/// یا «نمی‌پذیرم» بسته می‌شود.
///
/// مقدار بازگشتی true فقط زمانی است که کاربر دکمه پذیرش را فشرده باشد.
Future<bool> showTermsDialog(
  BuildContext context, {
  bool consent = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope<bool>(
      canPop: false,
      child: AlertDialog(
        title: Text(AppTerms.title, style: AppWidgets.titleStyle(size: 16)),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SizedBox(
          width: double.maxFinite,
          height: MediaQuery.of(ctx).size.height * 0.62,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 4),
            children: [
              for (final section in AppTerms.sections) ...[
                Text(
                  section.$1,
                  style: AppWidgets.titleStyle(size: 13.5, color: AppColors.primary),
                ),
                const SizedBox(height: 4),
                Text(
                  section.$2,
                  style: AppWidgets.bodyStyle(size: 12),
                ),
                const SizedBox(height: 14),
              ],
              if (consent) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    AppTerms.consentHint,
                    style: AppWidgets.captionStyle(
                      size: 11.5,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (consent)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('نمی‌پذیرم'),
            ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(consent ? 'می‌پذیرم' : 'بستن'),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}
