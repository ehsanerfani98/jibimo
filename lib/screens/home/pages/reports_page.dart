import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/jalali.dart';
import '../../../core/money.dart';
import '../../../providers/app_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../../widgets/input_widgets.dart';
import '../../entry/detail_turnover_screen.dart';
import '../../reports/cash_flow_screen.dart';
import '../../reports/charts_screen.dart';

/// تب گزارشات — معادل FourFragment (کارت‌های جمع دارایی/مطالبات/بدهی/درآمد/هزینه/اموال + نمودار خلاصه)
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String periodKey = 'currentMonth';
  late String from;
  late String to;
  _ReportSummary? _summary;
  AppState? _attachedState;

  @override
  void initState() {
    super.initState();
    final t = todayJalali();
    from = '${t.year}${_two(t.month)}01';
    to = t.toDb();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.watch<AppState>();
    if (_attachedState != state) {
      _attachedState = state;
    }
    _refreshSummary(state);
  }

  Future<void> _refreshSummary(AppState state) async {
    final result = await _load(state);
    if (!mounted) return;
    if (_summary == null ||
        _summary!.cashAssets != result.cashAssets ||
        _summary!.receivables != result.receivables ||
        _summary!.payables != result.payables ||
        _summary!.property != result.property ||
        _summary!.income != result.income ||
        _summary!.outcome != result.outcome) {
      setState(() => _summary = result);
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  void _applyPeriod(String key) {
    final today = todayJalali();
    setState(() {
      periodKey = key;
      switch (key) {
        case 'currentDay':
          from = to = today.toDb();
          break;
        case 'currentWeek':
          from = weekStartJalali().toDb();
          to = today.toDb();
          break;
        case 'currentMonth':
          from = '${today.year}${_two(today.month)}01';
          to = today.toDb();
          break;
        case 'currentYear':
          from = '${today.year}0101';
          to = today.toDb();
          break;
        case 'all':
          from = '13000101';
          to = today.toDb();
          break;
      }
    });
    _refreshSummary(context.read<AppState>());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(bottom: BorderSide(color: AppColors.border)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.date_range_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'بازه: ${_periodLabel()}',
                      style: AppWidgets.bodyStyle(size: 12.5, color: AppColors.textPrimary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final range = await DateRangePicker.show(context);
                      if (range != null) {
                        setState(() {
                          from = range.$1;
                          to = range.$2;
                          periodKey = 'custom';
                        });
                        if (mounted) _refreshSummary(context.read<AppState>());
                      }
                    },
                    icon: const Icon(Icons.edit_calendar_outlined, size: 16),
                    label: const Text('تغییر'),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  children: [
                    _periodChip('روز جاری', 'currentDay'),
                    _periodChip('هفته جاری', 'currentWeek'),
                    _periodChip('ماه جاری', 'currentMonth'),
                    _periodChip('سال جاری', 'currentYear'),
                    _periodChip('همه', 'all'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Builder(
            builder: (context) {
              final s = _summary;
              if (s == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final net = s.income - s.outcome;
              final totalFlow = s.income + s.outcome;
              final incomeRatio = totalFlow > 0 ? (s.income / totalFlow) : 0.5;

              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
                children: [
                  // کارت خلاصه تراز و نسبت درآمد به هزینه
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [AppColors.titleBack, AppColors.belowTitle],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.24),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'تراز خالص (${_periodLabel()})',
                                style: const TextStyle(
                                  fontFamily: 'Vazir',
                                  fontSize: 12,
                                  color: Color(0xFFD5EAE2),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                net >= 0 ? 'مثبت' : 'منفی',
                                style: const TextStyle(
                                  fontFamily: 'Vazir',
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${net < 0 ? '-' : ''}${numberMask(net.abs())} ${state.monetaryUnitTitle}',
                          style: const TextStyle(
                            fontFamily: 'Vazir',
                            fontSize: 22,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            height: 10,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: (incomeRatio * 100).round().clamp(1, 99),
                                  child: Container(color: const Color(0xFF4ADE80)),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  flex: ((1 - incomeRatio) * 100).round().clamp(1, 99),
                                  child: Container(color: const Color(0xFFFCA5A5)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'درآمد: ${numberMask(s.income)}',
                              style: const TextStyle(
                                fontFamily: 'Vazir',
                                fontSize: 11.5,
                                color: Color(0xFFBBF7D0),
                              ),
                            ),
                            Text(
                              'هزینه: ${numberMask(s.outcome)}',
                              style: const TextStyle(
                                fontFamily: 'Vazir',
                                fontSize: 11.5,
                                color: Color(0xFFFECACA),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          title: 'دارایی نقدی',
                          value: s.cashAssets,
                          color: AppColors.primary,
                          icon: Icons.account_balance_wallet_outlined,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const CashFlowScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SummaryCard(
                          title: 'مطالبات',
                          value: s.receivables,
                          color: const Color(0xFF0277BD),
                          icon: Icons.trending_up_rounded,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const DebtorsScreen())),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          title: 'بدهی',
                          value: s.payables,
                          color: AppColors.barRed,
                          icon: Icons.trending_down_rounded,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const DebtorsScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SummaryCard(
                          title: 'اموال',
                          value: s.property,
                          color: const Color(0xFF6A4C93),
                          icon: Icons.house_outlined,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const ChartsScreen())),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryCard(
                          title: 'درآمدها',
                          value: s.income,
                          color: AppColors.barGreen,
                          icon: Icons.arrow_upward_rounded,
                          onTap: () => _openOperations(context, incomesOnly: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SummaryCard(
                          title: 'هزینه‌ها',
                          value: s.outcome,
                          color: AppColors.barRed,
                          icon: Icons.arrow_downward_rounded,
                          onTap: () => _openOperations(context, outcomesOnly: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppWidgets.sectionHeader('نمودارها و گزارش‌های تفصیلی'),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.94,
                    children: [
                      AppWidgets.iconMenuCard(
                        title: 'نمودار آماری',
                        asset: 'menu_bar_chart',
                        iconData: Icons.pie_chart_rounded,
                        accentColor: const Color(0xFF0F6B52),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const ChartsScreen())),
                      ),
                      AppWidgets.iconMenuCard(
                        title: 'مقایسه هزینه/درآمد',
                        asset: 'menu_bars',
                        iconData: Icons.bar_chart_rounded,
                        accentColor: const Color(0xFF1E88E5),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ComparativeScreen(showIncomeOutcome: true))),
                      ),
                      AppWidgets.iconMenuCard(
                        title: 'گردش پول',
                        asset: 'menu_report',
                        iconData: Icons.account_balance_wallet_rounded,
                        accentColor: const Color(0xFF00897B),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const CashFlowScreen())),
                      ),
                      AppWidgets.iconMenuCard(
                        title: 'دفتر روزنامه',
                        asset: 'menu_journal',
                        iconData: Icons.menu_book_rounded,
                        accentColor: const Color(0xFFFB8C00),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const JournalScreen())),
                      ),
                      AppWidgets.iconMenuCard(
                        title: 'بدهکاران',
                        asset: 'menu_report',
                        iconData: Icons.people_alt_rounded,
                        accentColor: const Color(0xFFC62828),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const DebtorsScreen())),
                      ),
                      AppWidgets.iconMenuCard(
                        title: 'روند ماهانه دسته',
                        asset: 'menu_bars',
                        iconData: Icons.show_chart_rounded,
                        accentColor: const Color(0xFF8E24AA),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ComparativeScreen(showIncomeOutcome: false))),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _periodChip(String label, String key) {
    final selected = periodKey == key;
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazir',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
        selected: selected,
        selectedColor: AppColors.primary,
        backgroundColor: Colors.white,
        checkmarkColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        onSelected: (_) => _applyPeriod(key),
      ),
    );
  }

  String _periodLabel() {
    switch (periodKey) {
      case 'currentDay':
        return 'روز جاری';
      case 'currentWeek':
        return 'هفته جاری';
      case 'currentMonth':
        return 'ماه جاری';
      case 'currentYear':
        return 'سال جاری';
      case 'all':
        return 'همه';
      default:
        return '${JalaliDate.fromDb(from).toDisplay()} تا ${JalaliDate.fromDb(to).toDisplay()}';
    }
  }

  Future<_ReportSummary> _load(AppState state) async {
    final db = state.db;
    double cash = 0;
    for (final d in state.cashAccounts) {
      cash += state.detailBalanceSync(d.detailCode);
    }
    for (final d in state.bankAccounts) {
      cash += state.detailBalanceSync(d.detailCode);
    }

    double receivables = 0;
    double payables = 0;
    double property = 0;
    for (final p in state.persons) {
      final b = state.detailBalanceSync(p.detailCode);
      if (b > 0) {
        receivables += b;
      } else {
        payables += b.abs();
      }
    }
    final propBalances = await Future.wait([
      db.accountBalance(AccCodes.property),
      db.accountBalance(AccCodes.gold),
      db.accountBalance(AccCodes.goldCoin),
      db.accountBalance(AccCodes.currency),
      db.accountBalance(AccCodes.securities),
    ]);
    for (final v in propBalances) {
      property += v;
    }

    final totals = await db.totals(from, to);
    return _ReportSummary(
      cashAssets: cash,
      receivables: receivables,
      payables: payables,
      property: property,
      income: totals.income,
      outcome: totals.outcome,
    );
  }

  void _openOperations(BuildContext context, {bool incomesOnly = false, bool outcomesOnly = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OperationsListScreen(
          title: incomesOnly ? 'درآمدها' : 'هزینه‌ها',
          from: from,
          to: to,
          onlyGroup: incomesOnly ? AccGroups.incomes : AccGroups.outcomes,
        ),
      ),
    );
  }
}

class _ReportSummary {
  const _ReportSummary({
    required this.cashAssets,
    required this.receivables,
    required this.payables,
    required this.property,
    required this.income,
    required this.outcome,
  });

  final double cashAssets;
  final double receivables;
  final double payables;
  final double property;
  final double income;
  final double outcome;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final double value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: AppWidgets.softShadow(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: AppWidgets.captionStyle(size: 12, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                numberMask(value),
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 17.5,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
