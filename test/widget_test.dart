import 'package:flutter_test/flutter_test.dart';
import 'package:quickchat/screens/chat_screen.dart';
import 'package:quickchat/screens/users_screen.dart';
import 'package:quickchat/services/bot_service.dart';

void main() {
  group('ChatScreen helpers', () {
    test('buildChatRoomId returns identical ID regardless of UID order', () {
      const uidA = 'user_alpha';
      const uidB = 'user_beta';

      expect(
        ChatScreen.buildChatRoomId(uidA, uidB),
        equals(ChatScreen.buildChatRoomId(uidB, uidA)),
      );
      expect(
        ChatScreen.buildChatRoomId(uidB, uidA),
        equals('user_alpha_user_beta'),
      );
    });

    test('formatFileSize formats bytes, KB, and MB accurately', () {
      expect(ChatScreen.formatFileSize(512), equals('512 B'));
      expect(ChatScreen.formatFileSize(2048), equals('2.0 KB'));
      expect(ChatScreen.formatFileSize(2 * 1024 * 1024), equals('2.0 MB'));
      expect(ChatScreen.formatFileSize(null), equals('File'));
    });
  });

  group('UsersScreen.getInitials', () {
    test('extracts first and last initials for multi-word names', () {
      expect(UsersScreen.getInitials('Anilkumar'), equals('A'));
      expect(UsersScreen.getInitials('Anil Kumar'), equals('AK'));
      expect(UsersScreen.getInitials('  priya  sharma  '), equals('PS'));
      expect(UsersScreen.getInitials('   '), equals('?'));
    });
  });

  group('BotService', () {
    test('evaluates arithmetic expressions accurately', () {
      expect(
        BotService.generateReply('bot_quickbot', '25 * 4'),
        equals('Result: 25.0 * 4.0 = 100'),
      );
      expect(
        BotService.generateReply('bot_quickbot', '10 / 0'),
        contains('zero'),
      );
    });

    test('answers QuickChat architecture questions accurately', () {
      expect(
        BotService.generateReply('bot_studybot', 'How does chatRoomId work?'),
        contains('sort()'),
      );
      expect(
        BotService.generateReply('bot_codebot', 'Explain glass blur'),
        contains('BackdropFilter'),
      );
    });

    test('detects @mentions case-insensitively', () {
      expect(
        BotService.containsMention('Hey @Anilkumar check this!', 'anilkumar'),
        isTrue,
      );
      expect(
        BotService.containsMention('No mention here', 'anilkumar'),
        isFalse,
      );
    });
  });
}
