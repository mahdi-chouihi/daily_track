# Daily Track

A clean, offline-first Flutter time-tracking mobile application with local SQLite persistence, date-based activity filtering, and PDF report exports.

## Demo

https://github.com/user-attachments/assets/6a3fe0b4-4d7f-42ae-ad8f-7c6ea1d4bd6f

## Screenshots

<p align="center">
  <img src="screenshots/home.jpg" width="220" alt="Home Screen" />
  <img src="screenshots/history.jpg" width="220" alt="History View" />
  <img src="screenshots/pdf_export.jpg" width="220" alt="PDF Export" />
</p>

## Features

- **Activity Tracking:** Log and manage daily activities with persistent local storage.
- **Historical Filtering:** Browse and filter past records by specific date (`getActivitiesByDate`).
- **Offline First:** Uses SQLite (`sqflite`) so all data stays directly on the device with no internet connection required.
- **PDF Export:** Generate and print formatted activity reports using `pdf` and `printing`.
- **French Locale Support:** Date formatting localized in French via `intl`.
- **Custom Branding:** Custom launcher icon and clean Material 3 blue `AppBar` theme.

## Tech Stack

- **Framework:** Flutter (Dart)
- **Database:** `sqflite` & `path`
- **Localization:** `intl` (`fr_FR`)
- **PDF & Printing:** `pdf` & `printing`
- **UI & Assets:** Material Design, custom font (`Amiri`), `flutter_launcher_icons`

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart `^3.14.3`)
- A physical Android device or emulator *(Note: `sqflite` does not support Flutter Web.)*

### Run Locally

```bash
git clone [https://github.com/mahdi-chouihi/daily_track.git](https://github.com/mahdi-chouihi/daily_track.git)
cd daily_track
flutter pub get
flutter run


