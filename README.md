<div align="center">

# 🧘‍♀️ Tua Pilates Studio

**A cross-platform mobile app for class scheduling, bookings, and studio management**

[![Flutter](https://img.shields.io/badge/Flutter-3.2+-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.2+-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-34A853?style=for-the-badge&logo=android&logoColor=white)](https://flutter.dev)

*Built for [Tua Pilates Studio](https://tuapilatesstudio.com/) — manage memberships, classes, and reservations from one elegant app.*

</div>

---

## ✨ About

**Tua Pilates Studio** is a production-ready Flutter mobile application designed for a Pilates studio chain. It connects members, instructors, and administrators through role-based dashboards backed by Firebase.

Members browse the class schedule and book sessions. Instructors create and manage their own classes. Administrators oversee users, branches, packages, reports, and the full booking lifecycle.

---

## 🚀 Features

### 👤 Members
- 🔐 Email & password authentication
- 📅 Browse the weekly class schedule
- 🎫 Book and cancel class reservations
- 📦 View assigned packages and remaining sessions
- 👤 Personal dashboard with booking history

### 🏋️ Instructors
- ➕ Create new classes
- 📋 Manage assigned classes and attendees
- 🔄 Real-time updates from Firestore

### 🛡️ Administrators
- 👥 User management (members, instructors, roles)
- 🏢 Branch management
- 📚 Class & class-type management
- 🎟️ Package assignment and member reservations
- 📊 Reports and studio analytics
- 🔑 Password management for users

### 🌐 Additional
- 🇹🇷 Turkish localization (`tr_TR`)
- 🕐 Europe/Istanbul timezone support
- 🌍 WebView integration for studio website registration

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|------------|
| **Framework** | Flutter (Material 3) |
| **Language** | Dart 3.2+ |
| **State Management** | Provider |
| **Authentication** | Firebase Auth |
| **Database** | Cloud Firestore |
| **Localization** | `flutter_localizations`, `intl` |
| **Date & Time** | `timezone`, `datetime_picker_formfield_new` |
| **Web Content** | `webview_flutter` |
| **Utilities** | `uuid` |

---

## 🏗️ Architecture

The app follows a **layered, service-oriented architecture** with clear separation of concerns:

```mermaid
flowchart TB
    subgraph UI["🖥️ Presentation Layer"]
        AW[AuthWrapper]
        AD[Admin Dashboard]
        ID[Instructor Dashboard]
        MD[Member Dashboard]
        AS[Auth Screen]
    end

    subgraph Services["⚙️ Service Layer"]
        AUTH[AuthService]
        USER[UserService]
        CLASS[ClassService]
        BOOK[BookingService]
        ADMIN[AdminService]
    end

    subgraph Data["☁️ Data Layer"]
        FA[Firebase Auth]
        FS[Cloud Firestore]
    end

    AW --> AS
    AW --> AD
    AW --> ID
    AW --> MD

    AD & ID & MD --> AUTH & USER & CLASS & BOOK & ADMIN

    AUTH --> FA
    USER & CLASS & BOOK & ADMIN --> FS
```

### 📁 Project Structure

```
lib/
├── main.dart                 # App entry point, theme & Firebase init
├── firebase_options.dart     # Generated Firebase config (not in repo)
├── models/                   # Data models (User, Class, Booking, Branch…)
├── services/                 # Business logic & Firestore access
│   ├── auth_service.dart
│   ├── user_service.dart
│   ├── class_service.dart
│   ├── booking_service.dart
│   └── admin_service.dart
└── screens/
    ├── auth_wrapper.dart     # Role-based routing
    ├── auth_screen.dart
    ├── dashboard_screen.dart
    ├── admin_dashboard_screen.dart
    ├── instructor_dashboard_screen.dart
    ├── web_kayit_ekrani.dart
    ├── tabs/                 # Member tabs
    ├── admin_tabs/           # Admin tabs & widgets
    └── instructor_tabs/      # Instructor tabs
```

### 🔐 Role-Based Routing

After authentication, `AuthWrapper` loads the user profile from Firestore and routes to the appropriate dashboard:

| Role | Dashboard |
|------|-----------|
| `isAdmin: true` | Admin Panel |
| `role: instructor` | Instructor Panel |
| `role: member` | Member Panel |

---

## 📋 Prerequisites

Before you begin, ensure you have the following installed:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) **≥ 3.2.3**
- [Dart SDK](https://dart.dev/get-sdk) **≥ 3.2.3** (bundled with Flutter)
- [Android Studio](https://developer.android.com/studio) or [VS Code](https://code.visualstudio.com/) with Flutter extensions
- A physical device or emulator (Android / iOS)
- A [Firebase](https://console.firebase.google.com/) project with **Authentication** and **Cloud Firestore** enabled

---

## ⚙️ Getting Started

### 1️⃣ Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/tua-pilates-studio.git
cd tua-pilates-studio
```

### 2️⃣ Install dependencies

```bash
flutter pub get
```

### 3️⃣ Configure Firebase

Firebase configuration files are **not committed** to the repository for security. Generate them locally:

```bash
# Install FlutterFire CLI (one-time)
dart pub global activate flutterfire_cli

# Link your Firebase project and generate platform configs
flutterfire configure
```

This creates:
- `lib/firebase_options.dart`
- `android/app/google-services.json`
- `ios/Runner/GoogleService-Info.plist` (when iOS is configured)

> **Firebase Console setup:** Enable **Email/Password** sign-in under Authentication, and create the required Firestore collections (`users`, `classes`, `bookings`, `branches`, `classTypes`).

### 4️⃣ Run the app

```bash
# List available devices
flutter devices

# Run in debug mode
flutter run

# Run on a specific device
flutter run -d <device_id>
```

### 5️⃣ Build for release

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Play Store)
flutter build appbundle --release

# iOS (requires macOS + Xcode)
flutter build ios --release
```

### 6️⃣ Generate app icons (optional)

```bash
flutter pub run flutter_launcher_icons
```

---

## 🔒 Security Notes

- Never commit `firebase_options.dart`, `google-services.json`, or `GoogleService-Info.plist`
- Store Android signing keys (`*.keystore`, `key.properties`) outside version control
- Use Firebase Security Rules to protect Firestore collections in production

---

## 📱 Screenshots

> *Add screenshots of the member dashboard, class schedule, and admin panel here.*

---

## 📄 License

This project is proprietary software developed for **Tua Pilates Studio**. All rights reserved.

---

<div align="center">

**Made with 💪 and ☕ for the Tua Pilates community**

</div>
