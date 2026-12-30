import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bot_service.dart';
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

/// Main inbox screen with Dynamic Island notifications, QR ID modal,
/// All/Unread/Groups/Mentions/Bots filter pills, staggered animations, and bots.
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _islandNotification = IslandNotification(
          senderName: 'QuickBot AI',
          initials: 'QB',
          message: 'Ask me math, coding, science, GK or viva tips!',
          timeLabel: 'now',
          accentColor: const Color(0xFF6366F1),
          onTap: () => _openChat(
            const _InboxItem(
              id: 'bot_quickbot',
              title: 'QuickBot AI',
              subtitle: 'Smart answers',
              initials: 'QB',
              timeLabel: 'now',
              accentColor: Color(0xFF6366F1),
              isBot: true,
            ),
          ),
        );
      });
    });
  }

  Future<void> _loadCurrentUserProfile() async {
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
      // Non-fatal fallback to FirebaseAuth display name.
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
      await FirebaseAuth.instance.signOut();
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
      // Keeps local group visible if Firestore rules aren't configured yet.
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
    setState(() {
      _readIds.add(item.id);
    });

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
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => ChatScreen(
          peerUid: item.id,
          peerName: item.title,
          peerUsername: item.username,
          isGroup: item.isGroup,
          isBot: item.isBot,
          memberCount: item.memberCount,
          accentColor: item.accentColor,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  List<_InboxItem> _buildBotItems() {
    return BotService.agents.map((bot) {
      return _InboxItem(
        id: bot.uid,
        title: bot.name,
        subtitle: bot.tagline,
        initials: bot.initials,
        timeLabel: 'AI',
        accentColor: bot.accentColor,
        isBot: true,
        username: bot.username,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final topPadding = widget.embedded ? 8.0 : MediaQuery.paddingOf(context).top;

    final bodyContent = currentUser == null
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
                          14,
                          topPadding + 168,
                          14,
                          24,
                        ),
                        children: [
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              userItems.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          if (visibleItems.isEmpty)
                            GlassContainer(
                              borderRadius: 24,
                              padding: const EdgeInsets.all(24),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 48,
                                    color: Color(0xFF6366F1),
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    'Nothing in this tab yet',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E1B4B),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...visibleItems.asMap().entries.map((entry) {
                              final index = entry.key;
                              final item = entry.value;
                              return TweenAnimationBuilder<double>(
                                key: ValueKey('${_filter.name}_${item.id}'),
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: Duration(
                                  milliseconds: 240 + (index * 55).clamp(0, 320),
                                ),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, child) {
                                  return Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - value) * 14),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _InboxGlassRow(
                                    item: item,
                                    isSelected: widget.selectedChatId == item.id,
                                    onTap: () => _openChat(item),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),

                      Positioned(
                        top: topPadding + 6,
                        left: 12,
                        right: 12,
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
                            const SizedBox(height: 8),
                            GlassContainer(
                              borderRadius: 24,
                              blurSigma: 26,
                              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                              child: Row(
                                children: [
                                  ShaderMask(
                                    shaderCallback: (bounds) =>
                                        const LinearGradient(
                                          colors: [
                                            Color(0xFF4F46E5),
                                            Color(0xFFEC4899),
                                          ],
                                        ).createShader(bounds),
                                    child: const Icon(
                                      Icons.chat_bubble_rounded,
                                      size: 22,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'QuickChat',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1E1B4B),
                                      ),
                                    ),
                                  ),
                                  _GlassIconCircle(
                                    tooltip: 'My QR Code ID',
                                    icon: Icons.qr_code_2_rounded,
                                    color: const Color(0xFF4F46E5),
                                    onPressed: () => showQrIdSheet(
                                      context,
                                      uid: currentUser.uid,
                                      name: _myName,
                                      email: currentUser.email ?? '',
                                      username: _myUsername,
                                      phoneNumber: _myPhone,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _GlassIconCircle(
                                    tooltip: 'New Group',
                                    icon: Icons.group_add_rounded,
                                    color: const Color(0xFF0891B2),
                                    onPressed: _createGroupDialog,
                                  ),
                                  const SizedBox(width: 6),
                                  _GlassIconCircle(
                                    tooltip: 'Logout',
                                    icon: Icons.logout_rounded,
                                    color: const Color(0xFF312E81),
                                    onPressed: _confirmLogout,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterGlassPill(
                                    label: 'All',
                                    selected: _filter == _InboxFilter.all,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.all,
                                    ),
                                  ),
                                  _FilterGlassPill(
                                    label: 'Unread',
                                    badgeCount: unreadTotal,
                                    color: const Color(0xFFEC4899),
                                    selected: _filter == _InboxFilter.unread,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.unread,
                                    ),
                                  ),
                                  _FilterGlassPill(
                                    label: 'Groups',
                                    color: const Color(0xFF8B5CF6),
                                    selected: _filter == _InboxFilter.groups,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.groups,
                                    ),
                                  ),
                                  _FilterGlassPill(
                                    label: 'Mentions',
                                    color: const Color(0xFF06B6D4),
                                    selected: _filter == _InboxFilter.mentions,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.mentions,
                                    ),
                                  ),
                                  _FilterGlassPill(
                                    label: 'Bots',
                                    color: const Color(0xFF14B8A6),
                                    selected: _filter == _InboxFilter.bots,
                                    onTap: () => setState(
                                      () => _filter = _InboxFilter.bots,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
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
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.65),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        iconSize: 20,
        constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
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
    required this.onTap,
    this.badgeCount = 0,
    this.color = const Color(0xFF4F46E5),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: GlassContainer(
            borderRadius: 999,
            blurSigma: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            borderColor: selected
                ? color.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.78),
            gradient: selected
                ? LinearGradient(
                    colors: [color, color.withValues(alpha: 0.80)],
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: selected
                    ? color.withValues(alpha: 0.28)
                    : const Color(0xFF312E81).withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF1E1B4B),
                  ),
                ),
                if (badgeCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: TextStyle(
                        fontSize: 10,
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
      ),
    );
  }
}

class _InboxGlassRow extends StatelessWidget {
  const _InboxGlassRow({
    required this.item,
    required this.onTap,
    this.isSelected = false,
  });

  final _InboxItem item;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      blurSigma: 20,
      borderColor: isSelected
          ? item.accentColor.withValues(alpha: 0.65)
          : Colors.white.withValues(alpha: 0.78),
      gradient: isSelected
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.88),
                item.accentColor.withValues(alpha: 0.16),
              ],
            )
          : null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        item.accentColor.withValues(alpha: 0.90),
                        item.accentColor.withValues(alpha: 0.55),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    item.initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          if (item.isBot) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: item.accentColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'BOT',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: item.accentColor,
                                ),
                              ),
                            ),
                          ],
                          if (item.isGroup) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.groups_rounded,
                              size: 15,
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
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.timeLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.hasMention)
                          Container(
                            margin: const EdgeInsets.only(right: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF06B6D4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '@',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (item.unreadCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEC4899),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${item.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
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
