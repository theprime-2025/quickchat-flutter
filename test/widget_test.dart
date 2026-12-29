import 'package:flutter_test/flutter_test.dart';
import 'package:quickchat/screens/chat_screen.dart';
import 'package:quickchat/screens/users_screen.dart';

void main() {
  group('ChatScreen.buildChatRoomId', () {
    test('returns identical room ID regardless of UID order', () {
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
  });

  group('UsersScreen.getInitials', () {
    test('extracts first and last initials for multi-word names', () {
      expect(UsersScreen.getInitials('Anilkumar'), equals('A'));
      expect(UsersScreen.getInitials('Anil Kumar'), equals('AK'));
      expect(UsersScreen.getInitials('  priya  sharma  '), equals('PS'));
      expect(UsersScreen.getInitials('   '), equals('?'));
    });
  });
}
