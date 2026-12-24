import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_colors.dart';
import '../../core/constants.dart';
import '../../core/jalali.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';

/// قالب فشرده و خوانا برای محور عمودی نمودارها (جلوگیری از شکستگی و تداخل اعداد بزرگ)
String _compactAxisValue(double value) {
  final abs = value.abs();
  String raw;
  if (abs >= 1000000000) {
    final v = value / 1000000000;
    raw = '${v.toStringAsFixed(v.abs() >= 10 ? 0 : 1)}م‌د';
  } else if (abs >= 1000000) {
    final v = value / 1000000;
    raw = '${v.toStringAsFixed(v.abs() >= 10 ? 0 : 1)}م';
  } else if (abs >= 1000) {
    final v = value / 1000;
    raw = '${v.toStringAsFixed(0)}هـ';
  } else {
    raw = value.toStringAsFixed(0);
  }
  return toPersianDigits(raw.replaceAll('.', kDecimalSeparator));
}

/// نمودار آماری هزینه‌ها/درآمدها — معادل GraphingReportActivity
class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  int group = AccGroups.outcomes;
  String yearMonth = '';
  List<CategorySum> sums = [];
  bool loading = true;
  int touchedIndex = -1;

  @override
  void initState() {
    super.initState();
    final now = todayJalali();
    yearMonth = '${now.year}${_two(now.month)}';
    _load();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _load() async {
    setState(() {
      loading = true;
      touchedIndex = -1;
    });
    final db = context.read<AppState>().db;
    final result = await db.categorySumsForMonth(yearMonth: yearMonth, group: group);
    if (!mounted) return;
    setState(() {
      sums = result;
      loading = false;
    });
  }

  Future<void> _pickMonth() async {
    final now = todayJalali();
    final picked = await showDialog<(int, int)>(
      context: context,
      builder: (ctx) {
        var year = int.tryParse(yearMonth.substring(0, 4)) ?? now.year;
        var month = int.tryParse(yearMonth.substring(4, 6)) ?? now.month;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: const Text('انتخاب ماه'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: year,
                  decoration: const InputDecoration(labelText: 'سال'),
                  items: [
                    for (var y = now.year - 4; y <= now.year; y++)
                      DropdownMenuItem(value: y, child: Text('$y')),
                  ],
                  onChanged: (v) => setState(() => year = v ?? year),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: month,
                  decoration: const InputDecoration(labelText: 'ماه'),
                  items: [
                    for (var m = 1; m <= 12; m++)
                      DropdownMenuItem(value: m, child: Text(kJalaliMonths[m - 1])),
                  ],
                  onChanged: (v) => setState(() => month = v ?? month),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, (year, month)),
                child: const Text('نمایش'),
              ),
            ],
          ),
        );
      },
    );
    if (picked != null) {
      setState(() => yearMonth = '${picked.$1}${_two(picked.$2)}');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final total = sums.fold<double>(0, (a, b) => a + b.amount);

    Color colorFor(CategorySum s, int index) {
      final acc = state.accountByCode(s.code);
      if (acc != null) return resolveCategoryColor(acc);
      return kCategoryColorPalette[index % kCategoryColorPalette.length];
    }

    // برای نمودار دایره‌ای، تا ۶ دسته اول + تجمیع بقیه در «سایر» تا جمع دقیقاً ۱۰۰٪ باشد
    final List<({String title, double amount, Color color})> pieItems = [];
    if (sums.length <= 6) {
      for (var i = 0; i < sums.length; i++) {
        pieItems.add((title: sums[i].title, amount: sums[i].amount, color: colorFor(sums[i], i)));
      }
    } else {
      for (var i = 0; i < 5; i++) {
        pieItems.add((title: sums[i].title, amount: sums[i].amount, color: colorFor(sums[i], i)));
      }
      final rest = sums.skip(5).fold<double>(0, (a, b) => a + b.amount);
      pieItems.add((title: 'سایر دسته‌ها', amount: rest, color: const Color(0xFF78909C)));
    }

    final barItems = sums.take(6).toList();
    final activePie =
        (touchedIndex >= 0 && touchedIndex < pieItems.length) ? pieItems[touchedIndex] : null;
    final barMaxY = barItems.isEmpty ? 10.0 : barItems.first.amount * 1.18;

    return Scaffold(
      appBar: AppBar(title: const Text('نمودار آماری')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: AccGroups.outcomes, label: Text('هزینه‌ها')),
              ButtonSegment(value: AccGroups.incomes, label: Text('درآمدها')),
            ],
            selected: {group},
            onSelectionChanged: (v) {
              setState(() => group = v.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.calendar_month, color: AppColors.primary, size: 20),
              ),
              title: Text(
                '${kJalaliMonths[int.parse(yearMonth.substring(4, 6)) - 1]} ${yearMonth.substring(0, 4)}',
                style: AppWidgets.titleStyle(size: 14.5),
              ),
              subtitle: Text('برای تغییر ماه ضربه بزنید', style: AppWidgets.captionStyle(size: 11)),
              trailing: const Icon(Icons.keyboard_arrow_down, color: AppColors.primary),
              onTap: _pickMonth,
            ),
          ),
          const SizedBox(height: 16),
          if (loading)
            const Center(
                child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
          else if (sums.isEmpty || total <= 0)
            AppWidgets.emptyState(
              icon: Icons.pie_chart_outline_rounded,
              message: 'در این ماه داده‌ای برای نمایش وجود ندارد',
            )
          else ...[
            // کارت نمودار دایره‌ای
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppWidgets.softShadow(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'سهم هر دسته از ${group == AccGroups.outcomes ? 'هزینه‌ها' : 'درآمدها'}',
                    style: AppWidgets.titleStyle(size: 14),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 230,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            pieTouchData: PieTouchData(
                              touchCallback: (event, response) {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  if (touchedIndex != -1) setState(() => touchedIndex = -1);
                                  return;
                                }
                                final idx = response.touchedSection!.touchedSectionIndex;
                                if (idx != touchedIndex) setState(() => touchedIndex = idx);
                              },
                            ),
                            sections: [
                              for (var i = 0; i < pieItems.length; i++)
                                PieChartSectionData(
                                  value: pieItems[i].amount,
                                  color: pieItems[i].color,
                                  radius: i == touchedIndex ? 64 : 54,
                                  title: (pieItems[i].amount / total * 100) >= 6
                                      ? toPersianDigits('${(pieItems[i].amount / total * 100).toStringAsFixed(0)}٪')
                                      : '',
                                  titleStyle: const TextStyle(
                                    fontFamily: 'Vazir',
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                            centerSpaceRadius: 50,
                            sectionsSpace: 2.5,
                          ),
                        ),
                        SizedBox(
                          width: 92,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                activePie?.title ??
                                    (group == AccGroups.outcomes ? 'جمع هزینه' : 'جمع درآمد'),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppWidgets.captionStyle(size: 10.5),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  numberMask(activePie?.amount ?? total),
                                  style: AppWidgets.titleStyle(
                                    size: 13.5,
                                    color: activePie?.color ?? AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...sums.take(10).map((s) {
                    final pct = total > 0 ? (s.amount / total * 100) : 0.0;
                    return _BarRow(
                      label: s.title,
                      value: s.amount,
                      percent: pct,
                      max: sums.first.amount,
                      color: colorFor(s, sums.indexOf(s)),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // کارت نمودار میله‌ای دسته‌های برتر
            Container(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppWidgets.softShadow(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'مقایسه دسته‌های برتر (${state.monetaryUnitTitle})',
                    style: AppWidgets.titleStyle(size: 14),
                  ),
                  const SizedBox(height: 16),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: SizedBox(
                      height: 230,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: barMaxY,
                          borderData: FlBorderData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              tooltipBgColor: AppColors.titleBack,
                              tooltipRoundedRadius: 10,
                              getTooltipItem: (groupData, _, rod, __) {
                                final idx = groupData.x;
                                final title =
                                    (idx >= 0 && idx < barItems.length) ? barItems[idx].title : '';
                                return BarTooltipItem(
                                  '$title\n${numberMask(rod.toY)}',
                                  const TextStyle(
                                    fontFamily: 'Vazir',
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            rightTitles:
                                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles:
                                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 50,
                                getTitlesWidget: (v, meta) {
                                  if (v == meta.max) return const SizedBox.shrink();
                                  return SideTitleWidget(
                                    axisSide: meta.axisSide,
                                    space: 6,
                                    child: Text(
                                      _compactAxisValue(v),
                                      style: AppWidgets.captionStyle(size: 9.5),
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 38,
                                getTitlesWidget: (v, meta) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= barItems.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return SideTitleWidget(
                                    axisSide: meta.axisSide,
                                    space: 6,
                                    child: SizedBox(
                                      width: 48,
                                      child: Text(
                                        barItems[i].title,
                                        textDirection: TextDirection.rtl,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppWidgets.captionStyle(
                                          size: 9.5,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => const FlLine(
                              color: AppColors.border,
                              strokeWidth: 1,
                              dashArray: [4, 4],
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < barItems.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: barItems[i].amount,
                                    color: colorFor(barItems[i], i),
                                    width: 20,
                                    borderRadius:
                                        const BorderRadius.vertical(top: Radius.circular(8)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.percent,
    required this.max,
    required this.color,
  });

  final String label;
  final double value;
  final double percent;
  final double max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = max == 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppWidgets.bodyStyle(size: 12.5),
                ),
              ),
              Text(
                toPersianDigits('${percent.toStringAsFixed(0)}٪'),
                style: AppWidgets.captionStyle(size: 11, color: color),
              ),
              const SizedBox(width: 8),
              Text(
                numberMask(value),
                style: const TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppColors.scaffold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// نمودار مقایسه‌ای درآمد/هزینه ماهانه یا روند ماهانه یک دسته — معادل ComparativeReportActivity
class ComparativeScreen extends StatefulWidget {
  const ComparativeScreen({super.key, this.showIncomeOutcome = true});

  final bool showIncomeOutcome;

  @override
  State<ComparativeScreen> createState() => _ComparativeScreenState();
}

class _ComparativeScreenState extends State<ComparativeScreen> {
  int year = todayJalali().year;
  late bool compareIncomeOutcome;
  String? selectedAccCode;
  List<MonthlySum> rows = [];
  List<double> categoryMonthly = List.filled(12, 0);
  bool loading = true;

  @override
  void initState() {
    super.initState();
    compareIncomeOutcome = widget.showIncomeOutcome;
    final state = context.read<AppState>();
    final cats = [...state.outcomeCategories, ...state.incomeCategories];
    if (cats.isNotEmpty) selectedAccCode = cats.first.code;
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final db = context.read<AppState>().db;
    if (compareIncomeOutcome) {
      final result = await db.yearMonthlySums(year);
      if (!mounted) return;
      setState(() {
        rows = result;
        loading = false;
      });
    } else {
      final code = selectedAccCode;
      final monthly = List<double>.filled(12, 0);
      if (code != null) {
        final sums = await db.categoryMonthlySums(code, '$year', '$year');
        for (final item in sums) {
          for (var i = 0; i < kJalaliMonths.length; i++) {
            if (item.label.startsWith(kJalaliMonths[i])) {
              monthly[i] = item.outcome;
              break;
            }
          }
        }
      }
      if (!mounted) return;
      setState(() {
        categoryMonthly = monthly;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allCategories = [...state.outcomeCategories, ...state.incomeCategories];
    final selectedAcc =
        selectedAccCode != null ? state.accountByCode(selectedAccCode!) : null;
    final categoryColor =
        selectedAcc != null ? resolveCategoryColor(selectedAcc) : AppColors.primary;

    final incomeTotal = rows.fold<double>(0, (a, b) => a + b.income);
    final outcomeTotal = rows.fold<double>(0, (a, b) => a + b.outcome);
    final categoryTotal = categoryMonthly.fold<double>(0, (a, b) => a + b);
    final rawMaxY = compareIncomeOutcome
        ? rows.fold<double>(
            0, (a, b) => b.income > a ? b.income : (b.outcome > a ? b.outcome : a))
        : categoryMonthly.fold<double>(0, (a, b) => b > a ? b : a);
    final chartMaxY = rawMaxY <= 0 ? 10.0 : rawMaxY * 1.18;

    return Scaffold(
      appBar: AppBar(
        title: Text(compareIncomeOutcome ? 'مقایسه هزینه و درآمد' : 'روند ماهانه دسته‌بندی'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('درآمد / هزینه')),
              ButtonSegment(value: false, label: Text('روند یک دسته')),
            ],
            selected: {compareIncomeOutcome},
            onSelectionChanged: (v) {
              setState(() => compareIncomeOutcome = v.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.date_range, color: AppColors.primary, size: 20),
              ),
              title: Text('سال $year', style: AppWidgets.titleStyle(size: 14.5)),
              trailing: DropdownButton<int>(
                value: year,
                underline: const SizedBox.shrink(),
                style: AppWidgets.titleStyle(size: 14, color: AppColors.primary),
                items: [
                  for (var y = todayJalali().year - 3; y <= todayJalali().year; y++)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => year = v);
                  _load();
                },
              ),
            ),
          ),
          if (!compareIncomeOutcome && allCategories.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: allCategories.any((c) => c.code == selectedAccCode)
                  ? selectedAccCode
                  : allCategories.first.code,
              decoration: const InputDecoration(labelText: 'انتخاب دسته', isDense: true),
              items: [
                for (final c in allCategories)
                  DropdownMenuItem(
                    value: c.code,
                    child: Text(
                      '${c.title} (${c.code.startsWith('6') ? 'درآمد' : 'هزینه'})',
                      style: AppWidgets.bodyStyle(size: 13),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => selectedAccCode = v);
                _load();
              },
            ),
          ],
          const SizedBox(height: 12),
          if (compareIncomeOutcome)
            Row(
              children: [
                Expanded(
                  child: AppWidgets.sumCard(
                    title: 'جمع درآمد',
                    value: numberMask(incomeTotal),
                    color: AppColors.barGreen,
                    icon: Icons.trending_up_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppWidgets.sumCard(
                    title: 'جمع هزینه',
                    value: numberMask(outcomeTotal),
                    color: AppColors.barRed,
                    icon: Icons.trending_down_rounded,
                  ),
                ),
              ],
            )
          else
            AppWidgets.sumCard(
              title: 'جمع سالانه ${selectedAcc?.title ?? 'دسته'}',
              value: numberMask(categoryTotal),
              color: categoryColor,
              icon: Icons.bar_chart_rounded,
            ),
          const SizedBox(height: 16),
          if (loading)
            const Center(
                child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
          else if ((compareIncomeOutcome && rows.every((r) => r.income == 0 && r.outcome == 0)) ||
              (!compareIncomeOutcome && categoryMonthly.every((v) => v == 0)))
            AppWidgets.emptyState(
              icon: Icons.bar_chart_rounded,
              message: 'در این سال داده‌ای ثبت نشده است',
            )
          else
            Container(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
                boxShadow: AppWidgets.softShadow(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'نمودار ماهانه (${state.monetaryUnitTitle})',
                          style: AppWidgets.titleStyle(size: 13.5),
                        ),
                      ),
                      Text(
                        'برای دیدن همه ماه‌ها بکشید',
                        style: AppWidgets.captionStyle(size: 10.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: 680,
                        height: 260,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: chartMaxY,
                            borderData: FlBorderData(show: false),
                            barTouchData: BarTouchData(
                              touchTooltipData: BarTouchTooltipData(
                                tooltipBgColor: AppColors.titleBack,
                                tooltipRoundedRadius: 10,
                                getTooltipItem: (groupData, _, rod, rodIdx) {
                                  final m = (groupData.x >= 0 && groupData.x < 12)
                                      ? kJalaliMonths[groupData.x]
                                      : '';
                                  final kind = compareIncomeOutcome
                                      ? (rodIdx == 0 ? 'درآمد' : 'هزینه')
                                      : (selectedAcc?.title ?? '');
                                  return BarTooltipItem(
                                    '$m ($kind)\n${numberMask(rod.toY)}',
                                    const TextStyle(
                                      fontFamily: 'Vazir',
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              rightTitles:
                                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles:
                                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 50,
                                  getTitlesWidget: (v, meta) {
                                    if (v == meta.max) return const SizedBox.shrink();
                                    return SideTitleWidget(
                                      axisSide: meta.axisSide,
                                      space: 6,
                                      child: Text(
                                        _compactAxisValue(v),
                                        style: AppWidgets.captionStyle(size: 9.5),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 34,
                                  getTitlesWidget: (v, meta) {
                                    final i = v.toInt();
                                    if (i < 0 || i >= 12) return const SizedBox.shrink();
                                    return SideTitleWidget(
                                      axisSide: meta.axisSide,
                                      space: 6,
                                      child: Text(
                                        kJalaliMonths[i],
                                        textDirection: TextDirection.rtl,
                                        style: AppWidgets.captionStyle(
                                          size: 10,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) => const FlLine(
                                color: AppColors.border,
                                strokeWidth: 1,
                                dashArray: [4, 4],
                              ),
                            ),
                            barGroups: compareIncomeOutcome
                                ? [
                                    for (var i = 0; i < rows.length; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barsSpace: 4,
                                        barRods: [
                                          BarChartRodData(
                                            toY: rows[i].income,
                                            color: AppColors.barGreen,
                                            width: 11,
                                            borderRadius: const BorderRadius.vertical(
                                                top: Radius.circular(5)),
                                          ),
                                          BarChartRodData(
                                            toY: rows[i].outcome,
                                            color: AppColors.barRed,
                                            width: 11,
                                            borderRadius: const BorderRadius.vertical(
                                                top: Radius.circular(5)),
                                          ),
                                        ],
                                      ),
                                  ]
                                : [
                                    for (var i = 0; i < categoryMonthly.length; i++)
                                      BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: categoryMonthly[i],
                                            color: categoryColor,
                                            width: 18,
                                            borderRadius: const BorderRadius.vertical(
                                                top: Radius.circular(6)),
                                          ),
                                        ],
                                      ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (compareIncomeOutcome) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _legend(AppColors.barGreen, 'درآمد'),
                        const SizedBox(width: 20),
                        _legend(AppColors.barRed, 'هزینه'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: compareIncomeOutcome
                  ? [
                      for (var i = 0; i < rows.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: i.isEven ? Colors.white : AppColors.scaffold.withOpacity(0.6),
                            border: i == 0
                                ? null
                                : const Border(
                                    top: BorderSide(color: AppColors.border, width: 0.6)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(rows[i].label, style: AppWidgets.bodyStyle(size: 12.5))),
                              Text(numberMask(rows[i].income),
                                  style: AppWidgets.bodyStyle(
                                      size: 12.5, color: AppColors.barGreen)),
                              const SizedBox(width: 18),
                              Text(numberMask(rows[i].outcome),
                                  style:
                                      AppWidgets.bodyStyle(size: 12.5, color: AppColors.barRed)),
                            ],
                          ),
                        ),
                    ]
                  : [
                      for (var i = 0; i < categoryMonthly.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: i.isEven ? Colors.white : AppColors.scaffold.withOpacity(0.6),
                            border: i == 0
                                ? null
                                : const Border(
                                    top: BorderSide(color: AppColors.border, width: 0.6)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(kJalaliMonths[i],
                                      style: AppWidgets.bodyStyle(size: 12.5))),
                              Text(numberMask(categoryMonthly[i]),
                                  style: AppWidgets.bodyStyle(size: 12.5, color: categoryColor)),
                            ],
                          ),
                        ),
                    ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 6),
          Text(label, style: AppWidgets.captionStyle(color: AppColors.textPrimary)),
        ],
      );
}
