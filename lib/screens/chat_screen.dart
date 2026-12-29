import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/glass_surface.dart';
import 'users_screen.dart';

/// Real-time 1-to-1 messaging screen with iOS-style translucent Liquid Glass
/// floating header, bubbles, and input bar backed by Cloud Firestore.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.peerUid, required this.peerName});

  final String peerUid;
  final String peerName;

  /// Generates a deterministic chat room ID regardless of argument order.
  static String buildChatRoomId(String uid1, String uid2) {
    final ids = [uid1, uid2]..sort();
    return ids.join('_');
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  bool _isSending = false;

  late final String _currentUid;
  late final String _chatRoomId;

  @override
  void initState() {
    super.initState();
    _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _chatRoomId = ChatScreen.buildChatRoomId(_currentUid, widget.peerUid);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Sending...';
    final dateTime = timestamp.toDate().toLocal();
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || _currentUid.isEmpty) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final chatRoomRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(_chatRoomId);

      await chatRoomRef.set({
        'participants': [_currentUid, widget.peerUid]..sort(),
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await chatRoomRef.collection('messages').add({
        'senderId': _currentUid,
        'receiverId': widget.peerUid,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });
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

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, topPadding + 8, 12, 0),
          child: GlassContainer(
            borderRadius: 24,
            blurSigma: 24,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 19,
                    color: Color(0xFF1E1B4B),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF6366F1).withValues(alpha: 0.25),
                        const Color(0xFF38BDF8).withValues(alpha: 0.22),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    UsersScreen.getInitials(widget.peerName),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E1B4B),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.peerName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E1B4B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: GlassBackground(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .doc(_chatRoomId)
                    .collection('messages')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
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
                                Icons.forum_outlined,
                                size: 52,
                                color: Colors.indigo.withValues(alpha: 0.7),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Say hello to ${widget.peerName}!',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Messages appear here in real time.',
                                style: TextStyle(color: Color(0xFF475569)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    reverse: true,
                    padding: EdgeInsets.fromLTRB(14, topPadding + 88, 14, 14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final data = messages[index].data();
                      final text = data['text'] as String? ?? '';
                      final senderId = data['senderId'] as String? ?? '';
                      final timestamp = data['timestamp'] as Timestamp?;
                      final isMe = senderId == _currentUid;

                      return _GlassMessageBubble(
                        text: text,
                        timeLabel: _formatTimestamp(timestamp),
                        isMe: isMe,
                      );
                    },
                  );
                },
              ),
            ),
            _GlassMessageInputBar(
              controller: _messageController,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassMessageBubble extends StatelessWidget {
  const _GlassMessageBubble({
    required this.text,
    required this.timeLabel,
    required this.isMe,
  });

  final String text;
  final String timeLabel;
  final bool isMe;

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
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: GlassContainer(
            borderRadius: 20,
            blurSigma: 18,
            borderWidth: 1.1,
            borderColor: isMe
                ? Colors.white.withValues(alpha: 0.38)
                : Colors.white.withValues(alpha: 0.80),
            gradient: isMe
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF4F46E5).withValues(alpha: 0.86),
                      const Color(0xFF3730A3).withValues(alpha: 0.82),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.76),
                      Colors.white.withValues(alpha: 0.46),
                    ],
                  ),
            boxShadow: [
              BoxShadow(
                color: isMe
                    ? const Color(0xFF312E81).withValues(alpha: 0.18)
                    : const Color(0xFF312E81).withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            padding: const EdgeInsets.fromLTRB(15, 10, 15, 8),
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: TextStyle(color: textColor, fontSize: 15, height: 1.3),
                ),
                const SizedBox(height: 4),
                Text(
                  timeLabel,
                  style: TextStyle(color: timeColor, fontSize: 11),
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
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: GlassContainer(
          borderRadius: 32,
          blurSigma: 26,
          padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF4F46E5).withValues(alpha: 0.94),
                      const Color(0xFF3730A3).withValues(alpha: 0.96),
                    ],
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
