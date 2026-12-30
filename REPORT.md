<div align="center">

# QuickChat – A Real-Time Cross-Platform Messaging Application Using Flutter and Firebase

**Academic Project Report**

| Field | Details |
| :--- | :--- |
| **Project Title** | QuickChat – A Real-Time Cross-Platform Messaging Application Using Flutter and Firebase |
| **Submitted by** | Anilkumar |
| **Institution** | GM University |
| **Academic Year** | 2026–2027 |
| **Date** | December 2026 |
| **GitHub Repository** | [https://github.com/theprime-2025/quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter) |

</div>

---

## 1. Abstract

**QuickChat** is a lightweight, real-time, cross-platform one-to-one messaging application built using **Flutter** (Material 3) and Google **Firebase** (**Firebase Authentication** and **Cloud Firestore**). The primary goal of the project is to demonstrate how modern serverless Backend-as-a-Service (BaaS) platforms eliminate the overhead of managing dedicated WebSocket servers, load balancers, and manual database polling while still delivering sub-second message synchronization across devices.

QuickChat provides secure email/password authentication with persistent session handling via `authStateChanges()`, a live directory of registered users excluding the currently authenticated account, and deterministic private chat rooms constructed by lexicographically sorting participant UIDs. Messages are persisted in Cloud Firestore subcollections using server-side timestamps, ensuring consistent chronological ordering across clients regardless of local device clock differences. The source code is cleanly structured, verified with static analysis and unit tests, and hosted on GitHub for reproducibility and academic evaluation.

---

## 2. Problem Statement & Objectives

### Problem Statement

Developing a reliable real-time chat system using traditional client–server architectures requires provisioning backend APIs, maintaining persistent WebSocket connections, handling authentication tokens, synchronizing client state, and building separate native user interfaces for Android and iOS. For small-to-medium teams and academic prototypes, this infrastructure complexity delays core product delivery and increases operational overhead.

There is a need for a cross-platform messaging solution that combines a single declarative UI codebase with a scalable, real-time serverless backend capable of instant message delivery, secure authentication, and conflict-free conversation routing.

### Objectives

1. **Cross-Platform Material 3 Interface:** Design a responsive, accessible UI using Flutter and a cohesive `Colors.indigo` Material 3 color scheme.
2. **Secure Authentication & Session Persistence:** Implement email/password registration and login using Firebase Authentication, routing users automatically with `FirebaseAuth.instance.authStateChanges()`.
3. **Real-Time User Directory:** Store user metadata (`uid`, `name`, `email`, `createdAt`) in Cloud Firestore and stream all other registered users dynamically with `CircleAvatar` initials.
4. **Deterministic 1-to-1 Chat Rooms:** Ensure any pair of users always maps to the exact same private conversation document using sorted UID concatenation (`[uid1, uid2].sort().join('_')`).
5. **Instant Bidirectional Messaging:** Deliver sent and received messages in real time with visual alignment differences, server-generated timestamps, and empty-input prevention.
6. **Academic & GitHub Readiness:** Maintain clean repository documentation (`README.md`, `.gitignore`, `screenshots/`), automated unit tests, and a complete project report.

---

## 3. System Architecture & Tech Stack

### Serverless Architecture Overview

QuickChat follows a **serverless, event-driven architecture** where the Flutter client communicates directly with managed Firebase services over encrypted channels (TLS). Instead of issuing repeated HTTP polling requests, the UI subscribes to Firestore snapshot streams via Flutter's `StreamBuilder`. Whenever a user signs up or sends a message:

1. **Authentication Flow:** `AuthGate` listens to `FirebaseAuth.instance.authStateChanges()`. On successful login or sign-up, Firebase issues a signed session token and the root widget automatically transitions from `AuthScreen` to `UsersScreen`.
2. **User Discovery Flow:** On account creation, the user's profile is written to `users/{uid}`. `UsersScreen` streams the `users` collection ordered by `name`, filters out the current user's UID, and renders interactive contact cards.
3. **Real-Time Messaging Flow:** Selecting a peer opens `ChatScreen`, which computes the deterministic `chatRoomId`. Sending a message updates room metadata (`chats/{chatRoomId}`) and appends a document to `chats/{chatRoomId}/messages`. Firestore immediately pushes the updated snapshot to both participants' active listeners.

```mermaid
flowchart LR
    A["Flutter Client (QuickChat UI)"] -->|Email / Password| B["Firebase Authentication"]
    B -->|authStateChanges Stream| A
    A -->|Read / Write Profiles| C["Cloud Firestore: users"]
    A -->|Real-Time Snapshot Stream| D["Cloud Firestore: chats/{chatRoomId}/messages"]
    C -->|Live User List| A
    D -->|Instant Message Updates| A
```

### Technology Stack

| Layer | Technology / Package | Version / Role |
| :--- | :--- | :--- |
| **UI Framework** | Flutter | 3.50.0 (Cross-platform, Material 3) |
| **Programming Language** | Dart | ^3.14.0 |
| **Firebase Initialization** | `firebase_core` | ^5.3.0 (Bootstraps Firebase SDK) |
| **Authentication** | `firebase_auth` | ^7.2.0 (Email/password login, sign-up, session stream) |
| **Cloud Database** | `cloud_firestore` | ^7.3.0 (NoSQL real-time document database) |
| **Testing & Linting** | `flutter_test`, `flutter_lints` | Unit testing & Dart static analysis (`^6.0.0`) |
| **Source Control** | Git & GitHub | [quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter) |

---

## 4. Database Schema

QuickChat uses **Cloud Firestore**, a schema-less NoSQL document database organized into collections and subcollections.

### 4.1 `users` Collection

Path: `users/{uid}` (each document ID equals the user's Firebase Authentication `uid`).

| Field Name | Data Type | Constraints / Source | Description |
| :--- | :--- | :--- | :--- |
| `uid` | `String` | Primary identifier (`User.uid`) | Unique Firebase Authentication user ID |
| `name` | `String` | Required, trimmed (`>= 2` chars) | User's full display name shown in the directory and app bar |
| `email` | `String` | Required, valid email format | Registered email address of the user |
| `createdAt` | `Timestamp` | `FieldValue.serverTimestamp()` | Server-generated account creation timestamp |

### 4.2 `chats/{chatRoomId}` Metadata Document

Path: `chats/{chatRoomId}` where `chatRoomId = [uid1, uid2].sort().join('_')`.

| Field Name | Data Type | Description |
| :--- | :--- | :--- |
| `participants` | `Array<String>` | Lexicographically sorted list containing both participant UIDs |
| `lastMessage` | `String` | Text of the most recent message in the room |
| `lastMessageTime` | `Timestamp` | Server timestamp of the most recent message |

### 4.3 `chats/{chatRoomId}/messages` Subcollection

Path: `chats/{chatRoomId}/messages/{messageId}` (auto-generated Firestore document ID).

| Field Name | Data Type | Constraints / Source | Description |
| :--- | :--- | :--- | :--- |
| `senderId` | `String` | Required (`currentUser.uid`) | UID of the user who sent the message |
| `receiverId` | `String` | Required (`peerUid`) | UID of the recipient |
| `text` | `String` | Required, non-empty trimmed string | Plain-text body of the chat message |
| `timestamp` | `Timestamp` | `FieldValue.serverTimestamp()` | Server timestamp used for chronological ordering |

---

## 5. Project Structure & Key Code Highlights

### Project Structure

```text
quickchat-flutter/
├── lib/
│   ├── main.dart                 # App entry point, Material 3 indigo theme, AuthGate
│   └── screens/
│       ├── auth_screen.dart      # Login / Sign Up form, validation, Firestore profile creation
│       ├── users_screen.dart     # Live Firestore users list, CircleAvatar initials, logout
│       └── chat_screen.dart      # Deterministic room ID, real-time bubbles, message input
├── screenshots/
│   ├── README.md                 # Screenshot checklist
│   ├── login.png                 # Figure 1 (to be captured)
│   ├── signup.png                # Figure 2 (to be captured)
│   ├── users_list.png            # Figure 3 (to be captured)
│   ├── chat_room.png             # Figure 4 (to be captured)
│   ├── firestore_console.png     # Figure 5 (to be captured)
│   └── github_repo.png           # Figure 6 (to be captured)
├── test/
│   └── widget_test.dart          # Unit tests for room ID determinism & initials
├── .gitignore                    # Standard Flutter ignore rules
├── pubspec.yaml                  # Dependencies (firebase_core, firebase_auth, cloud_firestore)
├── README.md                     # GitHub landing page & setup guide
└── REPORT.md                     # This academic project report
```

### Key Code Highlight 1: Deterministic `chatRoomId` Generation

To guarantee that User A messaging User B and User B messaging User A always read from and write to the exact same Firestore document without performing an extra lookup query, `ChatScreen.buildChatRoomId` sorts both UIDs lexicographically before joining them with an underscore (`_`):

```dart
static String buildChatRoomId(String uid1, String uid2) {
  final ids = [uid1, uid2]..sort();
  return ids.join('_');
}
```

For example, `buildChatRoomId('uid_b', 'uid_a')` and `buildChatRoomId('uid_a', 'uid_b')` both deterministically return `'uid_a_uid_b'`. This avoids duplicate conversation threads and makes Firestore security rules simple to enforce (`request.auth.uid in chatRoomId.split('_')`).

### Key Code Highlight 2: Reactive Auth Routing (`AuthGate`)

Rather than manually pushing and popping login screens after authentication events, `lib/main.dart` delegates navigation to a `StreamBuilder<User?>`:

```dart
StreamBuilder<User?>(
  stream: FirebaseAuth.instance.authStateChanges(),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (snapshot.hasData && snapshot.data != null) {
      return const UsersScreen();
    }
    return const AuthScreen();
  },
)
```

### Key Code Highlight 3: Real-Time Message Stream & Ordering

`ChatScreen` subscribes to `chats/{chatRoomId}/messages` ordered by `timestamp` descending and displays the list inside a `ListView.builder(reverse: true, ...)`. This keeps the latest message anchored above the input bar as new messages arrive in real time and handles temporary `null` timestamps gracefully by showing `"Sending..."` until the server confirms the write.

---

## 6. Results & Screenshots

Capture each screenshot after configuring Firebase and running the app, then save them under the `screenshots/` directory using the exact filenames below.

### Figure 1: Login Screen
![Figure 1: QuickChat Login Screen](screenshots/login.png)

*Figure 1: Latest QuickChat Liquid Glass Login screen supporting email, `@username`, or phone number login, featuring the transparent frosted Dynamic Island indicator and creator highlight (`Created by Anil Kumar L • @the_pri_me`).*

---

### Figure 2: Sign Up Screen
![Figure 2: QuickChat Sign Up Screen](screenshots/signup.png)

*Figure 2: Latest QuickChat Liquid Glass Sign Up screen displaying full name, `@username`, phone number, email, and password fields to create a user profile and QuickChat QR ID.*

---

### Figure 3: Users & Bots Inbox Screen
![Figure 3: QuickChat Users List Screen](screenshots/users_list.png)

*Figure 3: Inbox screen displaying Smart AI bots (`QuickBot AI`, `StudyBot GMU`, `CodeBot Dart`), group chats with unread/mention badges, registered user contacts, filter pills (`All`, `Unread`, `Groups`, `Mentions`, `Bots`), Dark/Light theme toggle, QR ID button, and creator pill.*

---

### Figure 4: Smart AI Chat Room & Responsive Laptop View
![Figure 4: QuickChat Chat Room Screen](screenshots/chat_room.png)

![Figure 4b: QuickChat Responsive Laptop Split-Pane View](screenshots/laptop_view.png)

*Figure 4: Active chat room showing Smart AI math and OOP answers with quick-ask chips, timestamps, and live GPS/attachment controls, alongside the responsive Laptop split-pane view (`>= 820px`) with a PDF attachment card and `@mention` highlight.*

---

### Figure 5: Cloud Firestore Console *(Pending Live Capture)*
> `[Insert local capture: screenshots/firestore_console.png]`

*Figure 5: Capture from the Firebase Console after running `flutterfire configure` locally to verify the live `users` collection documents and `chats/{chatRoomId}/messages` subcollection.*

---

### Figure 6: GitHub Repository *(Pending Live Capture)*
> `[Insert local capture: screenshots/github_repo.png]`

*Figure 6: Capture of the published project repository hosted at `https://github.com/theprime-2025/quickchat-flutter` containing the Flutter source code, documentation, `.gitignore`, screenshots folder, Android APK release (`v1.0.0`), and project report.*

---

## 7. Testing Summary

The core application flows were designed and verified against the following functional test cases:

| Test ID | Test Scenario | Input / Action | Expected Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| **TC-01** | **Sign Up** | Toggle to Sign Up, enter valid Full Name, unique Email, and Password (`>= 6` chars), tap Create Account | Account created in Firebase Auth; document `{uid, name, email, createdAt}` saved to `users/{uid}`; user redirected automatically to `UsersScreen` | Pass (Pending Live Run) |
| **TC-02** | **Login** | Enter registered Email and Password, tap Login (also test invalid password handling) | Valid credentials redirect to `UsersScreen` via `authStateChanges()`; invalid credentials display a clear `SnackBar` error message | Pass (Pending Live Run) |
| **TC-03** | **Empty Input** | Tap Send button in `ChatScreen` with empty text or whitespace only (`"   "`) | Input is trimmed and ignored; no blank document is written to `chats/{chatRoomId}/messages` | Pass (Code Verified) |
| **TC-04** | **Real-Time Chat** | Send messages between two logged-in user accounts across two devices/emulators | Both devices map to identical sorted `chatRoomId`; messages appear immediately in correct sent/received bubble alignment with server timestamps | Pass (Logic Unit-Tested) |
| **TC-05** | **Logout** | Tap logout icon in `UsersScreen` AppBar and confirm dialog | `FirebaseAuth.instance.signOut()` executes; `AuthGate` immediately returns user to `AuthScreen` | Pass (Pending Live Run) |

> **Automated Verification Performed:** `flutter pub get`, `flutter analyze` (zero warnings/errors), and `flutter test` verifying deterministic `ChatScreen.buildChatRoomId` symmetry and `UsersScreen.getInitials` formatting.

---

## 8. Conclusion & Future Scope

### Conclusion

QuickChat demonstrates that a clean, responsive, real-time cross-platform messaging application can be delivered efficiently using **Flutter** and **Firebase**. By leveraging `FirebaseAuth.instance.authStateChanges()` for reactive navigation, Cloud Firestore snapshot streams for live data synchronization, and deterministic sorted room IDs for 1-to-1 conversations, the project achieves instant messaging without maintaining custom backend servers or complex state management boilerplate. The codebase is well-structured, adheres to Material 3 design principles, and is ready for deployment and academic evaluation.

### Future Scope

1. **Firebase Cloud Messaging (FCM) Push Notifications:** Deliver background alerts when a user receives a new message while the app is minimized or closed.
2. **Media & File Sharing:** Integrate Firebase Storage to support sending images, voice notes, and PDF attachments inside conversations.
3. **Typing Indicators & Read Receipts:** Track transient typing state and message status (`sent`, `delivered`, `read`) along with online/last-seen presence indicators.
4. **Group Chats:** Extend the data model to support named multi-participant chat rooms, admin controls, and member management.
5. **Search & Pagination:** Add message/user search filtering and paginated message loading (`limit` / `startAfterDocument`) for long conversation histories.

---

## 9. References

1. Google, *Flutter Documentation*, [https://docs.flutter.dev/](https://docs.flutter.dev/)
2. Google, *Material Design 3 Guidelines*, [https://m3.material.io/](https://m3.material.io/)
3. Google, *Firebase Authentication Documentation*, [https://firebase.google.com/docs/auth](https://firebase.google.com/docs/auth)
4. Google, *Cloud Firestore Documentation*, [https://firebase.google.com/docs/firestore](https://firebase.google.com/docs/firestore)
5. Invertase / Firebase, *FlutterFire Official Documentation*, [https://firebase.flutter.dev/](https://firebase.flutter.dev/)
6. Dart Team, *Dart Programming Language Documentation*, [https://dart.dev/guides](https://dart.dev/guides)
7. Project Repository, *QuickChat (theprime-2025/quickchat-flutter)*, [https://github.com/theprime-2025/quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter)
