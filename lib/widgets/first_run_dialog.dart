import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../providers/app_state.dart';
import '../services/sms_inbox_service.dart';
import 'app_widgets.dart';

/// پاپ‌آپ تنظیمات اولیه در اولین ورود کاربر
///
/// کاربر واحد پولی خود را انتخاب می‌کند، تیک خواندن پیامک‌های بانکی و قبوض
/// را می‌زند و سپس مجوز پیامک از گوشی گرفته می‌شود.
class FirstRunDialog extends StatefulWidget {
  const FirstRunDialog({super.key});

  static const String _prefsKey = 'jibimo_first_run_done';

  /// آیا کاربر قبلاً تنظیمات اولیه را کامل کرده است؟
  static Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefsKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, true);
    } catch (_) {
      // ذخیره ناموفق بود؛ دفعه بعد دوباره نمایش داده می‌شود
    }
  }

  @override
  State<FirstRunDialog> createState() => _FirstRunDialogState();
}

class _FirstRunDialogState extends State<FirstRunDialog> {
  static const List<MonetaryUnit> _units = [
    MonetaryUnit.rial,
    MonetaryUnit.toman,
    MonetaryUnit.dollar,
    MonetaryUnit.euro,
  ];

  MonetaryUnit? _selected;
  bool _smsChecked = false;
  bool _saving = false;

  bool get _canSubmit => _selected != null && _smsChecked && !_saving;

  Future<void> _submit() async {
    final unit = _selected;
    if (unit == null || !_smsChecked || _saving) return;
    setState(() => _saving = true);
    final state = context.read<AppState>();
    state.settings
      ..monetaryUnit = unit.index
      ..readBankSms = true
      ..readBillSms = true;
    await state.updateSettings(state.settings);
    // پس از تیک کاربر، مجوز خواندن پیامک از گوشی گرفته می‌شود
    await SmsInboxService.requestPermission();
    await SmsInboxService.setMonitoring(true);
    await FirstRunDialog.markDone();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text('تنظیمات اولیه', style: AppWidgets.titleStyle(size: 16)),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'واحد پولی خود را انتخاب کنید:',
                style: AppWidgets.bodyStyle(size: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final unit in _units)
                    ChoiceChip(
                      label: Text(unit.title),
                      selected: _selected == unit,
                      onSelected: (_) => setState(() => _selected = unit),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF0B36A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Color(0xFFB26A00),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'توجه : واحد پیامک های بانکی ریال می باشد',
                        style: AppWidgets.captionStyle(
                          size: 12,
                          color: const Color(0xFF8A5300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _smsChecked,
                onChanged: (v) => setState(() => _smsChecked = v ?? false),
                title: Text(
                  'خواندن پیامک‌های بانکی و قبوض',
                  style: AppWidgets.bodyStyle(size: 13),
                ),
                subtitle: Text(
                  'با فعال‌سازی، اجازه دسترسی به پیامک‌ها از گوشی شما گرفته می‌شود',
                  style: AppWidgets.captionStyle(size: 11),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: _canSubmit ? _submit : null,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('تایید و ادامه'),
          ),
        ],
      ),
    );
  }
}
