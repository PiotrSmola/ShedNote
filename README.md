<p align="center"><img src="docs/assets/logo.png" alt="ShedNote logo" width="112"></p>

# ShedNote

An offline workshop notebook for Android: what you own and where it lives, who borrowed what, which fuse
feeds which room, and when the boiler, the car or the chimney is due for its next check. Polish and English,
no account, no internet, nothing leaves the phone unless you share it.

![Start screen](docs/screenshots/en_00_start.png)

## Features

- **Items** – name, place, note, a photo (camera or gallery, cropped in the app) and one of about 50 symbols;
  filter by place; printable inventory grouped by place.
- **Loans** – lent out and borrowed, with due dates, overdue highlighting, a reminder message to share and a
  loan slip with a QR code that any phone camera can read.
- **Upkeep** – recurring checks (car inspection, boiler service, chimney sweep, smoke detectors, water
  filters…) from templates or custom, with history and notifications a week and a day before.
- **Circuits** – a photo of the switchboard with numbered markers; each circuit can cover devices, a whole
  room or part of the house; A4 sheet with the photo and the circuit table to print or share as PDF/PNG.
- **Start** – today's date, counts, what needs attention this week, quick actions, recent items and five
  random home and DIY tips out of fifty.
- **Search** across items, loans, upkeep and circuits, ignoring case and Polish letters.
- **Backup** – one ZIP with the database and photos, shared anywhere; restore checks the file before it
  replaces anything.
- **Look and feel** – light, dark and system themes, an optional festive theme, respects system font size,
  portrait and landscape, phones, tablets and foldables (list and details side by side, split at the hinge).

## Architecture highlights

- **Feature-first layers** – `domain` (plain models and rules), `data` (drift repositories, the only place
  with queries), `application` (Riverpod providers and use cases), `ui` (screens and widgets); `core` holds
  shared infrastructure and never imports features.
- **Offline by design** – no `INTERNET` permission, no analytics, no crash reporting; the only permissions
  are notifications and restoring them after a reboot.
- **SQLite with migrations** – schema versions with explicit migration steps and migration tests; folded
  `search_text` columns keep search fast and accent-insensitive.
- **Photos as files** – downscaled on import, stored by relative path, orphaned files cleaned on start;
  circuit markers are stored normalised to the image, so they stay put on any screen.
- **Paper output** – PDFs built in Dart with embedded fonts (Polish letters print correctly), sent to the
  Android print dialog or rendered to PNG for sharing.
- **Untrusted backups** – import rejects absolute paths, `..`, links and unknown files, caps sizes, checks the
  manifest and schema, unpacks into staging, checks database integrity, then restores everything in one transaction.

## Tech stack

| Area | Technologies |
|---|---|
| App | Flutter 3.50, Dart 3.14, Material 3 (`material_ui`) |
| State | Riverpod 3 |
| Storage | SQLite via drift, `shared_preferences`, app documents directory |
| Photos | `image_picker`, `image_cropper`, `image` |
| Reminders | `flutter_local_notifications`, `timezone` |
| Paper | `pdf`, `printing` |
| Backup | `archive`, `file_picker`, `share_plus` |
| Languages | `flutter_localizations`, ARB files (PL, EN) |
| Quality | `flutter_test`, widget and screenshot tests, `flutter analyze`, GitHub Actions |

## Install the beta

1. Open [Releases](https://github.com/PiotrSmola/ShedNote/releases) and download `shednote-v….apk` from the
   newest pre-release.
2. Open the file on the phone. If Android asks, allow installing apps from this source (the browser or the
   file manager you used).
3. Start ShedNote. Android 13+ asks once for notifications when the first reminder is due.

Android 7.0 or newer is required. A beta may be signed with a different key than the next one; if an update
refuses to install, export a backup, uninstall, install the new APK and restore.

## Contributing

Scope lives in [docs/PLAN.md](docs/PLAN.md); see also the [contribution rules](CONTRIBUTING.md).

## Prerequisites

- Flutter 3.50.1 (Dart 3.14)
- Android SDK with platform 37, Java 21

## Quick start

```bash
git clone https://github.com/PiotrSmola/ShedNote.git
cd ShedNote
flutter pub get
dart run build_runner build
flutter run
```

## Development commands

```bash
# generate drift code and localisations
dart run build_runner build
flutter gen-l10n

# quality gate (runs in CI on every pull request)
dart format lib test
flutter analyze
flutter test --timeout 60s

# phone-sized screenshots (PL/EN, dark, festive, 200% text, landscape, tablet, foldable) in build/screenshots
SCREENSHOTS=1 flutter test test/screenshots

# release APK
flutter build apk --release
```

## Releases

Pushing a tag `v*` builds the release APK and publishes it as a GitHub pre-release
(`.github/workflows/release.yml`). To sign it with a stable key, add these repository secrets:
`KEYSTORE_BASE64` (the keystore, base64-encoded), `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`. Without
them the APK is signed with a temporary debug key. Keystores and `key.properties` are never committed.

## Privacy

Everything is stored in the app's private storage on the phone. Android Auto Backup is off; the backup is
the ZIP you export. Nothing is sent anywhere unless you share it yourself.

## Screenshots

| Start | Items | Item |
|---|---|---|
| ![Start](docs/screenshots/en_00_start.png) | ![Items](docs/screenshots/en_02_items.png) | ![Item](docs/screenshots/en_03_item_lent.png) |

| Loans | Upkeep | Switchboard |
|---|---|---|
| ![Loans](docs/screenshots/en_05_loans_lent_out.png) | ![Upkeep](docs/screenshots/en_16_upkeep.png) | ![Switchboard](docs/screenshots/en_13_board.png) |

| Dark | Festive | 200% text |
|---|---|---|
| ![Dark](docs/screenshots/pl_20_start_dark.png) | ![Festive](docs/screenshots/pl_40_start_festive.png) | ![Large text](docs/screenshots/pl_10_start_text_200.png) |

| Tablet | Foldable |
|---|---|
| ![Tablet](docs/screenshots/en_30_start_tablet.png) | ![Foldable](docs/screenshots/pl_51_items_fold.png) |
