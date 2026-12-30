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
                      borderRadius: 30,
                      blurSigma: 28,
                      borderWidth: 1.4,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.42),
                          Colors.white.withValues(alpha: 0.22),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E1B4B).withValues(alpha: 0.16),
                          blurRadius: 42,
                          offset: const Offset(0, 18),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.65),
                          blurRadius: 1,
                          offset: const Offset(0, -1),
                        ),
                      ],
                      child: Row(
                        children: [
                          // Left glass sidebar (Inbox, Filters, Bots, Groups, QR)
                          SizedBox(
                            width: 360,
                            child: UsersScreen(
                              embedded: true,
                              selectedChatId: _selected.id,
                              onSelectChat: (target) {
                                setState(() => _selected = target);
                              },
                            ),
                          ),
                          // Subtle translucent vertical glass divider
                          Container(
                            width: 1.2,
                            color: Colors.white.withValues(alpha: 0.62),
                          ),
                          // Right glass workspace (Active Chat / AI Bot / Group)
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: ChatScreen(
                                key: ValueKey(_selected.id),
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
