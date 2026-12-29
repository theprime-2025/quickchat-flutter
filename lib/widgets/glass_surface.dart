import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Vibrant multi-hue ambient gradient backdrop with smoothly drifting color
/// orbs so frosted glass surfaces (`BackdropFilter`) breathe and refract
/// living depth like Apple's Liquid Glass.
class GlassBackground extends StatefulWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  State<GlassBackground> createState() => _GlassBackgroundState();
}

class _GlassBackgroundState extends State<GlassBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value * 2 * math.pi;
            final dx1 = math.sin(t) * 24;
            final dy1 = math.cos(t) * 18;
            final dx2 = math.cos(t * 0.9) * 22;
            final dy2 = math.sin(t * 0.9) * 26;
            final dx3 = math.sin(t * 0.7 + 1.1) * 28;
            final dy3 = math.cos(t * 0.7 + 1.1) * 16;

            return Stack(
              children: [
                Positioned(
                  top: -90 + dy1,
                  left: -70 + dx1,
                  child: _AmbientOrb(
                    size: 290,
                    color: const Color(0xFF6366F1).withValues(alpha: 0.38),
                  ),
                ),
                Positioned(
                  top: -40 - dy2,
                  right: -80 + dx2,
                  child: _AmbientOrb(
                    size: 250,
                    color: const Color(0xFFEC4899).withValues(alpha: 0.25),
                  ),
                ),
                Positioned(
                  top: 210 + dy2,
                  right: -95 - dx1,
                  child: _AmbientOrb(
                    size: 270,
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.32),
                  ),
                ),
                Positioned(
                  bottom: -90 + dy3,
                  left: -50 + dx3,
                  child: _AmbientOrb(
                    size: 280,
                    color: const Color(0xFFA855F7).withValues(alpha: 0.28),
                  ),
                ),
                Positioned(
                  bottom: 60 - dy1,
                  right: -60 + dx2,
                  child: _AmbientOrb(
                    size: 220,
                    color: const Color(0xFF14B8A6).withValues(alpha: 0.25),
                  ),
                ),
              ],
            );
          },
        ),
        widget.child,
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
