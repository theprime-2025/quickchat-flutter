import 'package:material_ui/material_ui.dart';

/// Metadata for a built-in QuickChat AI bot / assistant agent.
class BotAgent {
  const BotAgent({
    required this.uid,
    required this.name,
    required this.username,
    required this.tagline,
    required this.initials,
    required this.accentColor,
    required this.welcomeMessage,
  });

  final String uid;
  final String name;
  final String username;
  final String tagline;
  final String initials;
  final Color accentColor;
  final String welcomeMessage;
}

/// Fast, accurate local AI/assistant reply engine for QuickChat bots.
/// Works instantly offline with zero external API keys required.
class BotService {
  BotService._();

  static const List<BotAgent> agents = [
    BotAgent(
      uid: 'bot_quickbot',
      name: 'QuickBot AI',
      username: 'quickbot',
      tagline: 'Fast answers • Math, time, Flutter & Firebase help',
      initials: 'QB',
      accentColor: Color(0xFF6366F1),
      welcomeMessage:
          'Hi! I\'m QuickBot AI. Ask me about math (e.g. 25 * 4), current time/date, Flutter, Firebase, or QuickChat features!',
    ),
    BotAgent(
      uid: 'bot_studybot',
      name: 'StudyBot GMU',
      username: 'studybot',
      tagline: 'Project report, viva Q&A & CS fundamentals',
      initials: 'SB',
      accentColor: Color(0xFF06B6D4),
      welcomeMessage:
          'Hello! I\'m StudyBot GMU. Ask me viva questions on Firestore, Material 3, chatRoomId, or serverless architecture!',
    ),
    BotAgent(
      uid: 'bot_codebot',
      name: 'CodeBot Dart',
      username: 'codebot',
      tagline: 'Dart snippets, security rules & debugging tips',
      initials: 'CB',
      accentColor: Color(0xFFEC4899),
      welcomeMessage:
          'Hey dev! Ask me for Dart snippets, BackdropFilter glass tips, or Firestore security rules.',
    ),
  ];

  static BotAgent? findById(String uid) {
    for (final agent in agents) {
      if (agent.uid == uid) return agent;
    }
    return null;
  }

  /// Checks whether [text] contains an @mention targeting [username].
  static bool containsMention(String text, String? username) {
    if (username == null || username.trim().isEmpty) return false;
    final clean = username.trim().replaceFirst(RegExp(r'^@+'), '');
    final pattern = RegExp('@${RegExp.escape(clean)}\\b', caseSensitive: false);
    return pattern.hasMatch(text);
  }

  /// Generates a fast, accurate response tailored to [botId] and [input].
  static String generateReply(String botId, String input) {
    final trimmed = input.trim();
    final lower = trimmed.toLowerCase();

    // Exact arithmetic evaluation for simple expressions like "25 * 4", "12+8"
    final mathResult = _tryEvaluateMath(trimmed);
    if (mathResult != null) {
      return 'Result: $mathResult';
    }

    if (RegExp(r'\b(hi|hello|hey|namaste|good morning|good evening)\b')
        .hasMatch(lower)) {
      if (botId == 'bot_studybot') {
        return 'Hey! Ready to prep for your GM University project viva? Ask about architecture, schema, or testing!';
      }
      if (botId == 'bot_codebot') {
        return 'Hey developer! Ask me for Dart, Flutter, or Firestore code help.';
      }
      return 'Hello! I\'m ready to help with instant answers. Ask me math, time, Flutter, Firebase, or QuickChat questions!';
    }

    if (lower.contains('time') && !lower.contains('real-time') && !lower.contains('real time')) {
      final now = DateTime.now();
      final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
      final minute = now.minute.toString().padLeft(2, '0');
      final period = now.hour >= 12 ? 'PM' : 'AM';
      return 'The current local time is $hour:$minute $period.';
    }

    if (lower.contains('date') || lower.contains('today')) {
      final now = DateTime.now();
      return 'Today\'s date is ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}.';
    }

    if (lower.contains('chatroomid') || lower.contains('room id') || lower.contains('sort')) {
      return 'Deterministic room ID formula: `[uid1, uid2]..sort()` then `.join("_")`. Both users always compute the exact same Firestore path `chats/{chatRoomId}/messages` with zero extra lookups!';
    }

    if (lower.contains('firebase') || lower.contains('firestore')) {
      return 'QuickChat uses Firebase Auth for login/sign-up and Cloud Firestore with `users/{uid}`, `chats/{chatRoomId}/messages`, and `groups/{groupId}/messages` subcollections streamed live via `StreamBuilder`.';
    }

    if (lower.contains('glass') || lower.contains('blur') || lower.contains('ios')) {
      return 'The iOS-style Liquid Glass effect uses Flutter\'s cross-platform `ClipRRect` + `BackdropFilter(ImageFilter.blur)` over multi-hue radial ambient orbs with translucent gradients and crisp white specular borders. It runs on both Android and iOS!';
    }

    if (lower.contains('qr') || lower.contains('instagram') || lower.contains('ig')) {
      return 'Tap the QR icon on the main screen to open your scannable QuickChat ID card (`quickchat://user/{uid}`). You can also link your `@instagram` handle during sign-up or from the QR card to open your profile directly.';
    }

    if (lower.contains('group') || lower.contains('mention') || lower.contains('unread')) {
      return 'Use the top glass filter tabs (`All`, `Unread`, `Groups`, `Mentions`, `Bots`) to filter conversations. Type `@username` to highlight a mention and trigger a Dynamic Island ping!';
    }

    if (lower.contains('file') || lower.contains('attach')) {
      return 'Tap the paperclip icon inside any chat bar to attach documents, PDFs, or images using `file_picker` — QuickChat displays a frosted attachment card with file name, type badge, and size.';
    }

    if (lower.contains('viva') || lower.contains('report') || lower.contains('gmu') || lower.contains('university')) {
      return 'Key viva points for GM University:\n1. Serverless BaaS (no manual WebSocket servers)\n2. Reactive auth routing via `authStateChanges()`\n3. Deterministic sorted `chatRoomId`\n4. Cross-platform Liquid Glass UI on Android & iOS\n5. Built-in Bots, Groups, Mentions, QR ID & File Attachments!';
    }

    if (lower.contains('flutter') || lower.contains('dart')) {
      return 'Flutter builds Android, iOS, and Web from a single Dart codebase using Material 3 widgets and reactive `StreamBuilder` state updates.';
    }

    if (lower.contains('dynamic island') || lower.contains('notification')) {
      return 'The Dynamic Island banner uses `AnimatedContainer` + `AnimatedSwitcher` at the top of the screen, expanding smoothly whenever a new message, mention, or bot reply arrives — showing sender initials, preview, and timestamp.';
    }

    if (botId == 'bot_codebot') {
      return 'Quick Dart tip for "$trimmed":\nUse `final ids = [u1, u2]..sort(); final roomId = ids.join(\'_\');` for conflict-free 1-to-1 Firestore room routing, and wrap glass cards in `ClipRRect` + `BackdropFilter`.';
    }

    if (botId == 'bot_studybot') {
      return 'Great question on "$trimmed"! Remember to highlight how QuickChat combines declarative Flutter UI with real-time Cloud Firestore streams for low-latency messaging without polling.';
    }

    return 'Got it: "$trimmed". Try asking me a math calculation (e.g. `128 / 4`), current `time` / `date`, `chatRoomId`, `Firestore`, `Liquid Glass`, `QR`, `groups`, or `viva` tips!';
  }

  static String? _tryEvaluateMath(String raw) {
    final cleaned = raw
        .toLowerCase()
        .replaceAll(RegExp(r'^(what is|calculate|solve|=)\s*'), '')
        .replaceAll('x', '*')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(RegExp(r'\?$'), '')
        .trim();

    final match = RegExp(r'^(-?\d+(?:\.\d+)?)\s*([+\-*/%])\s*(-?\d+(?:\.\d+)?)$')
        .firstMatch(cleaned);
    if (match == null) return null;

    final a = double.tryParse(match.group(1)!);
    final op = match.group(2)!;
    final b = double.tryParse(match.group(3)!);
    if (a == null || b == null) return null;

    double result;
    switch (op) {
      case '+':
        result = a + b;
      case '-':
        result = a - b;
      case '*':
        result = a * b;
      case '/':
        if (b == 0) return 'Cannot divide by zero.';
        result = a / b;
      case '%':
        if (b == 0) return 'Cannot modulo by zero.';
        result = a % b;
      default:
        return null;
    }

    final formatted = result == result.roundToDouble()
        ? result.toInt().toString()
        : result.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$a $op $b = $formatted';
  }
}
