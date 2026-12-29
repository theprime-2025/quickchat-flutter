import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Vibrant multi-hue ambient gradient backdrop with soft color orbs so frosted
/// glass surfaces (`BackdropFilter`) refract rich color and depth like iOS glass.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE0E7FF),
                Color(0xFFF3E8FF),
                Color(0xFFE0F2FE),
                Color(0xFFFCE7F3),
              ],
            ),
          ),
        ),
        // Top-left indigo orb
        Positioned(
          top: -90,
          left: -70,
          child: _AmbientOrb(
            size: 290,
            color: const Color(0xFF6366F1).withValues(alpha: 0.36),
          ),
        ),
        // Top-right pink-magenta orb
        Positioned(
          top: -40,
          right: -80,
          child: _AmbientOrb(
            size: 240,
            color: const Color(0xFFEC4899).withValues(alpha: 0.24),
          ),
        ),
        // Mid-right cyan orb
        Positioned(
          top: 210,
          right: -95,
          child: _AmbientOrb(
            size: 270,
            color: const Color(0xFF06B6D4).withValues(alpha: 0.30),
          ),
        ),
        // Bottom-left violet orb
        Positioned(
          bottom: -90,
          left: -50,
          child: _AmbientOrb(
            size: 280,
            color: const Color(0xFFA855F7).withValues(alpha: 0.28),
          ),
        ),
        // Bottom-right emerald-teal orb
        Positioned(
          bottom: 60,
          right: -60,
          child: _AmbientOrb(
            size: 220,
            color: const Color(0xFF14B8A6).withValues(alpha: 0.24),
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

/// Reusable frosted translucent surface inspired by iOS Liquid Glass.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 22,
    this.padding,
    this.margin,
    this.tintColor,
    this.borderColor,
    this.borderWidth = 1.2,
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
    final radius = BorderRadius.circular(borderRadius);
    final effectiveGradient =
        gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            (tintColor ?? Colors.white).withValues(alpha: 0.68),
            (tintColor ?? Colors.white).withValues(alpha: 0.34),
          ],
        );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow:
            boxShadow ??
            [
              BoxShadow(
                color: const Color(0xFF312E81).withValues(alpha: 0.09),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.60),
                blurRadius: 1,
                offset: const Offset(0, -1),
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
              border: Border.all(
                color: borderColor ?? Colors.white.withValues(alpha: 0.78),
                width: borderWidth,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
