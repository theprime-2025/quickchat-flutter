import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'glass_surface.dart';

/// Frosted glass typing indicator bubble with 3 smoothly bouncing dots
/// displayed while an AI bot is preparing its answer.
class TypingIndicatorBubble extends StatefulWidget {
  const TypingIndicatorBubble({
    super.key,
    required this.label,
    this.accentColor = const Color(0xFF6366F1),
  });

  final String label;
  final Color accentColor;

  @override
  State<TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassContainer(
          borderRadius: 20,
          blurSigma: 18,
          borderColor: widget.accentColor.withValues(alpha: 0.34),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: widget.accentColor,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (index) {
                      final phase = (_controller.value * 2 * math.pi) -
                          (index * 0.85);
                      final offsetY = -math.max(0.0, math.sin(phase)) * 5.0;
                      final opacity = 0.45 +
                          (math.max(0.0, math.sin(phase)) * 0.55);
                      return Transform.translate(
                        offset: Offset(0, offsetY),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2.2),
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accentColor.withValues(alpha: opacity),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
