# Repository guidelines

Doodh Hisab is an offline Flutter Android-first milk diary. Flutter code lives in lib/, grouped by app/core/data/features/shared. Truck-art ornaments are painted in lib/shared/truck_art.dart, fonts live in assets/fonts/, tests in test/, and design notes in docs/.

Use Flutter 3.41+ and Dart 3.11+. Commands: flutter pub get; flutter run; dart format lib test tool; flutter analyze; flutter test; flutter build apk --release. Pure calculations can also be checked with dart tool/domain_smoke.dart.

Follow flutter_lints and Dart formatting. Store milk as integer millilitres and money as integer paisa. Daily dates are local calendar dates, never UTC timestamp-derived date keys. Preserve one entry per date and fixed paid settlement snapshots; the only exceptions are reopening the newest Hisab and restoring a backup, both confirmed by the user. Database writes must remain transactional where period boundaries are affected.

Tests use flutter_test and sqflite_common_ffi. Add regression tests for billing or persistence changes and widget tests for key interactions. Verify text scaling and small-screen layouts.

Keep secrets, keystores, local.properties, generated build products and dependencies out of version control. .tools/ contains only temporary tooling used by this restricted environment. Use concise imperative commit subjects and report actual checks and limitations.
