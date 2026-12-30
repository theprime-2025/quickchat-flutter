import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Calm, static multi-hue ambient backdrop supporting both Light (pastel) and
/// Black/Dark (AMOLED obsidian) themes so frosted glass surfaces stay crisp,
/// elegant, and smooth across Android, iOS, and laptops without busy motion.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            gradient: isDark
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF04050A),
                      Color(0xFF090B16),
                      Color(0xFF050710),
                    ],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFE6ECFF),
                      Color(0xFFF3ECFF),
                      Color(0xFFE3F4FD),
                    ],
                  ),
          ),
        ),
        Positioned(
          top: -90,
          left: -70,
          child: _AmbientOrb(
            size: 300,
            color: isDark
                ? const Color(0xFF4F46E5).withValues(alpha: 0.24)
                : const Color(0xFF6366F1).withValues(alpha: 0.30),
          ),
        ),
        Positioned(
          top: 200,
          right: -95,
          child: _AmbientOrb(
            size: 280,
            color: isDark
                ? const Color(0xFF0891B2).withValues(alpha: 0.18)
                : const Color(0xFF06B6D4).withValues(alpha: 0.24),
          ),
        ),
        Positioned(
          bottom: -85,
          left: -40,
          child: _AmbientOrb(
            size: 280,
            color: isDark
                ? const Color(0xFF9333EA).withValues(alpha: 0.18)
                : const Color(0xFFA855F7).withValues(alpha: 0.20),
          ),
        ),
        child,
      ],
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}

/// Reusable frosted translucent surface inspired by iOS Liquid Glass,
/// automatically adapting between Light glass and Black smoked glass.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 20,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderColor,
    this.borderWidth = 1.1,
    this.gradient,
    this.boxShadow,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? tintColor;
  final Color? borderColor;
  final double borderWidth;
  final Gradient? gradient;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final effectiveGradient =
        gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  (tintColor ?? Colors.white).withValues(alpha: 0.11),
                  (tintColor ?? Colors.white).withValues(alpha: 0.05),
                ]
              : [
                  (tintColor ?? Colors.white).withValues(alpha: 0.72),
                  (tintColor ?? Colors.white).withValues(alpha: 0.36),
                ],
        );

    final effectiveBorder =
        borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.78));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow:
            boxShadow ??
            [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.36)
                    : const Color(0xFF312E81).withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: effectiveGradient,
              border: Border.all(color: effectiveBorder, width: borderWidth),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
