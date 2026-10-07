# Contributing

Doodh Hisab is designed for an older user with limited literacy. Keep daily recording to one tap, preserve the Urdu-first labels, and use large, obvious controls. Discuss larger changes in an issue before starting them.

## Development

Use Flutter 3.41.9 and Dart 3.11.5. Run `flutter pub get`, then `flutter run` on an Android device or emulator.

Before opening a pull request:

```sh
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze lib test tool
flutter test
dart tool/domain_smoke.dart
```

Add meaningful regression tests when changing recording, billing, or persistence. Include screenshots for visible changes and check a 320×640 layout at 1.6× text scaling. Keep milk in integer millilitres and money in integer paisa. Use local calendar dates and preserve paid snapshots.

Describe the problem, resulting behavior, and checks performed. Keep changes focused. Do not commit generated output, local databases, signing keys, or credentials.

## Scope

The application stays offline, with no login, backend, advertisements, or cloud synchronization. Dependencies need a clear purpose. Preserve the original artwork and the font's bundled license.
