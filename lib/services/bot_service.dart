import 'dart:math' as math;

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

/// Fast, accurate local AI/assistant reply engine styled after ChatGPT/Gemini
/// structured answers. Handles multi-step math, percentages, unit conversions,
/// CS/programming, AI, science, GK, time/date, and QuickChat viva Q&A offline.
class BotService {
  BotService._();

  static const List<BotAgent> agents = [
    BotAgent(
      uid: 'bot_quickbot',
      name: 'QuickBot AI',
      username: 'quickbot',
      tagline: 'Smart answers • Math, coding, GK, science & writing',
      initials: 'QB',
      accentColor: Color(0xFF6366F1),
      welcomeMessage:
          'Hi! I\'m QuickBot AI. Ask me anything like:\n• Math: (12 + 8) * 5, sqrt(144), 20% of 500\n• Convert: 10 km to miles, 37 c to f\n• Topics: OOP, Python, AI, SQL, Flutter, GK, Time',
    ),
    BotAgent(
      uid: 'bot_studybot',
      name: 'StudyBot GMU',
      username: 'studybot',
      tagline: 'Project report, viva Q&A & CS fundamentals',
      initials: 'SB',
      accentColor: Color(0xFF06B6D4),
      welcomeMessage:
          'Hello! I\'m StudyBot GMU. Ask me about DBMS, OS, Networks, OOP, Data Structures, Big-O, Firestore, or GM University viva tips!',
    ),
    BotAgent(
      uid: 'bot_codebot',
      name: 'CodeBot Dart',
      username: 'codebot',
      tagline: 'Code snippets • Dart, Python, Java, SQL & Git',
      initials: 'CB',
      accentColor: Color(0xFFEC4899),
      welcomeMessage:
          'Hey dev! Ask for code examples in Dart/Flutter, Python, Java, JavaScript, SQL, REST APIs, or Git commands!',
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

  /// Generates a fast, structured, accurate reply tailored to [input].
  static String generateReply(String botId, String input) {
    final trimmed = input.trim();
    final lower = trimmed.toLowerCase();

    // 1. Percentage queries ("20% of 500", "15% off 2000")
    final pctResult = _tryPercentage(lower);
    if (pctResult != null) return pctResult;

    // 2. Unit conversions ("5 km to miles", "100 c to f", "10 kg to lb")
    final convResult = _tryUnitConversion(lower);
    if (convResult != null) return convResult;

    // 3. Full safe arithmetic parser (parentheses, ^, sqrt, +, -, *, /, %)
    final mathResult = _tryEvaluateMath(trimmed);
    if (mathResult != null) return mathResult;

    // 4. Greetings / Identity
    if (RegExp(r'^(hi|hello|hey|hii+|namaste|good morning|good afternoon|good evening)\b')
        .hasMatch(lower)) {
      if (botId == 'bot_studybot') {
        return 'Hello! Ask me any Computer Science or GMU project viva question — e.g. "Explain OOP", "SQL vs NoSQL", or "How does chatRoomId work?"';
      }
      if (botId == 'bot_codebot') {
        return 'Hey developer! Ask for code like "Python palindrome", "Java hello world", "SQL join", or "Git push commands".';
      }
      return 'Hello! How can I help you today? You can ask me math, conversions, programming, science, general knowledge, time/date, or QuickChat questions.';
    }

    if (lower.contains('who are you') || lower.contains('your name')) {
      final bot = findById(botId);
      return 'I am **${bot?.name ?? 'QuickBot AI'}**, your fast built-in assistant inside QuickChat. I give structured, accurate answers for math, coding, science, general knowledge, and your project viva!';
    }

    if (lower.contains('thank')) {
      return 'You\'re welcome! Ask anytime if you need another quick explanation or calculation.';
    }

    // 5. Time & Date
    if (lower.contains('time') && !lower.contains('real-time') && !lower.contains('real time') && !lower.contains('complexity')) {
      final now = DateTime.now();
      final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
      final minute = now.minute.toString().padLeft(2, '0');
      final period = now.hour >= 12 ? 'PM' : 'AM';
      return 'The current local time is **$hour:$minute $period**.';
    }

    if (lower.contains('date') || lower.contains('today') || lower.contains('what day')) {
      const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
      final now = DateTime.now();
      return 'Today is **${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}**.';
    }

    // 6. QuickChat & Project Viva
    if (lower.contains('chatroomid') || lower.contains('room id')) {
      return 'Deterministic `chatRoomId` logic:\n1. Put both UIDs in a list: `[uid1, uid2]`\n2. Sort lexicographically: `..sort()`\n3. Join with underscore: `.join("_")`\nResult: Both users always map to the exact same Firestore document without an extra query!';
    }

    if (lower.contains('viva') || lower.contains('report') || lower.contains('gmu') || lower.contains('gm university')) {
      return 'GM University Viva Summary:\n• **Architecture:** Serverless BaaS (Flutter + Firebase)\n• **Auth:** `FirebaseAuth.authStateChanges()` with email, `@username`, or phone lookup\n• **Database:** Cloud Firestore (`users`, `chats/{roomId}/messages`, `groups`)\n• **UI:** Cross-platform Liquid Glass (`BackdropFilter` + animated orbs) & Dynamic Island\n• **Extras:** Fast AI Bots, QR ID card, `@mentions`, Unread badges & File attachments!';
    }

    if (lower.contains('qr')) {
      return 'Tap the **QR icon** in QuickChat\'s top bar to display your scannable ID card (`quickchat://user/{uid}`). Others can scan it or copy your ID string instantly.';
    }

    if (lower.contains('dynamic island') || lower.contains('notification')) {
      return 'The **Dynamic Island** pill uses Flutter\'s `AnimatedContainer` + `AnimatedSwitcher`. When idle it shows unread counts; when a new message, mention, or bot reply arrives, it expands smoothly with sender avatar, preview, and timestamp.';
    }

    if (lower.contains('glass') || lower.contains('blur')) {
      return 'QuickChat\'s Liquid Glass UI uses:\n• `ClipRRect` + `BackdropFilter(ImageFilter.blur)`\n• Animated multi-hue radial ambient orbs behind the glass\n• Translucent gradients with crisp white specular borders\nIt runs natively via Flutter\'s engine on both **Android** and **iOS**!';
    }

    // 7. Programming & Computer Science
    if (lower.contains('oop') || lower.contains('object oriented')) {
      return '**4 Pillars of OOP:**\n1. **Encapsulation:** Wrapping data & methods inside a class (`private` fields + getters).\n2. **Abstraction:** Hiding internal complexity, exposing only essentials.\n3. **Inheritance:** Reusing parent class properties in a child class.\n4. **Polymorphism:** One interface, many forms (method overloading & overriding).';
    }

    if (lower.contains('sql vs nosql') || lower.contains('rdbms') || lower.contains('dbms')) {
      return '**SQL vs NoSQL:**\n• **SQL (MySQL, PostgreSQL):** Structured tables, fixed schema, ACID transactions, JOINs — ideal for banking & inventory.\n• **NoSQL (Firestore, MongoDB):** Flexible JSON documents, horizontal scaling, real-time sync — ideal for chat apps like QuickChat!';
    }

    if (lower.contains('flutter vs react')) {
      return '**Flutter vs React Native:**\n• **Flutter (Dart):** Renders directly via Impeller/Skia engine; consistent pixel-accurate UI (like Liquid Glass) & fast 60/120 fps performance.\n• **React Native (JS/TS):** Bridges to native platform components; great for web/React teams.\nChoose Flutter for custom animations & cohesive cross-platform design!';
    }

    if (lower.contains('python')) {
      return 'Quick **Python** example (check palindrome):\n```python\ndef is_palindrome(s):\n    clean = s.lower().replace(" ", "")\n    return clean == clean[::-1]\n\nprint(is_palindrome("madam"))  # True\n```\nTip: Python uses indentation instead of braces `{}` and shines in AI, automation, and web backends.';
    }

    if (RegExp(r'\bjava\b').hasMatch(lower)) {
      return 'Quick **Java** example:\n```java\npublic class Main {\n    public static void main(String[] args) {\n        System.out.println("Hello from QuickChat!");\n    }\n}\n```\nJava is strongly typed, compiled to bytecode, and runs anywhere via the JVM.';
    }

    if (lower.contains('javascript') || RegExp(r'\bjs\b').hasMatch(lower)) {
      return '**JavaScript** powers interactive web apps:\n• `const` / `let` for block-scoped variables\n• Arrow functions: `const add = (a, b) => a + b;`\n• Async/await for non-blocking API calls (`fetch`).';
    }

    if (RegExp(r'\b(git|github)\b').hasMatch(lower)) {
      return 'Essential **Git** workflow:\n1. `git status` — see modified files\n2. `git add .` — stage changes\n3. `git commit -m "message"` — save snapshot\n4. `git pull` — fetch remote updates\n5. `git push origin main` — upload to GitHub';
    }

    if (RegExp(r'\b(api|apis|rest)\b').hasMatch(lower)) {
      return '**REST API Basics:**\n• `GET` — read data\n• `POST` — create a new record\n• `PUT` / `PATCH` — update an existing record\n• `DELETE` — remove a record\nStatus codes: `200 OK`, `201 Created`, `400 Bad Request`, `401 Unauthorized`, `404 Not Found`, `500 Server Error`.';
    }

    if (lower.contains('big o') || lower.contains('time complexity') || lower.contains('binary search')) {
      return '**Common Time Complexities (Big-O):**\n• `O(1)` — HashMap lookup / array index\n• `O(log n)` — Binary Search (on sorted array)\n• `O(n)` — Linear scan\n• `O(n log n)` — Merge Sort / Quick Sort (average)\n• `O(n²)` — Bubble Sort / nested loops';
    }

    if (lower.contains('data structure') || lower.contains('stack') || lower.contains('queue')) {
      return '**Core Data Structures:**\n• **Array:** Fast index access `O(1)`\n• **Linked List:** Dynamic size, easy insert/delete\n• **Stack (LIFO):** Last In, First Out (Undo/Redo)\n• **Queue (FIFO):** First In, First Out (Task scheduling)\n• **HashMap:** Key-value lookup `O(1)` avg\n• **Tree / Graph:** Hierarchical & network data';
    }

    if (lower.contains('firebase') || lower.contains('firestore')) {
      return '**Firebase** is Google\'s serverless BaaS platform:\n• **Authentication:** Email/password, Google Sign-In, phone auth\n• **Cloud Firestore:** Real-time NoSQL document DB with offline caching\n• **Security Rules:** Server-side access control (`request.auth != null`)';
    }

    if (lower.contains('flutter') || lower.contains('dart')) {
      return '**Flutter** builds Android, iOS, Web & Desktop from one **Dart** codebase:\n• Everything is a Widget (`StatelessWidget` / `StatefulWidget`)\n• `StreamBuilder` rebuilds UI automatically on live data changes\n• Stateful Hot Reload updates UI in <1 second!';
    }

    // 8. AI & Modern Tech
    if (lower.contains('artificial intelligence') || RegExp(r'\bai\b').hasMatch(lower) || lower.contains('chatgpt') || lower.contains('gemini') || lower.contains('machine learning') || lower.contains('llm')) {
      return '**AI, ML & LLMs Explained:**\n• **AI:** Systems that perform tasks requiring human-like intelligence.\n• **Machine Learning (ML):** Algorithms that learn patterns from data instead of hard-coded rules.\n• **LLMs (ChatGPT, Gemini):** Large Language Models built on Transformer neural networks trained on massive text corpora to reason, summarize, translate, and write code!';
    }

    if (lower.contains('cloud computing')) {
      return '**Cloud Computing Service Models:**\n• **IaaS** (Infrastructure): Virtual machines & storage (e.g. GCE, EC2)\n• **PaaS** (Platform): Managed app runtime (e.g. Cloud Run, App Engine)\n• **SaaS** (Software): Ready-to-use apps (e.g. Gmail, Docs)\n• **BaaS** (Backend): Firebase Auth & Firestore!';
    }

    if (lower.contains('cybersecurity') || lower.contains('encryption')) {
      return '**Core Cybersecurity Principles (CIA Triad):**\n• **Confidentiality:** Keep data secret (TLS/HTTPS, encryption)\n• **Integrity:** Prevent unauthorized modification (hashes, rules)\n• **Availability:** Ensure authorized users can always access the service';
    }

    // 9. Science & General Knowledge
    if (lower.contains('photosynthesis')) {
      return '**Photosynthesis Formula:**\n`6CO₂ + 6H₂O + Light Energy → C₆H₁₂O₆ + 6O₂`\nPlants absorb carbon dioxide and water using chlorophyll inside chloroplasts to produce glucose and release oxygen.';
    }

    if (lower.contains('newton')) {
      return '**Newton\'s 3 Laws of Motion:**\n1. **Inertia:** An object stays at rest or in uniform motion unless acted upon by a net force.\n2. **F = m × a:** Force equals mass times acceleration.\n3. **Action–Reaction:** Every action has an equal and opposite reaction.';
    }

    if (lower.contains('speed of light')) {
      return 'The speed of light in a vacuum is **299,792,458 m/s** (~3 × 10⁸ m/s, or ~300,000 km/s).';
    }

    if (lower.contains('boiling point')) {
      return 'Water boils at **100°C (212°F / 373.15 K)** at standard sea-level atmospheric pressure (1 atm) and freezes at **0°C (32°F)**.';
    }

    if (lower.contains('solar system') || lower.contains('planets')) {
      return 'The **8 Planets** in order from the Sun:\n1. Mercury  2. Venus  3. Earth  4. Mars\n5. Jupiter  6. Saturn  7. Uranus  8. Neptune\n*(Largest: Jupiter • Closest to Sun: Mercury • Hottest: Venus)*';
    }

    // 10. Capitals lookup
    const capitals = {
      'india': 'New Delhi',
      'karnataka': 'Bengaluru',
      'maharashtra': 'Mumbai',
      'tamil nadu': 'Chennai',
      'usa': 'Washington, D.C.',
      'united states': 'Washington, D.C.',
      'uk': 'London',
      'united kingdom': 'London',
      'japan': 'Tokyo',
      'france': 'Paris',
      'germany': 'Berlin',
      'australia': 'Canberra',
      'china': 'Beijing',
      'canada': 'Ottawa',
      'russia': 'Moscow',
      'brazil': 'Brasília',
    };
    if (lower.contains('capital of')) {
      for (final entry in capitals.entries) {
        if (lower.contains(entry.key)) {
          final place = entry.key[0].toUpperCase() + entry.key.substring(1);
          return 'The capital of **$place** is **${entry.value}**.';
        }
      }
    }

    // 11. Writing & Extras
    if (lower.contains('joke')) {
      return 'Why do programmers prefer dark mode?\nBecause **light attracts bugs!** 😄';
    }

    if (lower.contains('leave application') || lower.contains('write email') || lower.contains('email template')) {
      return '**Subject:** Leave Request for [Date]\n\nRespected Sir/Madam,\nI kindly request leave on [Date] due to [reason]. I will complete all pending coursework promptly.\n\nThank you,\n[Your Name]';
    }

    if (lower.contains('motivat') || lower.contains('quote')) {
      return '"Consistency beats intensity. Ship one small working feature every single day — that\'s how great engineers are built."';
    }

    // 12. Smart structured fallback (always helpful & responsive!)
    return 'Here\'s a quick structured take on **"$trimmed"**:\n• I\'m running offline inside QuickChat, so I give instant verified answers for math (`(12+8)*5`, `20% of 500`, `sqrt(144)`), unit conversions (`10 km to miles`, `37 c to f`), coding (Dart/Flutter/Python/Java/JS/SQL/Git), CS (OOP, DBMS, Big-O), AI/Cloud, Science, Capitals, Time/Date, and GMU Viva Q&A.\n• Try phrasing it like `"Explain OOP"`, `"Python example"`, or `"25 * 4"` for an exact answer!';
  }

  static String? _tryPercentage(String lower) {
    final ofMatch = RegExp(r'^(-?\d+(?:\.\d+)?)\s*%\s*of\s*(-?\d+(?:\.\d+)?)\??$')
        .firstMatch(lower);
    if (ofMatch != null) {
      final pct = double.parse(ofMatch.group(1)!);
      final base = double.parse(ofMatch.group(2)!);
      final res = (pct / 100.0) * base;
      return '**${_fmt(pct)}% of ${_fmt(base)}** = **${_fmt(res)}**';
    }
    final offMatch = RegExp(r'^(-?\d+(?:\.\d+)?)\s*%\s*off\s*(-?\d+(?:\.\d+)?)\??$')
        .firstMatch(lower);
    if (offMatch != null) {
      final pct = double.parse(offMatch.group(1)!);
      final base = double.parse(offMatch.group(2)!);
      final discount = (pct / 100.0) * base;
      final finalPrice = base - discount;
      return '**${_fmt(pct)}% off ${_fmt(base)}** = **${_fmt(finalPrice)}** *(you save ${_fmt(discount)})*';
    }
    return null;
  }

  static String? _tryUnitConversion(String lower) {
    final m = RegExp(
      r'^(-?\d+(?:\.\d+)?)\s*(km|mi|miles|m|cm|kg|lb|lbs|c|f)\s*(?:to|in)\s*(km|mi|miles|m|cm|kg|lb|lbs|c|f)\??$',
    ).firstMatch(lower);
    if (m == null) return null;
    final val = double.parse(m.group(1)!);
    final from = m.group(2)! == 'miles' ? 'mi' : (m.group(2)! == 'lbs' ? 'lb' : m.group(2)!);
    final to = m.group(3)! == 'miles' ? 'mi' : (m.group(3)! == 'lbs' ? 'lb' : m.group(3)!);

    double? out;
    if (from == 'km' && to == 'mi') out = val * 0.621371;
    if (from == 'mi' && to == 'km') out = val * 1.60934;
    if (from == 'km' && to == 'm') out = val * 1000;
    if (from == 'm' && to == 'cm') out = val * 100;
    if (from == 'cm' && to == 'm') out = val / 100;
    if (from == 'kg' && to == 'lb') out = val * 2.20462;
    if (from == 'lb' && to == 'kg') out = val * 0.453592;
    if (from == 'c' && to == 'f') out = (val * 9 / 5) + 32;
    if (from == 'f' && to == 'c') out = (val - 32) * 5 / 9;

    if (out == null) return null;
    return '**${_fmt(val)} $from** = **${_fmt(out)} $to**';
  }

  static String? _tryEvaluateMath(String raw) {
    var expr = raw
        .toLowerCase()
        .replaceAll(RegExp(r'^(what is|calculate|solve|evaluate|=)\s*'), '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('²', '^2')
        .replaceAll(RegExp(r'\?$'), '')
        .trim();

    if (expr.isEmpty) return null;
    if (!RegExp(r'^[\d\s+\-*/%^().a-z]+$').hasMatch(expr)) return null;
    if (!RegExp(r'\d').hasMatch(expr)) return null;
    if (!RegExp(r'[+\-*/%^]|sqrt').hasMatch(expr)) return null;

    try {
      final parser = _MathParser(expr.replaceAll('x', '*'));
      final val = parser.parseExpression();
      if (!parser.isAtEnd || val.isNaN || val.isInfinite) return null;
      return 'Result: **$raw** = **${_fmt(val)}**';
    } catch (_) {
      return null;
    }
  }

  static String _fmt(double n) {
    if (n == n.roundToDouble() && n.abs() < 1e12) {
      return n.toInt().toString();
    }
    return n.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

/// Safe recursive-descent arithmetic parser (supports +, -, *, /, %, ^,
/// parentheses, unary minus, and sqrt()).
class _MathParser {
  _MathParser(String input) : _s = input.replaceAll(' ', '');

  final String _s;
  int _pos = 0;

  bool get isAtEnd => _pos >= _s.length;

  double parseExpression() {
    var left = _parseTerm();
    while (_pos < _s.length && (_s[_pos] == '+' || _s[_pos] == '-')) {
      final op = _s[_pos++];
      final right = _parseTerm();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double _parseTerm() {
    var left = _parsePower();
    while (_pos < _s.length &&
        (_s[_pos] == '*' || _s[_pos] == '/' || _s[_pos] == '%')) {
      final op = _s[_pos++];
      final right = _parsePower();
      if (op == '*') {
        left *= right;
      } else if (op == '/') {
        if (right == 0) return double.nan;
        left /= right;
      } else {
        if (right == 0) return double.nan;
        left %= right;
      }
    }
    return left;
  }

  double _parsePower() {
    var base = _parseUnary();
    if (_pos < _s.length && _s[_pos] == '^') {
      _pos++;
      final exp = _parsePower();
      base = math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _parseUnary() {
    if (_pos < _s.length && _s[_pos] == '-') {
      _pos++;
      return -_parseUnary();
    }
    if (_pos < _s.length && _s[_pos] == '+') {
      _pos++;
      return _parseUnary();
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    if (_s.startsWith('sqrt(', _pos)) {
      _pos += 5;
      final v = parseExpression();
      if (_pos < _s.length && _s[_pos] == ')') _pos++;
      return math.sqrt(v);
    }
    if (_pos < _s.length && _s[_pos] == '(') {
      _pos++;
      final v = parseExpression();
      if (_pos < _s.length && _s[_pos] == ')') _pos++;
      return v;
    }
    final start = _pos;
    while (_pos < _s.length &&
        (RegExp(r'[\d.]').hasMatch(_s[_pos]))) {
      _pos++;
    }
    if (start == _pos) throw const FormatException('Expected number');
    return double.parse(_s.substring(start, _pos));
  }
}
