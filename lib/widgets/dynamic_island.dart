import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Represents an incoming message notification displayed inside the
/// animated Dynamic Island pill.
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

/// Animated iOS-style Dynamic Island notification pill.
/// Sits compact when idle and smoothly expands to display live incoming
/// messages, mentions, or bot replies with timestamp and tap-to-open action.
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
    final active = widget.notification;
    final expanded = active != null;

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
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutBack,
          width: expanded ? 330 : (widget.unreadTotal > 0 ? 156 : 112),
          height: expanded ? 62 : 28,
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? 12 : 10,
            vertical: expanded ? 8 : 4,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF09090B).withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(expanded ? 30 : 20),
            border: Border.all(
              color: expanded
                  ? active.accentColor.withValues(alpha: 0.65)
                  : Colors.white.withValues(alpha: 0.14),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: expanded
                    ? active.accentColor.withValues(alpha: 0.35)
                    : Colors.black.withValues(alpha: 0.25),
                blurRadius: expanded ? 22 : 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: expanded
                ? Row(
                    key: ValueKey('${active.senderName}_${active.timeLabel}'),
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              active.accentColor,
                              active.accentColor.withValues(alpha: 0.72),
                            ],
                          ),
                        ),
                        child: Text(
                          active.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
                                      fontSize: 13,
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
                                      borderRadius: BorderRadius.circular(8),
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
                                color: Colors.white.withValues(alpha: 0.78),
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
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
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
                              ? const Color(0xFF22C55E)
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
                            color: Colors.white.withValues(alpha: 0.90),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
