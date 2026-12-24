import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/money.dart';

/// رنگ‌های برنامه — پالت مدرن و خوانا
class AppColors {
  static const primary = Color(0xFF0F6B52);
  static const primaryDark = Color(0xFF0A4A38);
  static const titleBack = Color(0xFF0B4F3D);
  static const belowTitle = Color(0xFF147A5E);
  static const defaultBack = Color(AppPalette.defaultBack);
  static const barGreen = Color(0xFF1B8A5A);
  static const barRed = Color(0xFFC62828);
  static const lightGreen = Color(0xFFE7F4EF);
  static const lightRed = Color(0xFFFDECEC);
  static const button = Color(0xFF0F6B52);
  static const scaffold = Color(0xFFF3F6F8);
  static const border = Color(0xFFE2E8EC);
  static const textPrimary = Color(0xFF1A2522);
  static const textSecondary = Color(0xFF5E6F6A);
  static const amber = Color(0xFFF5A623);
}

/// عناصر مشترک رابط کاربری
class AppWidgets {
  static ThemeData theme() {
    const textTheme = TextTheme(
      displayLarge: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary),
      displayMedium: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary),
      displaySmall: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary),
      headlineLarge: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w700),
      headlineSmall: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      titleLarge: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary),
      bodyMedium: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary),
      bodySmall: TextStyle(fontFamily: 'Vazir', color: AppColors.textSecondary),
      labelLarge: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontFamily: 'Vazir', color: AppColors.textPrimary, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontFamily: 'Vazir', color: AppColors.textSecondary),
    );

    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Vazir',
      textTheme: textTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.belowTitle,
        onSecondary: Colors.white,
        surface: Colors.white,
        onSurface: AppColors.textPrimary,
        surfaceContainerHighest: AppColors.scaffold,
        error: const Color(0xFFC62828),
      ),
      scaffoldBackgroundColor: AppColors.scaffold,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.titleBack,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Vazir',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 13.5,
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 13.5,
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Vazir',
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Vazir',
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: 'Vazir',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // رنگ خوانای برچسب‌ها و چیپ‌ها در هر دو حالت انتخاب‌شده و انتخاب‌نشده
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.scaffold,
        checkmarkColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        labelStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 12.5,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 12.5,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: AppColors.border),
      ),
      // دکمه‌های سگمنت (در گزارشات و نمودارها) با کنتراست کامل
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return AppColors.primary;
            return Colors.white;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return AppColors.textPrimary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return AppColors.primary;
          }),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: 'Vazir', fontSize: 13, fontWeight: FontWeight.w600),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.titleBack,
        contentTextStyle: const TextStyle(fontFamily: 'Vazir', color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontFamily: 'Vazir',
          fontSize: 16,
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
    return base;
  }

  static TextStyle titleStyle({Color? color, double size = 16}) => TextStyle(
        fontFamily: 'Vazir',
        fontSize: size,
        color: color ?? AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      );

  static TextStyle bodyStyle({Color? color, double size = 13.5}) => TextStyle(
        fontFamily: 'Vazir',
        fontSize: size,
        color: color ?? AppColors.textPrimary,
        height: 1.55,
      );

  static TextStyle captionStyle({Color? color, double size = 11.5}) => TextStyle(
        fontFamily: 'Vazir',
        fontSize: size,
        color: color ?? AppColors.textSecondary,
        height: 1.45,
      );

  /// سایه ملایم استاندارد برای کارت‌های مدرن
  static List<BoxShadow> softShadow({Color? color}) => [
        BoxShadow(
          color: (color ?? Colors.black).withOpacity(0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  /// عنوان بخش با خط سبز مدرن
  static Widget sectionHeader(String title, {Widget? action}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: titleStyle(size: 14.5)),
            ),
            if (action != null) action,
          ],
        ),
      );

  /// کادر جمع مبلغ مدرن
  static Widget sumCard({
    required String title,
    required String value,
    Color? color,
    IconData? icon,
  }) {
    final c = color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: c),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: captionStyle(size: 12, color: AppColors.textSecondary),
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
              value,
              style: TextStyle(
                fontFamily: 'Vazir',
                fontSize: 18.5,
                color: c,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// حالت خالی
  static Widget emptyState({required String message, IconData? icon, Widget? action}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon ?? Icons.inbox_outlined, size: 34, color: AppColors.primary),
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: bodyStyle(color: AppColors.textSecondary, size: 13.5),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[const SizedBox(height: 16), action],
            ],
          ),
        ),
      );

  /// نمایش پیام
  static void snackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'تأیید',
    bool danger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message, style: bodyStyle()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            style: danger
                ? ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC62828))
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// نمایش متن با رنگ مثبت/منفی
  static Widget signedAmount(double value,
      {String unit = '', bool bold = false, double size = 14}) {
    final color = value > 0
        ? const Color(0xFF1B8A5A)
        : value < 0
            ? const Color(0xFFC62828)
            : AppColors.textPrimary;
    final sign = value > 0 ? '+' : value < 0 ? '-' : '';
    return Text(
      '$sign${numberMask(value.abs())}${unit.isEmpty ? '' : ' $unit'}',
      style: TextStyle(
        fontFamily: 'Vazir',
        fontSize: size,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  /// کارت آیکن‌دار مدرن برای منوی گزارشات
  static Widget iconMenuCard({
    required String title,
    required String asset,
    required VoidCallback onTap,
    String? subtitle,
    IconData? iconData,
    Color? accentColor,
  }) {
    final accent = accentColor ?? AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: softShadow(),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [accent.withOpacity(0.16), accent.withOpacity(0.08)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: iconData != null
                  ? Icon(iconData, size: 24, color: accent)
                  : Image.asset(
                      'assets/icons/$asset.png',
                      width: 26,
                      height: 26,
                      color: accent,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.receipt_long, size: 24, color: accent),
                    ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Vazir',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                height: 1.35,
              ),
            ),
            if (subtitle != null) Text(subtitle, style: captionStyle(size: 10.5)),
          ],
        ),
      ),
    );
  }
}
