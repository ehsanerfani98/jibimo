import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import 'lock_helpers.dart';

/// صفحه قفل — معادل FingerprintActivity (ورود با رمز و/یا اثر انگشت)
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String pin = '';
  String error = '';
  bool wrongShake = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    final state = context.read<AppState>();
    if (!state.settings.useFingerprint) return;
    final ok = await LockHelpers.authenticate(context, 'ورود به پولامو');
    if (ok && mounted) widget.onUnlocked();
  }

  void _press(String digit) {
    if (pin.length >= 6) return;
    setState(() {
      error = '';
      pin += digit;
    });
    if (pin.length >= 4) {
      final state = context.read<AppState>();
      if (LockHelpers.verify(pin, state.settings.passwordHash)) {
        widget.onUnlocked();
        return;
      }
      if (pin.length == 6) {
        _fail();
      }
    }
  }

  Future<void> _submit() async {
    if (pin.length < 4) {
      setState(() => error = 'رمز باید حداقل ۴ رقم باشد');
      return;
    }
    final state = context.read<AppState>();
    if (LockHelpers.verify(pin, state.settings.passwordHash)) {
      widget.onUnlocked();
      return;
    }
    await _fail();
  }

  Future<void> _fail() async {
    setState(() {
      error = 'رمز نادرست است';
      wrongShake = true;
    });
    HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      setState(() {
        pin = '';
        wrongShake = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hasPin =
        state.settings.enablePassword && state.settings.passwordHash.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.titleBack,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 38,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'پولامو',
              style: TextStyle(
                fontFamily: 'Vazir',
                fontSize: 24,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Text(
              'چیکار کردم؟',
              style: TextStyle(
                fontFamily: 'Vazir',
                fontSize: 14,
                color: AppColors.amber,
              ),
            ),
            if (hasPin) ...[
              const SizedBox(height: 34),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                transform: Matrix4.translationValues(wrongShake ? 10 : 0, 0, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    6,
                    (i) => Container(
                      width: 14,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < pin.length ? AppColors.amber : Colors.white24,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 20,
                child: error.isEmpty
                    ? null
                    : Text(
                        error,
                        style: const TextStyle(
                          color: Color(0xFFFFCDD2),
                          fontSize: 12,
                        ),
                      ),
              ),
              const Spacer(),
              _buildPad(),
            ] else ...[
              const Spacer(),
              InkWell(
                onTap: _tryBiometric,
                borderRadius: BorderRadius.circular(48),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.amber, width: 1.8),
                  ),
                  child: const Icon(
                    Icons.fingerprint,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'برای ورود، اثر انگشت خود را لمس کنید',
                style: TextStyle(
                  fontFamily: 'Vazir',
                  fontSize: 14,
                  color: Colors.white70,
                ),
              ),
              const Spacer(),
            ],
            if (state.settings.useFingerprint)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: TextButton.icon(
                  onPressed: _tryBiometric,
                  icon: const Icon(Icons.fingerprint, color: Colors.white70),
                  label: const Text(
                    'ورود با اثر انگشت',
                    style: TextStyle(color: Colors.white70, fontFamily: 'Vazir'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPad() {
    final keys = [
      ['۱', '۲', '۳'],
      ['۴', '۵', '۶'],
      ['۷', '۸', '۹'],
    ];
    return Column(
      children: [
        for (final row in keys)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final k in row)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: InkWell(
                    onTap: () => _press(_toLatin(k)),
                    borderRadius: BorderRadius.circular(40),
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Text(
                        k,
                        style: const TextStyle(
                          fontFamily: 'Vazir',
                          fontSize: 22,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: 64,
                height: 64,
                child: IconButton(
                  tooltip: 'تأیید رمز',
                  icon: Icon(
                    Icons.check_circle_outline,
                    color: pin.length >= 4 ? AppColors.amber : Colors.white24,
                    size: 28,
                  ),
                  onPressed: pin.length >= 4 ? _submit : null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: InkWell(
                onTap: () => _press('0'),
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    '۰',
                    style: TextStyle(
                      fontFamily: 'Vazir',
                      fontSize: 22,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: 64,
                height: 64,
                child: IconButton(
                  tooltip: 'پاک کردن',
                  icon: const Icon(
                    Icons.backspace_outlined,
                    color: Colors.white70,
                    size: 26,
                  ),
                  onPressed: () => setState(() {
                    if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
                  }),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  String _toLatin(String ch) {
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    final i = persian.indexOf(ch);
    return i < 0 ? ch : '$i';
  }
}
