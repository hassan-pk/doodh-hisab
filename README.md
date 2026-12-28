# دودھ حساب · Doodh Hisab

**روز کا دودھ، آسان حساب — daily milk, simple Hisab.**

[![Flutter checks](https://github.com/hassan-pk/doodh-hisab/actions/workflows/flutter.yml/badge.svg)](https://github.com/hassan-pk/doodh-hisab/actions/workflows/flutter.yml)
[![Latest release](https://img.shields.io/github/v/release/hassan-pk/doodh-hisab)](https://github.com/hassan-pk/doodh-hisab/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Android 7+](https://img.shields.io/badge/Android-7%2B-24594C.svg)](https://github.com/hassan-pk/doodh-hisab/releases/latest)

An offline milk diary built for a mother in Pakistan. Large quantities, clear pictures, and Urdu-first labels make daily recording easy. No login, backend, Firebase, advertising, or internet connection is needed.

**[Download the Android APK](https://github.com/hassan-pk/doodh-hisab/releases/latest/download/Doodh-Hisab.apk)** · [Release notes](CHANGELOG.md) · [Report a bug](https://github.com/hassan-pk/doodh-hisab/issues/new/choose)

<p>
  <img src="docs/home-device.png" width="260" alt="Urdu-first Today screen with four large milk quantity buttons">
  <img src="docs/walkthrough-device.png" width="260" alt="The one-time Urdu and English walkthrough explaining one-tap recording">
</p>

## Made for everyday use

- **One tap:** choose ½ L, 1 L, 1½ L or 2 L; today's quantity saves immediately. Another tap updates it.
- **Other quantities:** large plus/minus buttons adjust milk in ¼-litre steps. No milk is an explicit 0 L record.
- **Easy corrections:** tap a day in Record. Paid dates show a warning before changes.
- **Simple Hisab:** enter the price per litre, see the payable rupees, then confirm payment.
- **Flexible periods:** settle on any date; the next bill starts the day after the last closing.
- **Friendly design:** Urdu above smaller English, truck-art ornaments, large targets, haptic feedback, and subtle animations that respect reduced motion.
- **A short introduction:** a skippable walkthrough explains Today, Record and Hisab once.

## Install

Download **Doodh-Hisab.apk** from the [latest release](https://github.com/hassan-pk/doodh-hisab/releases/latest). Open it on an Android phone and follow the installation prompts. Android 7.0 or newer is required; the universal APK includes ARM64, ARMv7 and x86_64.

Each installation starts with its own local diary. No household milk records are included in the APK. Data stays in the app's private SQLite database; clearing app storage or uninstalling removes it, and Android automatic backup is disabled. Use the shield button on Today to save or send a backup file and to restore it. There is no cloud sync.

## Run from source

Use **Flutter 3.41.9 / Dart 3.11.5** with a configured Android SDK and a device or emulator.

```sh
git clone https://github.com/hassan-pk/doodh-hisab.git
cd doodh-hisab
flutter pub get
flutter run
```

Android is the primary target. An iOS runner is included, but its build is unverified and requires macOS, Xcode and CocoaPods. Web and Windows runners are not included because production persistence uses mobile `sqflite`.

## Development checks

```sh
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze lib test tool
flutter test
dart tool/domain_smoke.dart
```

The project has **16 repository/widget tests** and **10 domain smoke checks**. Coverage includes same-day updates, exact decimal billing, settlement snapshots, calendar boundaries, closed-date edits, Urdu quantity/payment controls, reduced motion, and walkthrough completion/relaunch. Layout checks cover 320×640 at 1.6× text scaling. GitHub Actions runs these checks on pushes and pull requests.

The release APK was built, its signature verified, and it was installed on an RMX5000 running Android 16. Urdu rendering and the first-run walkthrough were visually checked. See [verification details](docs/verification.md).

## How billing works

Milk is stored as integer **millilitres**, in 250 ml increments. Prices and amounts use integer **paisa**. The total is rounded once to the nearest paisa, so floating-point calculations cannot drift across entries.

Before the first payment, the period starts at the earliest recorded local calendar date. After a payment, it starts the calendar day after the previous closing. The selected closing date defaults to today. Missing records are not treated as zero milk.

Closing saves an immutable snapshot of the date range, litres, rate, amount and timestamp, in one transaction. Underlying milk entries remain available. A later correction to a paid date preserves the payment snapshot and does not bill that milk again. Dates at or before the last closing are protected, including previously unrecorded dates.

## Architecture

```text
lib/
  app/                  App shell, theme and ChangeNotifier state
  core/                 Bilingual labels, formatting and pure calculations
  data/                 Immutable models and SQLite repository
  features/
    home/               Immediate daily recording
    history/            Month navigation and corrections
    settlement/         Bills, payments and snapshot details
    onboarding/         One-time walkthrough
  shared/               Quantity controls, cards, motion and artwork
assets/                 Original SVG and bundled Urdu font
test/                   Repository and widget regression tests
tool/                   Independent domain checks
docs/                   Design notes, verification and device screenshots
```

SQLite schema version 1 has `milk`, `settlements` and `settings` tables. A unique date constraint prevents duplicate daily entries. The walkthrough flag and last paid rate use the existing settings table.

Dependencies have a specific role: `sqflite` for persistence, `path` for database paths, `intl` for formatting, `share_plus` and `file_picker` for backups and receipts, and Flutter's `flutter_localizations` for the Urdu calendar. `flutter_lints` and `sqflite_common_ffi` support development checks. State uses Flutter's built-in `ChangeNotifier`.

## Build an APK

```sh
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. Release binaries are distributed through [GitHub Releases](https://github.com/hassan-pk/doodh-hisab/releases), rather than committed into source control.

The current household-installation build uses the local debug keystore. Future APK updates must use the same signing key. Configure a private release keystore before Play Store publishing; no signing keys or credentials are included in this repository. The release manifest has no INTERNET permission.

## Contributing and license

See [CONTRIBUTING.md](CONTRIBUTING.md). Keep the app simple, offline, and comfortable for an older user.

App code and original artwork are [MIT licensed](LICENSE). The bundled Noto Sans Arabic font is copyright The Noto Project Authors and distributed under the [SIL Open Font License](assets/fonts/OFL.txt), which is also included in the APK.
