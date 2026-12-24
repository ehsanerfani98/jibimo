import 'package:flutter/material.dart';

/// نشان رنگی آیکن دسته با پس‌زمینه گرادیانی و آیکن سفید خوانا
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.color,
    this.image,
    this.size = 48,
    this.borderRadius,
    this.elevated = true,
  });

  final Color color;
  final String? image;
  final double size;
  final double? borderRadius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.30);
    final hsl = HSLColor.fromColor(color);
    final lighter = hsl.withLightness((hsl.lightness + 0.08).clamp(0.0, 0.85)).toColor();
    final darker = hsl.withLightness((hsl.lightness - 0.06).clamp(0.12, 1.0)).toColor();
    final iconSize = size * 0.56;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [lighter, darker],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: color.withOpacity(0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: image == null || image!.isEmpty
          ? Icon(Icons.category_outlined, size: iconSize, color: Colors.white)
          : Image.asset(
              'assets/icons/$image.png',
              width: iconSize,
              height: iconSize,
              color: Colors.white,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.category_outlined, size: iconSize, color: Colors.white),
            ),
    );
  }
}
