# QuickChat

A real-time, cross-platform 1-to-1 chatting application built with **Flutter**, **Firebase Authentication**, and **Cloud Firestore**.

- **Repository:** https://github.com/theprime-2025/quickchat-flutter
- **Academic Project Report:** [REPORT.md](./REPORT.md)
- **Author:** Anilkumar (GM University, Academic Year 2026–2027)

## Features

- **iOS-Style Liquid Glass UI** using real-time `BackdropFilter` blur, ambient luminous radial orbs, specular glass borders, and floating translucent headers & input pills (`lib/widgets/glass_surface.dart`).
- **Material 3 Theme** powered by a cohesive `Colors.indigo` seed theme.
- **Persistent Authentication** via a `StreamBuilder` listening to `FirebaseAuth.instance.authStateChanges()`.
- **Login & Sign Up Toggle** with form validation, password visibility toggle, user-friendly error messages, and automatic user profile storage (`uid`, `name`, `email`, `createdAt`) in Firestore.
- **Live Users Directory** streaming all other registered users in real time with translucent `CircleAvatar` initials and a confirmation-guarded logout action.
- **Real-Time 1-to-1 Messaging** using a deterministic sorted `chatRoomId` (`[uid1, uid2].sort().join('_')`), distinct glass sent/received bubbles, timestamp ordering, and empty-input protection.

## Screenshots

| Login Screen | Sign Up Screen | Users List |
| :---: | :---: | :---: |
| ![Login Screen](screenshots/login.png) | ![Sign Up Screen](screenshots/signup.png) | ![Users List](screenshots/users_list.png) |

| Chat Room | Firestore Console | GitHub Repository |
| :---: | :---: | :---: |
| ![Chat Room](screenshots/chat_room.png) | ![Firestore Console](screenshots/firestore_console.png) | ![GitHub Repository](screenshots/github_repo.png) |

> See [`screenshots/README.md`](screenshots/README.md) for the exact list of required screenshot filenames.

## Tech Stack

| Layer | Technology | Version / Service |
| --- | --- | --- |
| Frontend Framework | Flutter | 3.50.0 (Material 3) |
| Language | Dart | ^3.14.0 |
| Firebase Core | `firebase_core` | ^5.3.0 |
| Authentication | `firebase_auth` | ^7.2.0 (Email / Password) |
| Real-Time Database | `cloud_firestore` | ^7.3.0 |
| Version Control | Git & GitHub | [quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter) |

## Project Structure

```text
quickchat-flutter/
├── lib/
│   ├── main.dart                 # Firebase init, Material 3 indigo theme, AuthGate
│   ├── widgets/
│   │   └── glass_surface.dart    # GlassBackground & GlassContainer (BackdropFilter)
│   └── screens/
│       ├── auth_screen.dart      # Login & Sign Up toggle, frosted glass card
│       ├── users_screen.dart     # Floating glass bar & live Firestore user cards
│       └── chat_screen.dart      # Floating glass header, bubbles & input pill
├── screenshots/
│   └── README.md                 # Required screenshot checklist
├── test/
│   └── widget_test.dart          # Unit tests for chatRoomId and initials logic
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
