import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models.dart';
import '../../../core/money.dart';
import '../../../providers/app_state.dart';
import '../../../widgets/app_widgets.dart';
import '../../accounts/cash_accounts_screen.dart';
import '../../accounts/persons_screen.dart';
import '../../entry/detail_turnover_screen.dart';

/// تب حساب کتاب — معادل ThreeFragment (اشخاص / حساب‌های نقدی)
class LedgerPage extends StatefulWidget {
  const LedgerPage({super.key});

  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends State<LedgerPage> {
  int section = 0; // 0 = اشخاص، 1 = نقدی، 2 = بانکی
  String query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final persons = state.persons
        .where((p) => query.isEmpty || p.name.contains(query))
        .toList();
    final cash = state.cashAccounts
        .where((a) => query.isEmpty || a.title.contains(query))
        .toList();
    final banks = state.bankAccounts
        .where((a) => query.isEmpty || a.title.contains(query))
        .toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Toggle(
                      label: 'اشخاص',
                      selected: section == 0,
                      onTap: () => setState(() => section = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Toggle(
                      label: 'حساب‌های نقدی',
                      selected: section == 1,
                      onTap: () => setState(() => section = 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Toggle(
                      label: 'حساب‌های بانکی',
                      selected: section == 2,
                      onTap: () => setState(() => section = 2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'جستجو در این بخش…',
                  isDense: true,
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: section == 0
              ? _personsList(context, persons)
              : section == 1
                  ? _detailsList(context, cash, isBank: false)
                  : _detailsList(context, banks, isBank: true),
        ),
      ],
    );
  }

  Widget _personsList(BuildContext context, List<Person> items) {
    final state = context.read<AppState>();
    if (items.isEmpty) {
      return AppWidgets.emptyState(
        message: 'شخصی تعریف نشده است',
        action: ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PersonsScreen()),
          ),
          child: const Text('افزودن شخص'),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final p = items[i];
        final balance = state.detailBalanceSync(p.detailCode);
        return _AccountTile(
          title: p.name,
          subtitle: p.description.isEmpty ? 'کد تفصیلی ${p.detailCode}' : p.description,
          icon: Icons.person_outline,
          amount: balance,
          isPerson: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => PersonDetailScreen(person: p)),
          ),
        );
      },
    );
  }

  Widget _detailsList(BuildContext context, List<AccountDetail> items, {required bool isBank}) {
    final state = context.read<AppState>();
    if (items.isEmpty) {
      return AppWidgets.emptyState(
        message: isBank ? 'حساب بانکی تعریف نشده است' : 'کیف پول یا صندوقی تعریف نشده است',
        action: ElevatedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  isBank ? const BankAccountsScreen() : const CashAccountsScreen(),
            ),
          ),
          child: Text(isBank ? 'افزودن حساب بانکی' : 'افزودن کیف پول'),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final d = items[i];
        final balance = state.detailBalanceSync(d.detailCode);
        return _AccountTile(
          title: d.title,
          subtitle: isBank
              ? '${d.accountNo}${d.cardNo.isEmpty ? '' : ' • ${d.cardNo}'}'
              : 'کد ${d.detailCode}${d.isDefault ? ' • پیش‌فرض' : ''}',
          icon: isBank ? Icons.account_balance : Icons.wallet_outlined,
          amount: balance,
          isPerson: false,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailTurnoverScreen(detail: d),
            ),
          ),
        );
      },
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazir',
            fontSize: 12.5,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// ردیف حساب با مانده
class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.amount,
    required this.isPerson,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final double amount;
  final bool isPerson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = amount > 0
        ? const Color(0xFF1B7A4A)
        : amount < 0
            ? const Color(0xFFB3261E)
            : AppColors.textPrimary;
    final sign = amount < 0 ? '-' : '';
    final statusLabel = amount == 0
        ? (isPerson ? 'تسویه' : 'بدون موجودی')
        : isPerson
            ? (amount > 0 ? 'بدهکار (طلب شما)' : 'بستانکار (بدهی شما)')
            : (amount > 0 ? 'موجودی' : 'منفی');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppWidgets.bodyStyle(size: 14.5)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textDirection: TextDirection.rtl,
                      style: AppWidgets.captionStyle(size: 11),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$sign${numberMask(amount.abs())}',
                    style: TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: 15,
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    statusLabel,
                    style: AppWidgets.captionStyle(size: 10, color: color),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
