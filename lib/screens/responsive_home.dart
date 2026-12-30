import 'package:material_ui/material_ui.dart';

import '../services/bot_service.dart';
import '../widgets/glass_surface.dart';
import 'chat_screen.dart';
import 'users_screen.dart';

/// Represents a chat target selected in the inbox sidebar when running in
/// laptop/desktop split-pane mode.
class SelectedChatTarget {
  const SelectedChatTarget({
    required this.id,
    required this.title,
    this.username = '',
    this.isGroup = false,
    this.isBot = false,
    this.memberCount = 2,
    this.accentColor = const Color(0xFF4F46E5),
  });

  final String id;
  final String title;
  final String username;
  final bool isGroup;
  final bool isBot;
  final int memberCount;
  final Color accentColor;
}

/// Adaptive root screen that displays:
/// - Single-pane mobile inbox on phones (`width < 820px`)
/// - Two-pane frosted Liquid Glass desktop/laptop layout (`width >= 820px`)
///   with inbox sidebar on the left and active conversation on the right.
class ResponsiveHome extends StatefulWidget {
  const ResponsiveHome({super.key});

  /// Breakpoint separating mobile single-pane and laptop/desktop split-pane.
  static const double desktopBreakpoint = 820;

  @override
  State<ResponsiveHome> createState() => _ResponsiveHomeState();
}

class _ResponsiveHomeState extends State<ResponsiveHome> {
  SelectedChatTarget _selected = SelectedChatTarget(
    id: BotService.agents.first.uid,
    title: BotService.agents.first.name,
    username: BotService.agents.first.username,
    isBot: true,
    accentColor: BotService.agents.first.accentColor,
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < ResponsiveHome.desktopBreakpoint) {
          return const UsersScreen();
        }

        return Scaffold(
          body: GlassBackground(
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1320,
                      maxHeight: 900,
                    ),
                    child: GlassContainer(
                      borderRadius: 28,
                      blurSigma: 26,
                      borderWidth: 1.2,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                Colors.white.withValues(alpha: 0.06),
                                Colors.white.withValues(alpha: 0.02),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.44),
                                Colors.white.withValues(alpha: 0.22),
                              ],
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: (constraints.maxWidth * 0.34).clamp(
                              260.0,
                              350.0,
                            ),
                            child: UsersScreen(
                              embedded: true,
                              selectedChatId: _selected.id,
                              onSelectChat: (target) {
                                setState(() => _selected = target);
                              },
                            ),
                          ),
                          Container(
                            width: 1,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : Colors.white.withValues(alpha: 0.62),
                          ),
                          // Direct keyed switch so messages always open immediately
                          Expanded(
                            child: ChatScreen(
                              key: ValueKey('desktop_${_selected.id}'),
                              embedded: true,
                              peerUid: _selected.id,
                              peerName: _selected.title,
                              peerUsername: _selected.username,
                              isGroup: _selected.isGroup,
                              isBot: _selected.isBot,
                              memberCount: _selected.memberCount,
                              accentColor: _selected.accentColor,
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
      },
    );
  }
}
