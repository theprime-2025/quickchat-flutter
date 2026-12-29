import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Ambient luminous gradient backdrop with soft color orbs so frosted glass
/// surfaces (`BackdropFilter`) visibly refract depth and light like iOS glass.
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
              colors: [Color(0xFFEEF2FF), Color(0xFFF5F3FF), Color(0xFFE0F2FE)],
            ),
          ),
        ),
        // Soft ambient orb — top left (indigo-violet)
        Positioned(
          top: -90,
          left: -70,
          child: _AmbientOrb(
            size: 280,
            color: const Color(0xFF6366F1).withValues(alpha: 0.32),
          ),
        ),
        // Soft ambient orb — middle right (cyan-blue)
        Positioned(
          top: 190,
          right: -90,
          child: _AmbientOrb(
            size: 260,
            color: const Color(0xFF38BDF8).withValues(alpha: 0.28),
          ),
        ),
        // Soft ambient orb — bottom left (soft purple-pink)
        Positioned(
          bottom: -80,
          left: -40,
          child: _AmbientOrb(
            size: 270,
            color: const Color(0xFFA855F7).withValues(alpha: 0.24),
          ),
        ),
        // Soft ambient orb — bottom right (royal indigo)
        Positioned(
          bottom: 80,
          right: -50,
          child: _AmbientOrb(
            size: 200,
            color: const Color(0xFF4F46E5).withValues(alpha: 0.20),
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
            (tintColor ?? Colors.white).withValues(alpha: 0.36),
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
                color: const Color(0xFF312E81).withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.55),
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
                color: borderColor ?? Colors.white.withValues(alpha: 0.72),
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
