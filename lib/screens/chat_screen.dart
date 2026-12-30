import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bot_service.dart';
import '../widgets/dynamic_island.dart';
import '../widgets/glass_surface.dart';
import '../widgets/typing_indicator.dart';
import 'users_screen.dart';

class _LocalMessage {
  const _LocalMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timeLabel,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentExt,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String timeLabel;
  final String? attachmentName;
  final String? attachmentSize;
  final String? attachmentExt;
}

/// Real-time 1-to-1, group, and AI bot chat screen with animated message
/// bubbles, 3-dot typing indicator, Dynamic Island pings, rich markdown
/// formatting, @mentions, file attachments, and quick-ask prompt chips.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.peerUid,
    required this.peerName,
    this.peerUsername = '',
    this.isGroup = false,
    this.isBot = false,
    this.memberCount = 2,
    this.accentColor = const Color(0xFF4F46E5),
    this.embedded = false,
  });

  final String peerUid;
  final String peerName;
  final String peerUsername;
  final bool isGroup;
  final bool isBot;
  final int memberCount;
  final Color accentColor;
  final bool embedded;

  /// Generates a deterministic chat room ID regardless of argument order.
  static String buildChatRoomId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return ids.join('_');
  }

  /// Formats raw byte count into readable KB / MB label.
  static String formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return 'File';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  bool _isSending = false;
  bool _isBotTyping = false;
  IslandNotification? _islandNotification;
  Timer? _botTimer;
  int _msgSeq = 0;

  late final String _currentUid;
  late final String _chatRoomId;
  final List<_LocalMessage> _botMessages = [];

  static const List<String> _quickPrompts = [
    '(12 + 8) * 5',
    '20% of 500',
    'Explain OOP',
    'Python example',
    'What is AI?',
    '10 km to miles',
    'GMU viva tips',
    'Current time',
  ];

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid ?? 'local_user';
    _chatRoomId = widget.isGroup
        ? widget.peerUid
        : ChatScreen.buildChatRoomId(_currentUid, widget.peerUid);

    if (widget.isBot) {
      final bot = BotService.findById(widget.peerUid);
      if (bot != null) {
        _botMessages.add(
          _LocalMessage(
            id: 'welcome_${_msgSeq++}',
            senderId: bot.uid,
            senderName: bot.name,
            text: bot.welcomeMessage,
            timeLabel: _formatNow(),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  String _formatNow() {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Sending...';
    final dateTime = timestamp.toDate().toLocal();
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  void _insertMention() {
    final handle = widget.peerUsername.isNotEmpty
        ? widget.peerUsername
        : widget.isGroup
        ? 'everyone'
        : widget.peerName.split(' ').first.toLowerCase();
    final current = _messageController.text;
    final spacer = current.isEmpty || current.endsWith(' ') ? '' : ' ';
    final updated = '$current$spacer@$handle ';
    _messageController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
  }

  Future<void> _pickAndSendAttachment() async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final sizeBytes = file.lengthSync() ?? await file.length();
      await _sendMessage(
        overrideText: 'Shared attachment',
        attachmentName: file.name,
        attachmentSize: ChatScreen.formatFileSize(sizeBytes),
        attachmentExt: file.extension?.toUpperCase() ?? 'FILE',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick file: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _sendMessage({
    String? overrideText,
    String? attachmentName,
    String? attachmentSize,
    String? attachmentExt,
  }) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty && attachmentName == null) return;
    if (_isSending) return;

    if (overrideText == null) _messageController.clear();
    final nowLabel = _formatNow();

    if (widget.isBot) {
      setState(() {
        _botMessages.insert(
          0,
          _LocalMessage(
            id: 'm_${_msgSeq++}',
            senderId: _currentUid,
            senderName: 'You',
            text: text,
            timeLabel: nowLabel,
            attachmentName: attachmentName,
            attachmentSize: attachmentSize,
            attachmentExt: attachmentExt,
          ),
        );
        _isBotTyping = true;
      });

      final reply = attachmentName != null
          ? 'Received file **"$attachmentName"** ($attachmentSize)! Ask me anything about math, coding, science, or your QuickChat project.'
          : BotService.generateReply(widget.peerUid, text);

      _botTimer?.cancel();
      _botTimer = Timer(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        final replyTime = _formatNow();
        setState(() {
          _isBotTyping = false;
          _botMessages.insert(
            0,
            _LocalMessage(
              id: 'm_${_msgSeq++}',
              senderId: widget.peerUid,
              senderName: widget.peerName,
              text: reply,
              timeLabel: replyTime,
            ),
          );
          _islandNotification = IslandNotification(
            senderName: widget.peerName,
            initials: UsersScreen.getInitials(widget.peerName),
            message: reply.replaceAll('**', '').replaceAll('`', ''),
            timeLabel: replyTime,
            accentColor: widget.accentColor,
            isMention: BotService.containsMention(reply, 'you'),
          );
        });
      });
      return;
    }

    setState(() => _isSending = true);

    try {
      final collectionPath = widget.isGroup ? 'groups' : 'chats';
      final roomRef = FirebaseFirestore.instance
          .collection(collectionPath)
          .doc(_chatRoomId);

      await roomRef.set({
        if (!widget.isGroup)
          'participants': [_currentUid, widget.peerUid]..sort(),
        'lastMessage': attachmentName ?? text,
        'lastMessageTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await roomRef.collection('messages').add({
        'senderId': _currentUid,
        'senderName': FirebaseAuth.instance.currentUser?.displayName ?? 'User',
        'receiverId': widget.peerUid,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'attachmentName': ?attachmentName,
        'attachmentSize': ?attachmentSize,
        'attachmentExt': ?attachmentExt,
      });

      if (mounted && text.contains('@')) {
        setState(() {
          _islandNotification = IslandNotification(
            senderName: 'Mention Sent',
            initials: '@',
            message: text,
            timeLabel: nowLabel,
            accentColor: const Color(0xFF06B6D4),
            isMention: true,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Failed to send message: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Widget _buildSubtitle() {
    final label = widget.isBot
        ? (_isBotTyping
              ? 'Thinking...'
              : 'Smart AI • Fast accurate answers')
        : widget.isGroup
        ? 'Group • ${widget.memberCount} members'
        : widget.peerUsername.isNotEmpty
        ? '@${widget.peerUsername}'
        : 'Real-time encrypted chat';
    return Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11.5,
        color: _isBotTyping
            ? widget.accentColor
            : const Color(0xFF475569),
        fontWeight: _isBotTyping ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = widget.embedded ? 8.0 : MediaQuery.paddingOf(context).top;
    final collectionPath = widget.isGroup ? 'groups' : 'chats';

    final content = Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: widget.isBot
                      ? ListView.builder(
                          reverse: true,
                          padding: EdgeInsets.fromLTRB(
                            14,
                            topPadding + 124,
                            14,
                            8,
                          ),
                          itemCount: _botMessages.length +
                              (_isBotTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (_isBotTyping && index == 0) {
                              return TypingIndicatorBubble(
                                label: '${widget.peerName} is thinking',
                                accentColor: widget.accentColor,
                              );
                            }
                            final msg =
                                _botMessages[_isBotTyping ? index - 1 : index];
                            return _AnimatedBubbleEntry(
                              key: ValueKey(msg.id),
                              isMe: msg.senderId == _currentUid,
                              child: _GlassMessageBubble(
                                text: msg.text,
                                senderName: msg.senderName,
                                timeLabel: msg.timeLabel,
                                isMe: msg.senderId == _currentUid,
                                showSender: false,
                                accentColor: widget.accentColor,
                                attachmentName: msg.attachmentName,
                                attachmentSize: msg.attachmentSize,
                                attachmentExt: msg.attachmentExt,
                              ),
                            );
                          },
                        )
                      : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection(collectionPath)
                              .doc(_chatRoomId)
                              .collection('messages')
                              .orderBy('timestamp', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: GlassContainer(
                                    borderRadius: 22,
                                    padding: const EdgeInsets.all(20),
                                    child: Text(
                                      'Unable to load messages: ${snapshot.error}',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final messages = snapshot.data?.docs ?? [];
                            if (messages.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: GlassContainer(
                                    borderRadius: 26,
                                    padding: const EdgeInsets.all(26),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          widget.isGroup
                                              ? Icons.groups_rounded
                                              : Icons.forum_outlined,
                                          size: 52,
                                          color: widget.accentColor,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Say hello to ${widget.peerName}!',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Send messages, @mentions, or attach files.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }

                            return ListView.builder(
                              reverse: true,
                              padding: EdgeInsets.fromLTRB(
                                14,
                                topPadding + 124,
                                14,
                                12,
                              ),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                final doc = messages[index];
                                final data = doc.data();
                                final text = data['text'] as String? ?? '';
                                final senderId =
                                    data['senderId'] as String? ?? '';
                                final senderName =
                                    data['senderName'] as String? ?? 'User';
                                final timestamp =
                                    data['timestamp'] as Timestamp?;
                                final isMe = senderId == _currentUid;

                                return _AnimatedBubbleEntry(
                                  key: ValueKey(doc.id),
                                  isMe: isMe,
                                  child: _GlassMessageBubble(
                                    text: text,
                                    senderName: senderName,
                                    timeLabel: _formatTimestamp(timestamp),
                                    isMe: isMe,
                                    showSender: widget.isGroup && !isMe,
                                    accentColor: widget.accentColor,
                                    attachmentName:
                                        data['attachmentName'] as String?,
                                    attachmentSize:
                                        data['attachmentSize'] as String?,
                                    attachmentExt:
                                        data['attachmentExt'] as String?,
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
                if (widget.isBot)
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _quickPrompts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final prompt = _quickPrompts[index];
                        return GestureDetector(
                          onTap: () => _sendMessage(overrideText: prompt),
                          child: GlassContainer(
                            borderRadius: 999,
                            blurSigma: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: Text(
                              prompt,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: widget.accentColor,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                _GlassMessageInputBar(
                  controller: _messageController,
                  isSending: _isSending,
                  onSend: () => _sendMessage(),
                  onAttach: _pickAndSendAttachment,
                  onMention: _insertMention,
                ),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        if (!widget.embedded)
                          IconButton(
                            tooltip: 'Back',
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 19,
                              color: Color(0xFF1E1B4B),
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          )
                        else
                          const SizedBox(width: 8),
                        Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.accentColor,
                                widget.accentColor.withValues(alpha: 0.65),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 1.3,
                            ),
                          ),
                          child: Text(
                            UsersScreen.getInitials(widget.peerName),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.peerName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E1B4B),
                                ),
                              ),
                              _buildSubtitle(),
                            ],
                          ),
                        ),
                        if (widget.isBot)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: widget.accentColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'SMART AI',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: widget.accentColor,
                              ),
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

    if (widget.embedded) return content;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: GlassBackground(child: content),
    );
  }
}

class _AnimatedBubbleEntry extends StatelessWidget {
  const _AnimatedBubbleEntry({
    super.key,
    required this.isMe,
    required this.child,
  });

  final bool isMe;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, t, inner) {
        final clamped = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset((isMe ? 18 : -18) * (1 - clamped), 10 * (1 - clamped)),
            child: Transform.scale(
              scale: 0.94 + (0.06 * t),
              alignment: isMe ? Alignment.bottomRight : Alignment.bottomLeft,
              child: inner,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _GlassMessageBubble extends StatelessWidget {
  const _GlassMessageBubble({
    required this.text,
    required this.senderName,
    required this.timeLabel,
    required this.isMe,
    required this.showSender,
    required this.accentColor,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentExt,
  });

  final String text;
  final String senderName;
  final String timeLabel;
  final bool isMe;
  final bool showSender;
  final Color accentColor;
  final String? attachmentName;
  final String? attachmentSize;
  final String? attachmentExt;

  TextSpan _buildRichMessage(Color baseColor) {
    // Highlights **bold**, `code`, and @mentions cleanly like ChatGPT/Gemini.
    final regex = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|@[a-zA-Z0-9._]+)');
    final parts = <InlineSpan>[];
    int cursor = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > cursor) {
        parts.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        parts.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        parts.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              backgroundColor: isMe
                  ? Colors.white.withValues(alpha: 0.18)
                  : const Color(0xFFE0E7FF),
              color: isMe ? Colors.white : const Color(0xFF312E81),
            ),
          ),
        );
      } else {
        parts.add(
          TextSpan(
            text: token,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isMe ? const Color(0xFFA5F3FC) : const Color(0xFFDB2777),
            ),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      parts.add(TextSpan(text: text.substring(cursor)));
    }

    return TextSpan(
      style: TextStyle(color: baseColor, fontSize: 14.5, height: 1.35),
      children: parts,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = isMe ? Colors.white : const Color(0xFF0F172A);
    final timeColor = isMe
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFF475569);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.80,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: GlassContainer(
            borderRadius: 20,
            blurSigma: 18,
            borderWidth: 1.1,
            borderColor: isMe
                ? Colors.white.withValues(alpha: 0.42)
                : accentColor.withValues(alpha: 0.28),
            gradient: isMe
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xDD4F46E5), Color(0xD67C3AED)],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.82),
                      Colors.white.withValues(alpha: 0.52),
                    ],
                  ),
            boxShadow: [
              BoxShadow(
                color: isMe
                    ? const Color(0xFF4F46E5).withValues(alpha: 0.20)
                    : const Color(0xFF312E81).withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showSender)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      senderName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                if (attachmentName != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Colors.white.withValues(alpha: 0.16)
                          : const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.insert_drive_file_rounded,
                          size: 22,
                          color: isMe ? Colors.white : const Color(0xFF4F46E5),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                attachmentName!,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '${attachmentExt ?? 'FILE'} • ${attachmentSize ?? ''}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: timeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                Text.rich(_buildRichMessage(textColor)),
                const SizedBox(height: 4),
                Text(
                  timeLabel,
                  style: TextStyle(color: timeColor, fontSize: 10.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassMessageInputBar extends StatelessWidget {
  const _GlassMessageInputBar({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.onAttach,
    required this.onMention,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onMention;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: GlassContainer(
          borderRadius: 32,
          blurSigma: 26,
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Attach file',
                icon: const Icon(
                  Icons.attach_file_rounded,
                  color: Color(0xFF4F46E5),
                  size: 21,
                ),
                onPressed: onAttach,
              ),
              IconButton(
                tooltip: 'Mention user',
                icon: const Icon(
                  Icons.alternate_email_rounded,
                  color: Color(0xFFEC4899),
                  size: 20,
                ),
                onPressed: onMention,
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Ask AI, @mention or type...',
                    filled: false,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4F46E5).withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: isSending ? null : onSend,
                  tooltip: 'Send message',
                  icon: isSending
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
