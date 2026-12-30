# QuickChat

A real-time, cross-platform 1-to-1 chatting application built with **Flutter**, **Firebase Authentication**, and **Cloud Firestore**.

- **Repository:** https://github.com/theprime-2025/quickchat-flutter
- **Academic Project Report:** [REPORT.md](./REPORT.md)
- **Author:** Anilkumar (GM University, Academic Year 2026–2027)

## Features

- **Cinematic Launch Splash Animation** (`lib/screens/splash_screen.dart`) inspired by JioHotstar/YouTube: deep aurora stage, expanding radial glow ring, spring-pop logo with diagonal shimmer sweep, wordmark reveal, and glowing progress bar.
- **Responsive Mobile + Laptop / Desktop Version** (`lib/screens/responsive_home.dart`): automatically renders a single-pane inbox on phones (`< 820px`) and a wide two-pane frosted Liquid Glass split-screen window (Inbox sidebar + live Chat workspace) on laptops/tablets (`>= 820px`).
- **Animated Colorful Liquid Glass UI** using real-time `BackdropFilter` blur, smoothly drifting indigo/cyan/pink/violet/teal radial orbs (`lib/widgets/glass_surface.dart`), staggered list entrances, pop-in chat bubbles, and slide/fade route transitions.
- **Transparent Glass Dynamic Island Notifications** (`lib/widgets/dynamic_island.dart`) built with `BackdropFilter` blur and translucent tinted gradients, expanding smoothly for incoming messages, `@mentions`, group alerts, and bot replies.
- **Username, Phone Number & Email Auth** supporting login by email, `@username`, or phone number with smooth animated form transitions.
- **My QuickChat ID QR Code** (`lib/widgets/qr_id_sheet.dart`) via `qr_flutter` inside the main screen with scale-in animation and Copy ID action.
- **Smart AI Bots & Typing Indicator** (`lib/services/bot_service.dart`, `lib/widgets/typing_indicator.dart`) — *QuickBot AI*, *StudyBot GMU*, and *CodeBot Dart* with animated 3-dot thinking indicator, quick-ask prompt chips, bold/code markdown formatting, and accurate answers for math (`(12+8)*5`, `sqrt(144)`, `20% of 500`), unit conversions, OOP/DBMS/DSA/Python/Java/Flutter/AI, Science, Capitals, Time/Date, and GMU viva Q&A.
- **Inbox Filters: All, Unread, Groups, Mentions, Bots** with unread count pills, `@mention` highlighting, and a New Group Chat creator.
- **File Attachments** using `file_picker` (`^13.6.3`) rendered inside frosted attachment cards in any chat thread.
- **Real-Time 1-to-1 Messaging** using deterministic sorted `chatRoomId` (`[uid1, uid2].sort().join('_')`) and server-side timestamps.

## Screenshots

| Login Screen | Sign Up Screen | Users List |
| :---: | :---: | :---: |
| ![Login Screen](screenshots/login.png) | ![Sign Up Screen](screenshots/signup.png) | ![Users List](screenshots/users_list.png) |

| Chat Room | Firestore Console | GitHub Repository |
| :---: | :---: | :---: |
| ![Chat Room](screenshots/chat_room.png) | ![Firestore Console](screenshots/firestore_console.png) | ![GitHub Repository](screenshots/github_repo.png) |

> See [`screenshots/README.md`](screenshots/README.md) for the exact list of required screenshot filenames.

## Tech Stack

| Layer | Technology / Package | Version / Service |
| --- | --- | --- |
| Frontend Framework | Flutter | 3.50.0 (Mobile, Web & Desktop) |
| Language | Dart | ^3.14.0 |
| Firebase Core | `firebase_core` | ^5.3.0 |
| Authentication | `firebase_auth` | ^7.2.0 (Email / Username / Phone lookup) |
| Real-Time Database | `cloud_firestore` | ^7.3.0 |
| QR Code ID | `qr_flutter` | ^4.1.0 |
| File Attachments | `file_picker` | ^13.6.3 |
| Version Control | Git & GitHub | [quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter) |

## Project Structure

```text
quickchat-flutter/
├── lib/
│   ├── main.dart                  # Firebase init, SplashScreen -> AuthGate -> ResponsiveHome
│   ├── services/
│   │   └── bot_service.dart       # Smart AI engine (math, CS, AI, GK, viva)
│   ├── widgets/
│   │   ├── glass_surface.dart     # Animated colorful GlassBackground & GlassContainer
│   │   ├── dynamic_island.dart    # Transparent frosted glass Dynamic Island pill
│   │   ├── typing_indicator.dart  # 3-dot bouncing glass typing indicator bubble
│   │   └── qr_id_sheet.dart       # Animated scannable QuickChat QR ID modal
│   └── screens/
│       ├── splash_screen.dart     # JioHotstar/YouTube-style launch splash animation
│       ├── auth_screen.dart       # Username, phone, email auth & animations
│       ├── responsive_home.dart   # Auto mobile single-pane / laptop split-pane
│       ├── users_screen.dart      # Filters (All/Unread/Groups/Mentions/Bots), QR & groups
│       └── chat_screen.dart       # 1-to-1, groups, bots, markdown, prompts & files
├── screenshots/
│   └── README.md                  # Required screenshot checklist
├── test/
│   └── widget_test.dart           # Unit tests for room ID, math, AI, mentions & sizes
├── pubspec.yaml                  # Project dependencies
├── .gitignore                    # Standard Flutter ignores + optional secrets
├── README.md                     # Project overview & setup guide
└── REPORT.md                     # Ready-to-submit college project report
```

## Setup & Run Instructions

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.50.0`, Dart `^3.14.0`, using `material_ui`)
- [Firebase CLI](https://firebase.google.com/docs/cli) and [FlutterFire CLI](https://firebase.flutter.dev/docs/cli/)
- A Firebase project with **Email/Password Authentication** and **Cloud Firestore** enabled

### 1. Clone the repository

```bash
git clone https://github.com/theprime-2025/quickchat-flutter.git
cd quickchat-flutter
```

### 2. Install Flutter dependencies

```bash
flutter pub get
```

### 3. Configure Firebase with FlutterFire

```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure
```

After `flutterfire configure` generates `lib/firebase_options.dart`, open `lib/main.dart`, uncomment:

```dart
import 'firebase_options.dart';
```

and pass `options: DefaultFirebaseOptions.currentPlatform` into `Firebase.initializeApp(...)`.

### 4. Recommended Firestore Security Rules

In the Firebase Console → **Firestore Database** → **Rules**, apply rules ensuring only authenticated users can read/write and users only write their own profile or participate in rooms they belong to:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null;
      allow create, update: if request.auth != null && request.auth.uid == userId;
      allow delete: if false;
    }

    match /chats/{chatRoomId} {
      allow read, write: if request.auth != null &&
        request.auth.uid in chatRoomId.split('_');

      match /messages/{messageId} {
        allow read: if request.auth != null &&
          request.auth.uid in chatRoomId.split('_');
        allow create: if request.auth != null &&
          request.auth.uid in chatRoomId.split('_') &&
          request.resource.data.senderId == request.auth.uid &&
          request.resource.data.text is string &&
          request.resource.data.text.size() > 0;
        allow update, delete: if false;
      }
    }
  }
}
```

### 5. Run the application

```bash
flutter run
```

### 6. Verify with analyzer & tests

```bash
flutter analyze
flutter test
```

## License

This project is developed for academic submission at **GM University** (2026–2027).
