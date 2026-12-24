import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../widgets/app_widgets.dart';

/// صفحه شروع — مقداردهی پایگاه داده و هدایت به قفل یا خانه
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      final state = context.read<AppState>();
      await state.init();
      if (!mounted) return;
      final locked = state.isLocked;
      Navigator.of(context).pushReplacementNamed(locked ? '/lock' : '/home');
    } catch (e) {
      if (mounted) setState(() => error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.titleBack,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.account_balance_wallet, color: Colors.white, size: 46),
            ),
            const SizedBox(height: 18),
            const Text(
              'پولامو',
              style: TextStyle(
                fontFamily: 'Vazir',
                fontSize: 28,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'چیکار کردم؟',
              style: TextStyle(fontFamily: 'Vazir', fontSize: 15, color: AppColors.amber),
            ),
            const SizedBox(height: 26),
            if (error == null)
              const CircularProgressIndicator(color: Colors.white70, strokeWidth: 2)
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'خطا در راه‌اندازی: $error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Vazir', color: Color(0xFFFFCDD2), fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
