# Verification — version 1.1.0

Environment: Flutter 3.41.9 / Dart 3.11.5, Android SDK 36, physical RMX5000 running Android 16.

Passed:
- flutter pub get: dependencies resolved, including Flutter's localizations SDK package
- dart format lib test tool: all Dart files formatted
- flutter analyze --no-pub lib test tool: no issues found
- flutter test --no-pub: all 16 repository/widget tests passed
- dart tool/domain_smoke.dart: all 10 calculation checks passed
- Android release APK build
- Urdu-first home layout and bundled font visually checked on RMX5000
- Release APK signature verified (v2); version 1.1.0, Android 7+; arm64, ARMv7 and x86_64 included
- Release APK installed successfully on RMX5000; first-run walkthrough visually checked
- Font and license verified inside the APK ZIP; phone Download copy matched the 54,042,768-byte artifact

Widget coverage includes one-tap save/update, 320×640 at 1.6× text scaling, separate tab scroll positions, Urdu quarter-litre controls with reduced motion, payment confirmation with persistent snapshots, and walkthrough completion/relaunch. The walkthrough test confirms that no demonstration milk is saved and that it never repeats after completion.

The font and its SIL Open Font License are bundled. SQLite schema and milk/settlement calculations are unchanged. A walkthrough_completed setting uses the existing settings table, with no destructive migration.

Distribution file: Doodh-Hisab.apk in the project root. A copy is placed in the connected phone's Download folder. No milk records or settlements are embedded in the APK.

Not verified: iOS build and Play Store release signing. The release configuration uses the existing local debug keystore for direct household installation. Private publishing keys are not checked into the project.

Temporary SDK files under .tools/ are ignored; application analysis is scoped to lib, test and tool.
