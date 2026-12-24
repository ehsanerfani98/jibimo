import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import '../core/constants.dart';
import '../core/jalali.dart';
import '../core/money.dart';
import 'app_widgets.dart';

/// فیلد مبلغ با ماشین‌حساب — معادل edtPrice + Calculator در نسخه اصلی
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint = '۰',
    this.accentColor,
    this.enabled = true,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final String hint;
  final Color? accentColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppWidgets.captionStyle()),
        const SizedBox(height: 6),
        InkWell(
          onTap: enabled ? () => openCalculator(context) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: enabled ? Colors.white : AppColors.scaffold,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accentColor ?? AppColors.border,
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.calculate_outlined, color: accentColor ?? AppColors.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value == 0 ? hint : numberMask(value),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: value == 0 ? 16 : 22,
                      color: value == 0 ? AppColors.textSecondary : AppColors.textPrimary,
                      fontWeight: value == 0 ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> openCalculator(BuildContext context) async {
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => CalculatorSheet(initialValue: value, accentColor: accentColor),
    );
    if (result != null) onChanged(result);
  }
}

/// ماشین‌حساب برنامه — با ارقام فارسی، جداکننده سه‌رقمی زنده، پشتیبانی از اعشار و دکمه سه صفر
class CalculatorSheet extends StatefulWidget {
  const CalculatorSheet({super.key, required this.initialValue, this.accentColor});

  final double initialValue;
  final Color? accentColor;

  @override
  State<CalculatorSheet> createState() => _CalculatorSheetState();
}

class _CalculatorSheetState extends State<CalculatorSheet> {
  String expression = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialValue > 0) {
      expression = amountToText(widget.initialValue);
    }
  }

  Color get accent => widget.accentColor ?? AppColors.primary;

  String get formattedDisplay {
    if (expression.isEmpty) return '۰';
    final out = StringBuffer();
    final numBuf = StringBuffer();

    void flushNum() {
      if (numBuf.isEmpty) return;
      final token = numBuf.toString();
      numBuf.clear();
      if (token.contains('.')) {
        final parts = token.split('.');
        final intPart = parts[0].isEmpty ? '0' : parts[0].seRagham(separator: kPriceSeparator);
        final fracPart = parts.length > 1 ? parts[1] : '';
        out.write('$intPart$kDecimalSeparator$fracPart'.toPersianDigit());
      } else {
        out.write(token.seRagham(separator: kPriceSeparator).toPersianDigit());
      }
    }

    for (final ch in expression.split('')) {
      if ('+-×÷'.contains(ch)) {
        flushNum();
        out.write(' ${ch == '-' ? '−' : ch} ');
      } else {
        numBuf.write(ch);
      }
    }
    flushNum();
    return out.toString();
  }

  void _append(String text) {
    setState(() {
      if (expression == '0' && RegExp(r'\d').hasMatch(text)) {
        expression = text;
      } else if (expression.isEmpty && RegExp(r'[\+\-×÷]').hasMatch(text)) {
        expression = '0$text';
      } else {
        expression += text;
      }
    });
  }

  void _tripleZero() {
    setState(() {
      if (expression.isEmpty || RegExp(r'[\+\-×÷\.]$').hasMatch(expression)) return;
      expression += '000';
    });
  }

  void _decimal() {
    setState(() {
      if (expression.isEmpty || RegExp(r'[\+\-×÷]$').hasMatch(expression)) {
        expression += '0.';
        return;
      }
      final lastToken = expression.split(RegExp(r'[\+\-×÷]')).last;
      if (lastToken.contains('.')) return;
      expression += '.';
    });
  }

  void _backspace() {
    setState(() {
      if (expression.isEmpty) return;
      expression = expression.substring(0, expression.length - 1);
    });
  }

  void _clear() {
    setState(() {
      expression = '';
    });
  }

  double _evaluate() {
    final tokens = <String>[];
    final buffer = StringBuffer();
    for (final ch in expression.split('')) {
      if ('+-×÷'.contains(ch)) {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
        tokens.add(ch);
      } else {
        buffer.write(ch);
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    if (tokens.isEmpty) return 0;

    // تبدیل به مقادیر با اولویت × و ÷
    final numbers = <double>[];
    final ops = <String>[];
    var i = 0;
    var current = double.tryParse(tokens[0]) ?? 0.0;
    i = 1;
    while (i < tokens.length) {
      final op = tokens[i];
      final next = i + 1 < tokens.length ? (double.tryParse(tokens[i + 1]) ?? 0.0) : 0.0;
      if (op == '×') {
        current *= next;
      } else if (op == '÷') {
        current = next == 0 ? 0.0 : current / next;
      } else {
        numbers.add(current);
        ops.add(op);
        current = next;
      }
      i += 2;
    }
    numbers.add(current);

    var result = numbers.isEmpty ? 0.0 : numbers.first.toDouble();
    for (var j = 0; j < ops.length && j + 1 < numbers.length; j++) {
      if (ops[j] == '+') result += numbers[j + 1];
      if (ops[j] == '-') result -= numbers[j + 1];
    }
    return result < 0 ? 0 : result;
  }

  Widget _key(String label, {VoidCallback? onTap, Color? color, Color? textColor, int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: color ?? const Color(0xFFF1F5F3),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazir',
                    fontSize: label.length > 3 ? 15 : 20,
                    fontWeight: label.length > 3 ? FontWeight.w600 : FontWeight.w500,
                    color: textColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 12,
        right: 12,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                formattedDisplay,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _key('۷', onTap: () => _append('7')),
              _key('۸', onTap: () => _append('8')),
              _key('۹', onTap: () => _append('9')),
              _key('÷', onTap: () => _append('÷'), textColor: accent),
            ],
          ),
          Row(
            children: [
              _key('۴', onTap: () => _append('4')),
              _key('۵', onTap: () => _append('5')),
              _key('۶', onTap: () => _append('6')),
              _key('×', onTap: () => _append('×'), textColor: accent),
            ],
          ),
          Row(
            children: [
              _key('۱', onTap: () => _append('1')),
              _key('۲', onTap: () => _append('2')),
              _key('۳', onTap: () => _append('3')),
              _key('−', onTap: () => _append('-'), textColor: accent),
            ],
          ),
          Row(
            children: [
              _key('۰۰۰', onTap: _tripleZero),
              _key('۰', onTap: () => _append('0')),
              _key('٫', onTap: _decimal),
              _key('+', onTap: () => _append('+'), textColor: accent),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _key('پاک کردن', onTap: _clear, color: AppColors.lightRed, textColor: const Color(0xFFB3261E)),
              _key('⌫', onTap: _backspace, textColor: AppColors.textSecondary),
              _key(
                'تأیید مبلغ',
                onTap: () => Navigator.pop(context, _evaluate()),
                color: accent,
                textColor: Colors.white,
                flex: 2,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// انتخاب تاریخ شمسی
class JalaliDatePicker {
  static Future<JalaliDate?> show(BuildContext context, {JalaliDate? initial}) async {
    final today = todayJalali();
    var selected = initial ?? today;

    return showDialog<JalaliDate>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            var year = selected.year;
            var month = selected.month;
            var day = selected.day;

            return AlertDialog(
              title: const Text('انتخاب تاریخ'),
              contentPadding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      toPersianDigits(
                        '${selected.weekDayName} ${selected.day} ${selected.monthName} ${selected.year}',
                      ),
                      style: AppWidgets.titleStyle(color: AppColors.primary),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: year,
                            decoration: const InputDecoration(labelText: 'سال'),
                            items: [
                              for (var y = today.year - 10; y <= today.year + 1; y++)
                                DropdownMenuItem(value: y, child: Text(toPersianDigits('$y'))),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                year = v;
                                selected = JalaliDate(year, month, _safeDay(year, month, day));
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: month,
                            decoration: const InputDecoration(labelText: 'ماه'),
                            items: [
                              for (var m = 1; m <= 12; m++)
                                DropdownMenuItem(value: m, child: Text(kJalaliMonths[m - 1])),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                month = v;
                                selected = JalaliDate(year, month, _safeDay(year, month, day));
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: day,
                      decoration: const InputDecoration(labelText: 'روز'),
                      items: [
                        for (var d = 1; d <= jalaliMonthLength(year, month); d++)
                          DropdownMenuItem(value: d, child: Text(toPersianDigits('$d'))),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          day = v;
                          selected = JalaliDate(year, month, v);
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: const Text('امروز'),
                          onPressed: () => setState(() {
                            selected = today;
                            year = today.year;
                            month = today.month;
                            day = today.day;
                          }),
                        ),
                        ActionChip(
                          label: const Text('دیروز'),
                          onPressed: () => setState(() {
                            final g = today.toGregorian().subtract(const Duration(days: 1));
                            final j = gregorianToJalali(g.year, g.month, g.day);
                            selected = j;
                            year = j.year;
                            month = j.month;
                            day = j.day;
                          }),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: const Text('تأیید'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  static int _safeDay(int year, int month, int day) {
    final max = jalaliMonthLength(year, month);
    return day > max ? max : day;
  }
}

/// انتخاب بازه تاریخ برای گزارش‌ها
class DateRangePicker {
  static Future<(String, String)?> show(BuildContext context) async {
    final today = todayJalali();
    var from = JalaliDate(today.year, today.month, 1);
    var to = today;
    String quick = 'currentMonth';

    final result = await showDialog<(JalaliDate, JalaliDate)>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('محدوده تاریخی گزارش'),
              content: SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final item in [
                          ('روز جاری', 'currentDay'),
                          ('هفته جاری', 'currentWeek'),
                          ('ماه جاری', 'currentMonth'),
                          ('سال جاری', 'currentYear'),
                          ('همه', 'all'),
                        ])
                          ChoiceChip(
                            label: Text(
                              item.$1,
                              style: TextStyle(
                                fontFamily: 'Vazir',
                                fontSize: 12,
                                fontWeight: quick == item.$2 ? FontWeight.w600 : FontWeight.w500,
                                color: quick == item.$2 ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: quick == item.$2,
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.white,
                            checkmarkColor: Colors.white,
                            onSelected: (_) => setState(() {
                              quick = item.$2;
                              switch (item.$2) {
                                case 'currentDay':
                                  from = to = today;
                                  break;
                                case 'currentWeek':
                                  from = weekStartJalali();
                                  to = today;
                                  break;
                                case 'currentMonth':
                                  from = JalaliDate(today.year, today.month, 1);
                                  to = today;
                                  break;
                                case 'currentYear':
                                  from = JalaliDate(today.year, 1, 1);
                                  to = today;
                                  break;
                                case 'all':
                                  from = JalaliDate(1300, 1, 1);
                                  to = JalaliDate(today.year + 1, 12, 29);
                                  break;
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _DateBox(
                            label: 'از تاریخ',
                            date: from,
                            onTap: () async {
                              final p = await JalaliDatePicker.show(context, initial: from);
                              if (p != null) setState(() => from = p);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DateBox(
                            label: 'تا تاریخ',
                            date: to,
                            onTap: () async {
                              final p = await JalaliDatePicker.show(context, initial: to);
                              if (p != null) setState(() => to = p);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, (from, to)),
                  child: const Text('نمایش گزارش'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return null;
    return (result.$1.toDb(), result.$2.toDb());
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({required this.label, required this.date, required this.onTap});

  final String label;
  final JalaliDate date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAF8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppWidgets.captionStyle(size: 11)),
            const SizedBox(height: 4),
            Text(date.toDisplay(), style: AppWidgets.bodyStyle(size: 13)),
          ],
        ),
      ),
    );
  }
}

/// انتخاب ساعت
class TimePickerField extends StatelessWidget {
  const TimePickerField({
    super.key,
    required this.label,
    required this.time,
    required this.onChanged,
  });

  final String label;
  final String time;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final parts = normalizeDigits(time).split(':');
    var hour = int.tryParse(parts[0]) ?? 12;
    var minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;

    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: hour, minute: minute),
          builder: (ctx, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            ),
          ),
        );
        if (picked != null) {
          hour = picked.hour;
          minute = picked.minute;
          onChanged('${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}');
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAF8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, size: 18, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              toPersianDigits('${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}'),
              textDirection: TextDirection.ltr,
              style: AppWidgets.bodyStyle(size: 13),
            ),
          ],
        ),
      ),
    );
  }
}
