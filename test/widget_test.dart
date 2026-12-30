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

    test('formatCoordinates formats latitude and longitude cleanly', () {
      expect(
        ChatScreen.formatCoordinates(14.4644123, 75.9218456),
        equals('14.46441, 75.92185'),
      );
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
    test('evaluates arithmetic expressions with parentheses and sqrt', () {
      expect(
        BotService.generateReply('bot_quickbot', '(12 + 8) * 5'),
        contains('100'),
      );
      expect(
        BotService.generateReply('bot_quickbot', 'sqrt(144)'),
        contains('12'),
      );
      expect(
        BotService.generateReply('bot_quickbot', '2^10'),
        contains('1024'),
      );
    });

    test('handles percentages and unit conversions accurately', () {
      expect(
        BotService.generateReply('bot_quickbot', '20% of 500'),
        contains('100'),
      );
      expect(
        BotService.generateReply('bot_quickbot', '10 km to miles'),
        contains('6.2137'),
      );
      expect(
        BotService.generateReply('bot_quickbot', '100 c to f'),
        contains('212'),
      );
    });

    test('answers CS, GK, and QuickChat architecture questions accurately', () {
      expect(
        BotService.generateReply('bot_studybot', 'Explain OOP'),
        contains('Encapsulation'),
      );
      expect(
        BotService.generateReply('bot_quickbot', 'Capital of India'),
        contains('New Delhi'),
      );
      expect(
        BotService.generateReply('bot_studybot', 'How does chatRoomId work?'),
        contains('sort()'),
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
