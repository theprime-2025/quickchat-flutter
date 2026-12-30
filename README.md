# QuickChat

A real-time, cross-platform 1-to-1 chatting application built with **Flutter**, **Firebase Authentication**, and **Cloud Firestore**.

- **Repository:** https://github.com/theprime-2025/quickchat-flutter
- **Live Web Demo:** https://theprime-2025.github.io/quickchat-flutter/
- **Download Android APK:** [Download `QuickChat-release.apk` (v1.0.0, 50 MB)](https://github.com/theprime-2025/quickchat-flutter/releases/download/v1.0.0/QuickChat-release.apk) | [Release Page (`v1.0.0`)](https://github.com/theprime-2025/quickchat-flutter/releases/tag/v1.0.0)
- **Academic Project Report:** [REPORT.md](./REPORT.md)
- **Created by:** **Anil Kumar L** (`@the_pri_me`) — GM University, Academic Year 2026–2027

![QuickChat Laptop Split-Pane View](screenshots/laptop_view.png)

## Features

- **Light & Black (AMOLED Dark) Glass Themes** (`lib/services/theme_controller.dart`) — instant Sun/Moon toggle across login, inbox, desktop split-pane, QR sheet, chat bubbles, and Dynamic Island.
- **Aurora Ribbons & 3D Flip Launch Splash + Sound FX** (`lib/screens/splash_screen.dart`, `assets/sounds/launch_chime.wav`) — 3D emblem flip with staggered `QuickChat` letter reveal and a soft Cmaj9 harmonic chime via `audioplayers`.
- **Responsive Mobile + Laptop / Desktop Version** (`lib/screens/responsive_home.dart`) — seamless single-pane mobile navigation (`< 820px`) and instant-switching two-pane frosted glass laptop layout (`>= 820px`).
- **Real-Time Live GPS Location Sharing** (`geolocator`) — shares actual device/browser GPS coordinates with live movement updates, `Stop` control, and clear permission/error banners (never mocks coordinates).
- **Transparent Glass Dynamic Island Notifications** (`lib/widgets/dynamic_island.dart`) — frosted `BackdropFilter` translucent notification pill adapting to Light & Black themes.
- **Username, Phone Number & Email Auth** supporting login by email, `@username`, or phone number.
- **My QuickChat ID QR Code** (`lib/widgets/qr_id_sheet.dart`) via `qr_flutter` inside the main screen with Copy ID action.
- **Smart AI Bots & Typing Indicator** (`lib/services/bot_service.dart`, `lib/widgets/typing_indicator.dart`) — accurate answers for math, percentages, unit conversions, CS/OOP/DBMS/Python/Java/AI/Flutter, Science, Capitals, Time/Date, and GMU viva Q&A.
- **Inbox Filters: All, Unread, Groups, Mentions, Bots** with unread count pills, `@mention` highlighting, and a New Group Chat creator.
- **File Attachments** using `file_picker` (`^13.6.3`) rendered inside frosted attachment cards.
- **Creator Highlight Badge** — displays **Created by Anil Kumar L • `@the_pri_me`** across splash, login, and inbox.

## Screenshots

*All screenshots below are captured directly from the latest QuickChat Liquid Glass interactive demo (`splash.png`, `login.png`, `users_list.png`, `signup.png`, `chat_room.png`, `laptop_view.png`, `dark_theme.png`).*

| Splash (Aurora 3D Flip) | Login Screen | Sign Up Screen |
| :---: | :---: | :---: |
| ![Splash Screen](screenshots/splash.png) | ![Login Screen](screenshots/login.png) | ![Sign Up Screen](screenshots/signup.png) |

| Users & Bots Inbox | Smart AI Chat Room |
| :---: | :---: |
| ![Users List](screenshots/users_list.png) | ![Chat Room](screenshots/chat_room.png) |

### Laptop Split-Pane — AMOLED Black Theme

![QuickChat AMOLED Black Theme](screenshots/dark_theme.png)

> **Pending live captures:** `screenshots/firestore_console.png` (Firebase Console after running `flutterfire configure` locally) and `screenshots/github_repo.png` are not yet added — see [`screenshots/README.md`](screenshots/README.md).
>
> **Note on the APK:** The pre-built `QuickChat-release.apk` runs in **offline preview mode** (Smart AI bots, Light/Black themes, QR ID, laptop split-pane, attachments, and splash chime work immediately) until you add your own `google-services.json` via `flutterfire configure` and rebuild locally for live Firebase Auth & Firestore sync.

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
| Real-Time GPS Location | `geolocator` | ^14.0.1 |
| Launch Sound FX | `audioplayers` | ^6.8.1 (`assets/sounds/launch_chime.wav`) |
| Version Control | Git & GitHub | [quickchat-flutter](https://github.com/theprime-2025/quickchat-flutter) |

## Project Structure

```text
quickchat-flutter/
├── assets/
│   └── sounds/launch_chime.wav    # Soft Cmaj9 launch chime sound FX
├── lib/
│   ├── main.dart                  # Light/Black themes, SplashScreen -> AuthGate -> ResponsiveHome
│   ├── services/
│   │   ├── theme_controller.dart  # Global Light/Dark ThemeMode & sound toggle
│   │   └── bot_service.dart       # Smart AI engine (math, CS, AI, GK, viva)
│   ├── widgets/
│   │   ├── glass_surface.dart     # Calm Light & Black GlassBackground & GlassContainer
│   │   ├── dynamic_island.dart    # Transparent frosted glass Dynamic Island pill
│   │   ├── typing_indicator.dart  # 3-dot bouncing glass typing indicator bubble
│   │   └── qr_id_sheet.dart       # Scannable QuickChat QR ID modal
│   └── screens/
│       ├── splash_screen.dart     # Minimal splash reveal + chime + creator highlight
│       ├── auth_screen.dart       # Username, phone, email auth & theme toggle
│       ├── responsive_home.dart   # Auto mobile single-pane / laptop split-pane
│       ├── users_screen.dart      # Filters, QR, groups, theme toggle & creator pill
│       └── chat_screen.dart       # 1-to-1, groups, bots, live GPS & file attachments
├── screenshots/
│   └── README.md                  # Required screenshot checklist
├── test/
│   └── widget_test.dart           # Unit tests for room ID, GPS, math, AI & mentions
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
