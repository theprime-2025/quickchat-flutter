import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bot_service.dart';
import '../services/theme_controller.dart';
import '../widgets/dynamic_island.dart';
import '../widgets/glass_surface.dart';
import '../widgets/qr_id_sheet.dart';
import 'chat_screen.dart';
import 'responsive_home.dart';

enum _InboxFilter { all, unread, groups, mentions, bots }

class _InboxItem {
  const _InboxItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.initials,
    required this.timeLabel,
    required this.accentColor,
    this.isGroup = false,
    this.isBot = false,
    this.hasMention = false,
    this.unreadCount = 0,
    this.memberCount = 2,
    this.username = '',
  });

  final String id;
  final String title;
  final String subtitle;
  final String initials;
  final String timeLabel;
  final Color accentColor;
  final bool isGroup;
  final bool isBot;
  final bool hasMention;
  final int unreadCount;
  final int memberCount;
  final String username;
}

/// Main inbox screen supporting Light/Black Dark glass theme, Dynamic Island,
/// QR ID, groups, mentions, bots, creator credit, and desktop split-pane mode.
class UsersScreen extends StatefulWidget {
  const UsersScreen({
    super.key,
    this.embedded = false,
    this.selectedChatId,
    this.onSelectChat,
  });

  final bool embedded;
  final String? selectedChatId;
  final ValueChanged<SelectedChatTarget>? onSelectChat;

  /// Computes up to two uppercase initials from a user's display name.
  static String getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';

    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  _InboxFilter _filter = _InboxFilter.all;
  IslandNotification? _islandNotification;
  final Set<String> _readIds = {};
  final List<_InboxItem> _localGroups = [
    const _InboxItem(
      id: 'group_gmu_2026',
      title: 'GM University 2026–27',
      subtitle: 'Priya: @anilkumar awesome glass UI!',
      initials: 'GU',
      timeLabel: '10:15 AM',
      accentColor: Color(0xFF8B5CF6),
      isGroup: true,
      hasMention: true,
      unreadCount: 2,
      memberCount: 6,
    ),
    const _InboxItem(
      id: 'group_dev_team',
      title: 'QuickChat Dev Team',
      subtitle: 'Rohan: Uploaded REPORT.md & screenshots',
      initials: 'QD',
      timeLabel: '09:50 AM',
      accentColor: Color(0xFF14B8A6),
      isGroup: true,
      unreadCount: 1,
      memberCount: 4,
    ),
  ];

  String _myUsername = '';
  String _myPhone = '';
  String _myName = 'QuickChat User';

  @override
  void initState() {
    super.initState();
    _loadCurrentUserProfile();
  }

  Future<void> _loadCurrentUserProfile() async {
    if (!ThemeController.firebaseReady) {
      _myName = ThemeController.localName;
      _myUsername = ThemeController.localUsername;
      _myPhone = ThemeController.localPhone;
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _myName = user.displayName ?? user.email?.split('@').first ?? 'User';
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null && mounted) {
        setState(() {
          _myName = (data['name'] as String?)?.trim().isNotEmpty == true
              ? (data['name'] as String).trim()
              : _myName;
          _myUsername = data['username'] as String? ?? '';
          _myPhone = data['phoneNumber'] as String? ?? '';
        });
      }
    } catch (_) {
      // Non-fatal fallback.
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to sign out of QuickChat?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (shouldLogout == true) {
      if (!ThemeController.firebaseReady) {
        ThemeController.localSignedIn.value = false;
      } else {
        await FirebaseAuth.instance.signOut();
      }
    }
  }

  Future<void> _createGroupDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New Group Chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Group Name',
            hintText: 'e.g. Flutter Study Circle',
            prefixIcon: Icon(Icons.groups_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty || !mounted) return;
    final id = 'group_${DateTime.now().millisecondsSinceEpoch}';

    if (ThemeController.firebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      try {
        await FirebaseFirestore.instance.collection('groups').doc(id).set({
          'groupId': id,
          'name': name,
          'createdBy': user?.uid ?? '',
          'members': [if (user != null) user.uid],
          'lastMessage': 'Group created — start chatting!',
          'lastMessageTime': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Keeps local group visible if Firestore isn't configured.
      }
    }

    final item = _InboxItem(
      id: id,
      title: name,
      subtitle: 'Group created — tap to send a message',
      initials: UsersScreen.getInitials(name),
      timeLabel: 'now',
      accentColor: const Color(0xFFEC4899),
      isGroup: true,
      memberCount: 1,
    );

    setState(() {
      _localGroups.insert(0, item);
      _islandNotification = IslandNotification(
        senderName: name,
        initials: item.initials,
        message: 'New group created! Tap to open.',
        timeLabel: 'now',
        accentColor: item.accentColor,
        onTap: () => _openChat(item),
      );
    });
  }

  void _openChat(_InboxItem item) {
    setState(() => _readIds.add(item.id));

    if (widget.onSelectChat != null) {
      widget.onSelectChat!(
        SelectedChatTarget(
          id: item.id,
          title: item.title,
          username: item.username,
          isGroup: item.isGroup,
          isBot: item.isBot,
          memberCount: item.memberCount,
          accentColor: item.accentColor,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => ChatScreen(
          peerUid: item.id,
          peerName: item.title,
          peerUsername: item.username,
          isGroup: item.isGroup,
          isBot: item.isBot,
          memberCount: item.memberCount,
          accentColor: item.accentColor,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  List<_InboxItem> _buildBotItems() {
    return BotService.agents
        .map(
          (bot) => _InboxItem(
            id: bot.uid,
            title: bot.name,
            subtitle: bot.tagline,
            initials: bot.initials,
            timeLabel: 'AI',
            accentColor: bot.accentColor,
            isBot: true,
            username: bot.username,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? Colors.white : const Color(0xFF1E1B4B);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.68)
        : const Color(0xFF475569);
    final topPadding = widget.embedded ? 8.0 : MediaQuery.paddingOf(context).top;
    final firebaseReady = ThemeController.firebaseReady;
    final currentUser = firebaseReady ? FirebaseAuth.instance.currentUser : null;
    final myUid = firebaseReady
        ? (currentUser?.uid ?? ThemeController.localUid)
        : ThemeController.localUid;
    final myEmail = firebaseReady
        ? (currentUser?.email ?? '')
        : ThemeController.localEmail;

    Widget buildInbox(List<_InboxItem> userItems) {
      final botItems = _buildBotItems();
      final allItems = [
        ...botItems,
        ..._localGroups.map((g) {
          final isRead = _readIds.contains(g.id);
          return _InboxItem(
            id: g.id,
            title: g.title,
            subtitle: g.subtitle,
            initials: g.initials,
            timeLabel: g.timeLabel,
            accentColor: g.accentColor,
            isGroup: g.isGroup,
            hasMention: g.hasMention,
            unreadCount: isRead ? 0 : g.unreadCount,
            memberCount: g.memberCount,
          );
        }),
        ...userItems,
      ];

      final unreadTotal = allItems.fold<int>(
        0,
        (total, item) => total + item.unreadCount,
      );

      final visibleItems = allItems.where((item) {
        switch (_filter) {
          case _InboxFilter.all:
            return true;
          case _InboxFilter.unread:
            return item.unreadCount > 0;
          case _InboxFilter.groups:
            return item.isGroup;
          case _InboxFilter.mentions:
            return item.hasMention;
          case _InboxFilter.bots:
            return item.isBot;
        }
      }).toList();

      return Stack(
        children: [
                  ListView(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      topPadding + 158,
                      12,
                      24,
                    ),
                    children: [
                      if (visibleItems.isEmpty)
                        GlassContainer(
                          borderRadius: 22,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.inbox_outlined,
                                size: 42,
                                color: Color(0xFF6366F1),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Nothing in this tab yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: headingColor,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...visibleItems.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _InboxGlassRow(
                              item: item,
                              isSelected: widget.selectedChatId == item.id,
                              isDark: isDark,
                              onTap: () => _openChat(item),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      // Highlighted Creator Credit Card
                      GlassContainer(
                        borderRadius: 18,
                        blurSigma: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              size: 16,
                              color: Color(0xFF6366F1),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: RichText(
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: subColor,
                                  ),
                                  children: [
                                    const TextSpan(text: 'By '),
                                    TextSpan(
                                      text: 'Anil Kumar L',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: headingColor,
                                      ),
                                    ),
                                    const TextSpan(text: ' • '),
                                    TextSpan(
                                      text: '@the_pri_me',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFFF472B6)
                                            : const Color(0xFFDB2777),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Top Floating Dynamic Island + Header + Filters
                  Positioned(
                    top: topPadding + 4,
                    left: 10,
                    right: 10,
                    child: Column(
                      children: [
                        DynamicIslandBanner(
                          notification: _islandNotification,
                          unreadTotal: unreadTotal,
                          onDismiss: () {
                            if (mounted) {
                              setState(() => _islandNotification = null);
                            }
                          },
                        ),
                        const SizedBox(height: 6),
                        GlassContainer(
                          borderRadius: 22,
                          blurSigma: 24,
                          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.chat_bubble_rounded,
                                size: 20,
                                color: Color(0xFF6366F1),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'QuickChat',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: headingColor,
                                  ),
                                ),
                              ),
                              _GlassIconCircle(
                                tooltip: isDark ? 'Light theme' : 'Black theme',
                                icon: isDark
                                    ? Icons.light_mode_rounded
                                    : Icons.dark_mode_rounded,
                                color: isDark
                                    ? const Color(0xFFFDE047)
                                    : const Color(0xFF312E81),
                                isDark: isDark,
                                onPressed: ThemeController.toggleTheme,
                              ),
                              const SizedBox(width: 4),
                              _GlassIconCircle(
                                tooltip: 'My QR Code ID',
                                icon: Icons.qr_code_2_rounded,
                                color: const Color(0xFF6366F1),
                                isDark: isDark,
                                onPressed: () => showQrIdSheet(
                                  context,
                                  uid: myUid,
                                  name: _myName,
                                  email: myEmail,
                                  username: _myUsername,
                                  phoneNumber: _myPhone,
                                ),
                              ),
                              const SizedBox(width: 4),
                              _GlassIconCircle(
                                tooltip: 'New Group',
                                icon: Icons.group_add_rounded,
                                color: const Color(0xFF06B6D4),
                                isDark: isDark,
                                onPressed: _createGroupDialog,
                              ),
                              const SizedBox(width: 4),
                              _GlassIconCircle(
                                tooltip: 'Logout',
                                icon: Icons.logout_rounded,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF312E81),
                                isDark: isDark,
                                onPressed: _confirmLogout,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterGlassPill(
                                label: 'All',
                                isDark: isDark,
                                selected: _filter == _InboxFilter.all,
                                onTap: () =>
                                    setState(() => _filter = _InboxFilter.all),
                              ),
                              _FilterGlassPill(
                                label: 'Unread',
                                badgeCount: unreadTotal,
                                color: const Color(0xFFEC4899),
                                isDark: isDark,
                                selected: _filter == _InboxFilter.unread,
                                onTap: () => setState(
                                  () => _filter = _InboxFilter.unread,
                                ),
                              ),
                              _FilterGlassPill(
                                label: 'Groups',
                                color: const Color(0xFF8B5CF6),
                                isDark: isDark,
                                selected: _filter == _InboxFilter.groups,
                                onTap: () => setState(
                                  () => _filter = _InboxFilter.groups,
                                ),
                              ),
                              _FilterGlassPill(
                                label: 'Mentions',
                                color: const Color(0xFF06B6D4),
                                isDark: isDark,
                                selected: _filter == _InboxFilter.mentions,
                                onTap: () => setState(
                                  () => _filter = _InboxFilter.mentions,
                                ),
                              ),
                              _FilterGlassPill(
                                label: 'Bots',
                                color: const Color(0xFF14B8A6),
                                isDark: isDark,
                                selected: _filter == _InboxFilter.bots,
                                onTap: () =>
                                    setState(() => _filter = _InboxFilter.bots),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
    }

    final bodyContent = !firebaseReady
        ? buildInbox(const [
            _InboxItem(
              id: 'uid_priya',
              title: 'Priya Sharma',
              subtitle: '@priya_s • Preview contact',
              initials: 'PS',
              timeLabel: '10:12 AM',
              accentColor: Color(0xFF4F46E5),
              username: 'priya_s',
            ),
            _InboxItem(
              id: 'uid_aarav',
              title: 'Aarav Rao',
              subtitle: '@aarav_rao • Preview contact',
              initials: 'AR',
              timeLabel: '09:45 AM',
              accentColor: Color(0xFF0EA5E9),
              username: 'aarav_rao',
            ),
          ])
        : currentUser == null
        ? const Center(child: Text('Not signed in.'))
        : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .orderBy('name')
                .snapshots(),
            builder: (context, snapshot) {
              final userItems = (snapshot.data?.docs ?? [])
                  .where((doc) {
                    final uid = doc.data()['uid'] as String? ?? doc.id;
                    return uid != currentUser.uid;
                  })
                  .map((doc) {
                    final data = doc.data();
                    final peerUid = data['uid'] as String? ?? doc.id;
                    final peerName =
                        (data['name'] as String?)?.trim().isNotEmpty == true
                        ? (data['name'] as String).trim()
                        : 'Unnamed User';
                    final handle = data['username'] as String? ?? '';
                    final email = data['email'] as String? ?? '';
                    return _InboxItem(
                      id: peerUid,
                      title: peerName,
                      subtitle: handle.isNotEmpty ? '@$handle' : email,
                      initials: UsersScreen.getInitials(peerName),
                      timeLabel: 'Tap',
                      accentColor: const Color(0xFF4F46E5),
                      username: handle,
                    );
                  })
                  .toList();
              return buildInbox(userItems);
            },
          );

    if (widget.embedded) return bodyContent;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: GlassBackground(child: bodyContent),
    );
  }
}

class _GlassIconCircle extends StatelessWidget {
  const _GlassIconCircle({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.isDark,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark
          ? Colors.white.withValues(alpha: 0.10)
          : Colors.white.withValues(alpha: 0.65),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        iconSize: 18,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        icon: Icon(icon, color: color),
        onPressed: onPressed,
      ),
    );
  }
}

class _FilterGlassPill extends StatelessWidget {
  const _FilterGlassPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.badgeCount = 0,
    this.color = const Color(0xFF4F46E5),
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final int badgeCount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: GlassContainer(
          borderRadius: 999,
          blurSigma: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          borderColor: selected ? color.withValues(alpha: 0.60) : null,
          gradient: selected
              ? LinearGradient(colors: [color, color.withValues(alpha: 0.85)])
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white
                      : (isDark ? Colors.white : const Color(0xFF1E1B4B)),
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : color,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: selected ? color : Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InboxGlassRow extends StatelessWidget {
  const _InboxGlassRow({
    required this.item,
    required this.onTap,
    required this.isDark,
    this.isSelected = false,
  });

  final _InboxItem item;
  final VoidCallback onTap;
  final bool isDark;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = isDark
        ? Colors.white.withValues(alpha: 0.66)
        : const Color(0xFF475569);

    return GlassContainer(
      borderRadius: 20,
      blurSigma: 18,
      borderColor: isSelected ? item.accentColor.withValues(alpha: 0.72) : null,
      gradient: isSelected
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      item.accentColor.withValues(alpha: 0.30),
                      Colors.white.withValues(alpha: 0.08),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.90),
                      item.accentColor.withValues(alpha: 0.16),
                    ],
            )
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: item.accentColor.withValues(alpha: 0.88),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.65),
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    item.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: titleColor,
                              ),
                            ),
                          ),
                          if (item.isBot) ...[
                            const SizedBox(width: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: item.accentColor.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'BOT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : item.accentColor,
                                ),
                              ),
                            ),
                          ],
                          if (item.isGroup) ...[
                            const SizedBox(width: 5),
                            Icon(
                              Icons.groups_rounded,
                              size: 14,
                              color: item.accentColor,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: subColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.timeLabel,
                      style: TextStyle(fontSize: 10.5, color: subColor),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.hasMention)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF06B6D4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '@',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (item.unreadCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEC4899),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${item.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
