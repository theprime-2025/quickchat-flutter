import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Incoming message notification payload for [DynamicIslandBanner].
class IslandNotification {
  const IslandNotification({
    required this.senderName,
    required this.initials,
    required this.message,
    required this.timeLabel,
    this.accentColor = const Color(0xFF6366F1),
    this.isMention = false,
    this.onTap,
  });

  final String senderName;
  final String initials;
  final String message;
  final String timeLabel;
  final Color accentColor;
  final bool isMention;
  final VoidCallback? onTap;
}

/// Calm, translucent Liquid Glass Dynamic Island notification pill supporting
/// both Light and Black/Dark themes with smooth `easeOutCubic` motion.
class DynamicIslandBanner extends StatefulWidget {
  const DynamicIslandBanner({
    super.key,
    required this.notification,
    this.unreadTotal = 0,
    this.onDismiss,
  });

  final IslandNotification? notification;
  final int unreadTotal;
  final VoidCallback? onDismiss;

  @override
  State<DynamicIslandBanner> createState() => _DynamicIslandBannerState();
}

class _DynamicIslandBannerState extends State<DynamicIslandBanner> {
  Timer? _autoDismissTimer;

  @override
  void didUpdateWidget(covariant DynamicIslandBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.notification != oldWidget.notification &&
        widget.notification != null) {
      _autoDismissTimer?.cancel();
      _autoDismissTimer = Timer(const Duration(seconds: 4), () {
        widget.onDismiss?.call();
      });
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = widget.notification;
    final expanded = active != null;
    final radius = BorderRadius.circular(expanded ? 28 : 20);

    return Center(
      child: GestureDetector(
        onTap: () {
          if (expanded) {
            active.onTap?.call();
            widget.onDismiss?.call();
          }
        },
        onHorizontalDragEnd: (_) => widget.onDismiss?.call(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          width: expanded ? 330 : (widget.unreadTotal > 0 ? 150 : 114),
          height: expanded ? 60 : 28,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.42)
                    : const Color(0xFF1E1B4B).withValues(alpha: 0.14),
                blurRadius: expanded ? 20 : 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: expanded ? 12 : 10,
                  vertical: expanded ? 8 : 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: expanded
                        ? [
                            const Color(0xFF0F172A).withValues(alpha: 0.56),
                            active.accentColor.withValues(alpha: 0.34),
                          ]
                        : isDark
                        ? [
                            Colors.white.withValues(alpha: 0.14),
                            Colors.white.withValues(alpha: 0.06),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.52),
                            const Color(0xFF312E81).withValues(alpha: 0.20),
                          ],
                  ),
                  border: Border.all(
                    color: expanded
                        ? Colors.white.withValues(alpha: 0.45)
                        : isDark
                        ? Colors.white.withValues(alpha: 0.20)
                        : Colors.white.withValues(alpha: 0.72),
                    width: 1.1,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: expanded
                      ? Row(
                          key: ValueKey(
                            '${active.senderName}_${active.timeLabel}',
                          ),
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active.accentColor.withValues(
                                  alpha: 0.90,
                                ),
                              ),
                              child: Text(
                                active.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          active.senderName,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (active.isMention) ...[
                                        const SizedBox(width: 5),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEC4899),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Text(
                                            '@',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    active.message,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.88,
                                      ),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              active.timeLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          key: const ValueKey('idle_island'),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: widget.unreadTotal > 0
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF6366F1),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                widget.unreadTotal > 0
                                    ? '${widget.unreadTotal} unread'
                                    : 'QuickChat',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1E1B4B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
