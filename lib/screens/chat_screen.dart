import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../services/bot_service.dart';
import '../services/theme_controller.dart';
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
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.isLiveLocation = false,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String timeLabel;
  final String? attachmentName;
  final String? attachmentSize;
  final String? attachmentExt;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool isLiveLocation;
}

/// Real-time 1-to-1, group, and AI bot chat screen with Light/Black Dark glass
/// theming, real-time GPS location sharing (`geolocator`), file attachments,
/// @mentions, calm micro-transitions, and desktop split-pane compatibility.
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

  /// Formats GPS coordinates into a clean 5-decimal string.
  static String formatCoordinates(double lat, double lng) {
    return '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  bool _isSending = false;
  bool _isBotTyping = false;
  bool _isSharingLiveLocation = false;
  String? _locationError;
  Position? _lastLivePosition;
  StreamSubscription<Position>? _positionSubscription;
  IslandNotification? _islandNotification;
  Timer? _botTimer;
  int _msgSeq = 0;

  late final String _currentUid;
  late final String _chatRoomId;
  final List<_LocalMessage> _localMessages = [];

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
    _currentUid = ThemeController.firebaseReady
        ? (FirebaseAuth.instance.currentUser?.uid ?? ThemeController.localUid)
        : ThemeController.localUid;
    _chatRoomId = widget.isGroup
        ? widget.peerUid
        : ChatScreen.buildChatRoomId(_currentUid, widget.peerUid);

    if (widget.isBot) {
      final bot = BotService.findById(widget.peerUid);
      if (bot != null) {
        _localMessages.add(
          _LocalMessage(
            id: 'welcome_${_msgSeq++}',
            senderId: bot.uid,
            senderName: bot.name,
            text: bot.welcomeMessage,
            timeLabel: _formatNow(),
          ),
        );
      }
    } else if (!ThemeController.firebaseReady) {
      _localMessages.add(
        _LocalMessage(
          id: 'preview_${_msgSeq++}',
          senderId: widget.isGroup ? 'uid_priya' : widget.peerUid,
          senderName: widget.isGroup ? 'Priya Sharma' : widget.peerName,
          text: widget.isGroup
              ? '@${ThemeController.localUsername} welcome to **${widget.peerName}**! (Local preview — add Firebase config for live cloud sync.)'
              : 'Hi! Send a message, file attachment, or live GPS location pin.',
          timeLabel: _formatNow(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    _positionSubscription?.cancel();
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

  Future<void> _toggleLiveLocationSharing() async {
    if (_isSharingLiveLocation) {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      if (mounted) {
        setState(() {
          _isSharingLiveLocation = false;
          _locationError = null;
        });
      }
      return;
    }

    setState(() => _locationError = null);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationError =
              'Location services are disabled. Enable GPS to share live location.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationError =
              'Location permission denied. Allow access in device/browser settings.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _isSharingLiveLocation = true;
        _lastLivePosition = pos;
      });

      await _sendMessage(
        overrideText: 'Live location shared',
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy,
        isLiveLocation: true,
      );

      // Stream live GPS updates whenever the user moves >= 15 meters
      _positionSubscription?.cancel();
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 15,
            ),
          ).listen(
            (updated) {
              if (!mounted) return;
              setState(() => _lastLivePosition = updated);
              if (!widget.isBot && ThemeController.firebaseReady) {
                final col = widget.isGroup ? 'groups' : 'chats';
                FirebaseFirestore.instance
                    .collection(col)
                    .doc(_chatRoomId)
                    .set({
                      'liveLocation': {
                        'senderId': _currentUid,
                        'latitude': updated.latitude,
                        'longitude': updated.longitude,
                        'accuracy': updated.accuracy,
                        'updatedAt': FieldValue.serverTimestamp(),
                      },
                    }, SetOptions(merge: true));
              }
            },
            onError: (Object err) {
              if (mounted) {
                setState(() {
                  _locationError = 'Live location stream error: $err';
                  _isSharingLiveLocation = false;
                });
              }
            },
          );
    } catch (e) {
      if (mounted) {
        setState(() {
          _locationError = 'Unable to retrieve GPS location: $e';
          _isSharingLiveLocation = false;
        });
      }
    }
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
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    bool isLiveLocation = false,
  }) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty && attachmentName == null && latitude == null) return;
    if (_isSending) return;

    if (overrideText == null) _messageController.clear();
    final nowLabel = _formatNow();

    if (widget.isBot || !ThemeController.firebaseReady) {
      setState(() {
        _localMessages.insert(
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
            latitude: latitude,
            longitude: longitude,
            accuracyMeters: accuracyMeters,
            isLiveLocation: isLiveLocation,
          ),
        );
        _isBotTyping = true;
      });

      final reply = latitude != null && longitude != null
          ? 'Live location pinned at **${ChatScreen.formatCoordinates(latitude, longitude)}** (±${accuracyMeters?.toStringAsFixed(0) ?? '0'}m).'
          : attachmentName != null
          ? 'Received file **"$attachmentName"** ($attachmentSize)!'
          : BotService.generateReply(widget.peerUid, text);

      _botTimer?.cancel();
      _botTimer = Timer(const Duration(milliseconds: 520), () {
        if (!mounted) return;
        final replyTime = _formatNow();
        setState(() {
          _isBotTyping = false;
          _localMessages.insert(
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
        'lastMessage': latitude != null
            ? 'Live location (${ChatScreen.formatCoordinates(latitude, longitude!)})'
            : (attachmentName ?? text),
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
        'latitude': ?latitude,
        'longitude': ?longitude,
        'accuracyMeters': ?accuracyMeters,
        if (isLiveLocation) 'isLiveLocation': true,
      });

      if (mounted && (text.contains('@') || isLiveLocation)) {
        setState(() {
          _islandNotification = IslandNotification(
            senderName: isLiveLocation ? 'Live Location' : 'Mention Sent',
            initials: isLiveLocation ? 'GPS' : '@',
            message: isLiveLocation
                ? ChatScreen.formatCoordinates(latitude!, longitude!)
                : text,
            timeLabel: nowLabel,
            accentColor: isLiveLocation
                ? const Color(0xFF10B981)
                : const Color(0xFF06B6D4),
            isMention: !isLiveLocation,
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
      if (mounted) setState(() => _isSending = false);
    }
  }

  Widget _buildSubtitle(bool isDark) {
    final label = widget.isBot
        ? (_isBotTyping ? 'Thinking...' : 'Smart AI • Fast accurate answers')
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
            : (isDark
                  ? Colors.white.withValues(alpha: 0.65)
                  : const Color(0xFF475569)),
        fontWeight: _isBotTyping ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor = isDark ? Colors.white : const Color(0xFF1E1B4B);
    final topPadding = widget.embedded ? 8.0 : MediaQuery.paddingOf(context).top;
    final collectionPath = widget.isGroup ? 'groups' : 'chats';

    final content = Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: (widget.isBot || !ThemeController.firebaseReady)
                  ? ListView.builder(
                      reverse: true,
                      padding: EdgeInsets.fromLTRB(
                        14,
                        topPadding + 118,
                        14,
                        8,
                      ),
                      itemCount:
                          _localMessages.length + (_isBotTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_isBotTyping && index == 0) {
                          return TypingIndicatorBubble(
                            label: '${widget.peerName} is thinking',
                            accentColor: widget.accentColor,
                          );
                        }
                        final msg =
                            _localMessages[_isBotTyping ? index - 1 : index];
                        return _GlassMessageBubble(
                          text: msg.text,
                          senderName: msg.senderName,
                          timeLabel: msg.timeLabel,
                          isMe: msg.senderId == _currentUid,
                          showSender: false,
                          isDark: isDark,
                          accentColor: widget.accentColor,
                          attachmentName: msg.attachmentName,
                          attachmentSize: msg.attachmentSize,
                          attachmentExt: msg.attachmentExt,
                          latitude: msg.latitude,
                          longitude: msg.longitude,
                          accuracyMeters: msg.accuracyMeters,
                          isLiveLocation: msg.isLiveLocation,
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
                                  style: TextStyle(color: headingColor),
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
                                borderRadius: 24,
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      widget.isGroup
                                          ? Icons.groups_rounded
                                          : Icons.forum_outlined,
                                      size: 46,
                                      color: widget.accentColor,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Say hello to ${widget.peerName}!',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: headingColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Send text, @mentions, files, or live GPS location.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: isDark
                                            ? Colors.white70
                                            : const Color(0xFF475569),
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
                            topPadding + 118,
                            14,
                            10,
                          ),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final data = messages[index].data();
                            final text = data['text'] as String? ?? '';
                            final senderId = data['senderId'] as String? ?? '';
                            final senderName =
                                data['senderName'] as String? ?? 'User';
                            final timestamp = data['timestamp'] as Timestamp?;
                            final isMe = senderId == _currentUid;

                            return _GlassMessageBubble(
                              text: text,
                              senderName: senderName,
                              timeLabel: _formatTimestamp(timestamp),
                              isMe: isMe,
                              showSender: widget.isGroup && !isMe,
                              isDark: isDark,
                              accentColor: widget.accentColor,
                              attachmentName: data['attachmentName'] as String?,
                              attachmentSize: data['attachmentSize'] as String?,
                              attachmentExt: data['attachmentExt'] as String?,
                              latitude: (data['latitude'] as num?)?.toDouble(),
                              longitude:
                                  (data['longitude'] as num?)?.toDouble(),
                              accuracyMeters:
                                  (data['accuracyMeters'] as num?)?.toDouble(),
                              isLiveLocation:
                                  data['isLiveLocation'] as bool? ?? false,
                            );
                          },
                        );
                      },
                    ),
            ),

            // Visible GPS error banner (never mocks coordinates)
            if (_locationError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.50),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_off_rounded,
                        size: 16,
                        color: Color(0xFFEF4444),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationError!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF991B1B),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => setState(() => _locationError = null),
                      ),
                    ],
                  ),
                ),
              ),

            // Active live location indicator pill
            if (_isSharingLiveLocation && _lastLivePosition != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: GlassContainer(
                  borderRadius: 999,
                  blurSigma: 16,
                  borderColor: const Color(0xFF10B981).withValues(alpha: 0.55),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.my_location_rounded,
                        size: 15,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Sharing live: ${ChatScreen.formatCoordinates(_lastLivePosition!.latitude, _lastLivePosition!.longitude)}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: headingColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _toggleLiveLocationSharing,
                        child: const Text(
                          'Stop',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (widget.isBot)
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _quickPrompts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final prompt = _quickPrompts[index];
                    return GestureDetector(
                      onTap: () => _sendMessage(overrideText: prompt),
                      child: GlassContainer(
                        borderRadius: 999,
                        blurSigma: 14,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        child: Text(
                          prompt,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? const Color(0xFFA5B4FC)
                                : widget.accentColor,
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
              isDark: isDark,
              isSharingLiveLocation: _isSharingLiveLocation,
              onSend: () => _sendMessage(),
              onAttach: _pickAndSendAttachment,
              onMention: _insertMention,
              onShareLocation: _toggleLiveLocationSharing,
            ),
          ],
        ),

        Positioned(
          top: topPadding + 4,
          left: 10,
          right: 10,
          child: Column(
            children: [
              DynamicIslandBanner(
                notification: _islandNotification,
                onDismiss: () {
                  if (mounted) setState(() => _islandNotification = null);
                },
              ),
              const SizedBox(height: 6),
              GlassContainer(
                borderRadius: 22,
                blurSigma: 24,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  children: [
                    if (!widget.embedded)
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: headingColor,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      )
                    else
                      const SizedBox(width: 6),
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.accentColor.withValues(alpha: 0.90),
                      ),
                      child: Text(
                        UsersScreen.getInitials(widget.peerName),
                        style: const TextStyle(
                          fontSize: 13,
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
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: headingColor,
                            ),
                          ),
                          _buildSubtitle(isDark),
                        ],
                      ),
                    ),
                    if (widget.isBot)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: widget.accentColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'SMART AI',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : widget.accentColor,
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

class _GlassMessageBubble extends StatelessWidget {
  const _GlassMessageBubble({
    required this.text,
    required this.senderName,
    required this.timeLabel,
    required this.isMe,
    required this.showSender,
    required this.isDark,
    required this.accentColor,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentExt,
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.isLiveLocation = false,
  });

  final String text;
  final String senderName;
  final String timeLabel;
  final bool isMe;
  final bool showSender;
  final bool isDark;
  final Color accentColor;
  final String? attachmentName;
  final String? attachmentSize;
  final String? attachmentExt;
  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final bool isLiveLocation;

  TextSpan _buildRichMessage(Color baseColor) {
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
              fontSize: 12.5,
              backgroundColor: isMe || isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFE0E7FF),
              color: isMe || isDark ? Colors.white : const Color(0xFF312E81),
            ),
          ),
        );
      } else {
        parts.add(
          TextSpan(
            text: token,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: isMe ? const Color(0xFFA5F3FC) : const Color(0xFFEC4899),
            ),
          ),
        );
      }
      cursor = match.end;
    }
    if (cursor < text.length) parts.add(TextSpan(text: text.substring(cursor)));

    return TextSpan(
      style: TextStyle(color: baseColor, fontSize: 14, height: 1.34),
      children: parts,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = (isMe || isDark) ? Colors.white : const Color(0xFF0F172A);
    final timeColor = (isMe || isDark)
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF475569);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: GlassContainer(
            borderRadius: 18,
            blurSigma: 18,
            borderColor: isMe
                ? Colors.white.withValues(alpha: 0.34)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.16)
                      : accentColor.withValues(alpha: 0.24)),
            gradient: isMe
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xDD4F46E5), Color(0xD47C3AED)],
                  )
                : null,
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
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
                if (latitude != null && longitude != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Colors.white.withValues(alpha: 0.16)
                          : const Color(0xFF10B981).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLiveLocation
                              ? Icons.my_location_rounded
                              : Icons.location_on_rounded,
                          size: 22,
                          color: isMe
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFF10B981),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isLiveLocation
                                    ? 'Live GPS Location'
                                    : 'Location Pin',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '${ChatScreen.formatCoordinates(latitude!, longitude!)} (±${accuracyMeters?.toStringAsFixed(0) ?? '0'}m)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontFamily: 'monospace',
                                  color: timeColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                if (attachmentName != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Colors.white.withValues(alpha: 0.16)
                          : (isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFEEF2FF)),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.insert_drive_file_rounded,
                          size: 20,
                          color: isMe || isDark
                              ? Colors.white
                              : const Color(0xFF4F46E5),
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
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              Text(
                                '${attachmentExt ?? 'FILE'} • ${attachmentSize ?? ''}',
                                style: TextStyle(
                                  fontSize: 10,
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
                const SizedBox(height: 3),
                Text(
                  timeLabel,
                  style: TextStyle(color: timeColor, fontSize: 10),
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
    required this.isDark,
    required this.isSharingLiveLocation,
    required this.onSend,
    required this.onAttach,
    required this.onMention,
    required this.onShareLocation,
  });

  final TextEditingController controller;
  final bool isSending;
  final bool isDark;
  final bool isSharingLiveLocation;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onMention;
  final VoidCallback onShareLocation;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: GlassContainer(
          borderRadius: 30,
          blurSigma: 24,
          padding: const EdgeInsets.fromLTRB(4, 4, 5, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Attach file',
                icon: const Icon(
                  Icons.attach_file_rounded,
                  color: Color(0xFF6366F1),
                  size: 20,
                ),
                onPressed: onAttach,
              ),
              IconButton(
                tooltip: isSharingLiveLocation
                    ? 'Stop live location'
                    : 'Share live location',
                icon: Icon(
                  isSharingLiveLocation
                      ? Icons.my_location_rounded
                      : Icons.location_on_outlined,
                  color: isSharingLiveLocation
                      ? const Color(0xFF10B981)
                      : const Color(0xFF06B6D4),
                  size: 20,
                ),
                onPressed: onShareLocation,
              ),
              IconButton(
                tooltip: 'Mention user',
                icon: const Icon(
                  Icons.alternate_email_rounded,
                  color: Color(0xFFEC4899),
                  size: 19,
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
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 13.5,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ask AI or message...',
                    hintStyle: TextStyle(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.45)
                          : const Color(0xFF64748B),
                    ),
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                  ),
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
                          size: 19,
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
