import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/navigation.dart';
import 'providers/app_state.dart';
import 'screens/accounts/cash_accounts_screen.dart';
import 'screens/help/help_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/settings/backup_screen.dart';
import 'screens/settings/lock_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/settings/subscription_screen.dart';
import 'screens/splash_screen.dart';
import 'services/subscription_service.dart';
import 'widgets/app_widgets.dart';

/// ریشه برنامه — تم، RTL کامل و مسیرها
class JibimoApp extends StatelessWidget {
  const JibimoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: AppState.instance),
        ChangeNotifierProvider<SubscriptionService>.value(
          value: SubscriptionService.instance,
        ),
      ],
      child: MaterialApp(
        title: 'جیبیمو',
        debugShowCheckedModeBanner: false,
        navigatorKey: appNavigatorKey,
        theme: AppWidgets.theme(),
        locale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR'), Locale('fa')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const SplashScreen(),
          '/lock': (context) => LockScreen(
                onUnlocked: () =>
                    Navigator.of(context).pushReplacementNamed('/home'),
              ),
          '/home': (context) => const HomeScreen(),
          '/help': (context) => const HelpScreen(),
          '/settings': (context) => const SettingsScreen(),
          '/backup': (context) => const BackupScreen(),
          '/cashAccounts': (context) => const CashAccountsScreen(),
          '/subscription': (context) => const SubscriptionScreen(),
          '/paywall': (context) => const SubscriptionScreen(gate: true),
        },
      ),
    );
  }
}
