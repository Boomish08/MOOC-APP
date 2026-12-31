# Notifyloop

> **Platform:** Android & Web (Flutter)  
> **Latest Release:** `v1.0.0` — [`apk/notifyloop-1.0.0.apk`](apk/notifyloop-1.0.0.apk) (59.3 MB)  
> **Status:** `Completed`

---

## Description

Notifyloop is a booking, payment, and reminder management application built for event professionals such as photographers, planners, decorators, and entertainers. It replaces scattered spreadsheets and notes with a unified workspace to track client bookings, venues, event dates, and installment payments. Users can create and edit bookings with service categories, log partial or full payments, and view upcoming events and payment deadlines on an interactive monthly calendar. All records are stored locally on the device using SQLite (`sqflite` on mobile and `sqflite_common_ffi_web` on web) for reliable offline access. Configurable local notifications remind users ahead of upcoming events and unpaid due dates at their preferred advance days and time. Built-in JSON backup/restore and CSV export make it easy to safeguard data or share booking records, all wrapped in a clean Material 3 interface with smooth fade-slide transitions and clear validation.

---

## Outcome

- **User Impact:** Streamlines client booking management, balance tracking, and deadline reminders in one offline-first mobile and web app.
- **Functional Deliverable:** Complete Flutter application with Home, Bookings, Calendar, and Settings screens, local SQLite storage, local notifications, JSON backup/restore, CSV export, and a compiled release APK (`notifyloop-1.0.0.apk`).
- **Quality & Reliability:** Verified with `flutter analyze` (0 errors), `flutter test` (14/14 tests passing), and a release APK build (`flutter build apk --release`).

---

## Technology Used

| Category | Technology / Tool |
|---|---|
| **Framework & Language** | Flutter, Dart |
| **UI & Design** | Material 3 (`material_ui`, light/dark themes, `AnimatedSwitcher` fade-slide transitions, responsive layout) |
| **State Management** | `ChangeNotifier` (`BookingController`, `SettingsController`) |
| **Local Storage / DB** | SQLite (`sqflite`, `sqflite_common_ffi_web`) with `SharedPreferences` settings & legacy migration |
| **Notifications & Device APIs** | `flutter_local_notifications`, `timezone`, `flutter_timezone`, `file_picker`, `share_plus`, `package_info_plus` |
| **Testing & Quality** | `flutter_test`, `sqflite_common_ffi`, `flutter analyze` |
| **Version Control** | Git, GitHub (`/commit` progression changelog workflow) |

---

## Key Features

- **Bookings & Payment Tracking:** Create, search, edit, and delete bookings with service categories, venues, fee/paid/balance tracking, and payment history logs.
- **Monthly Calendar:** Interactive month view with distinct markers for event dates and unpaid payment deadlines; tap any date to inspect related bookings.
- **SQLite Persistence:** Automatically stores bookings and payment entries in a local SQLite database and loads saved records on app startup.
- **Local Reminders:** Schedules device notifications for upcoming events and payment due dates with configurable advance days and notification time.
- **JSON Backup & Restore:** Export all bookings and payment histories as a structured JSON backup, and restore from a backup file after explicit confirmation.
- **CSV Export:** Export booking records as RFC-4180 CSV and share directly via the system share sheet.

---

## Latest Release & APK Download

- **Version:** `v1.0.0`
- **APK File (Local Repo):** [`apk/notifyloop-1.0.0.apk`](apk/notifyloop-1.0.0.apk) (59.3 MB)
- **Direct Download (GitHub Raw, after push):** [Download `notifyloop-1.0.0.apk`](https://github.com/Boomish08/MOOC-APP/raw/main/apk/notifyloop-1.0.0.apk)
- **GitHub Releases:** [View Releases](https://github.com/Boomish08/MOOC-APP/releases)
- **Build Command:** `flutter build apk --release -t lib/main.dart`
- **Changelog Entry:** See [CHANGELOG.md](CHANGELOG.md) for the release history and commit progression.

---

## Project Structure

```text
.
├── Source-Code/        # Flutter application (lib/, android/, web/, test/, pubspec.yaml)
├── apk/                # Compiled release APK (notifyloop-1.0.0.apk)
├── assets/
│   └── screenshots/    # App screenshots
├── .agents/            # Commit progression changelog builder skill
├── setup/              # Setup scripts & workflow instructions
├── CHANGELOG.md        # Two-commit progression log & release history
└── README.md           # Project overview & latest release documentation
```

---

## Getting Started (How to Run)

### Prerequisites
- Flutter SDK (latest stable)
- Android Studio / Android SDK & JDK (for Android builds)
- Git

### Run Locally
```bash
# 1. Clone the repository
git clone https://github.com/Boomish08/MOOC-APP.git
cd MOOC-APP

# 2. Install Flutter dependencies
cd Source-Code
flutter pub get

# 3. Run the app
flutter run
```

### Build Release APK
```bash
cd Source-Code
flutter build apk --release -t lib/main.dart
```
Copy `Source-Code/build/app/outputs/flutter-apk/app-release.apk` to `apk/notifyloop-1.0.0.apk`.

---

## Testing & Verification

| Check | Command | Result |
|---|---|---|
| Static Analysis | `flutter analyze` | PASS (0 errors) |
| Unit & Widget Tests | `flutter test` | PASS (14/14 tests passed) |
| Release Build | `flutter build apk --release -t lib/main.dart` | PASS (`notifyloop-1.0.0.apk`, 59.3 MB) |

---

## Limitations & Future Scope

- **Current Limitations:** Data is stored locally on the device (no cloud sync or multi-user authentication).
- **Future Enhancements:** Cloud backup sync, multi-device login, and automated client invoice PDFs.

---

## Changelog

Every milestone is tracked using a two-commit progression workflow.  
View the full history in [CHANGELOG.md](CHANGELOG.md).
