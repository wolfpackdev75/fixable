# GreenFix

Report damaged public infrastructure, follow repair progress, and see issues on a community map. The local demo opens with four sample reports. Choose **Continue as resident** to file a report or **Continue as staff** to update a repair.

## Run GreenFix

Install Flutter and add its `bin` directory to your PATH. The project was created with Flutter 3.50.2. Run `flutter doctor` to check the toolchain for your target. [Flutter installation and platform setup](https://docs.flutter.dev/install)

**On Windows**, double-click **run.cmd**. It starts the Windows app with your Windows Flutter SDK. If Flutter is installed only in the default WSL distribution, it uses that installation.

**On macOS, Linux, or WSL**, run the launcher from the project folder.

```sh
dart run.dart
```

The launcher selects the native desktop app on macOS and graphical Linux. In WSL or a Linux shell without a display, open the URL Flutter prints in your browser. The default port is 7357 so your demo reports stay available at the same address on subsequent launches. To use another port, run `dart run.dart --web-port 7358`. Keep the terminal open while using the app.

### Choose a device or make a release build

Run `flutter devices` to see connected devices. Replace `DEVICE_ID` below with the ID of a phone, emulator, or simulator. Desktop builds require the corresponding OS. iOS builds require macOS and Xcode.

| Target | Run | Build |
| --- | --- | --- |
| Windows | `dart run.dart -d windows` | `flutter build windows` |
| macOS | `dart run.dart -d macos` | `flutter build macos` |
| Linux | `dart run.dart -d linux` | `flutter build linux` |
| Web | `dart run.dart -d chrome` | `flutter build web` |
| Android | `dart run.dart -d DEVICE_ID` | `flutter build appbundle` |
| iOS | `dart run.dart -d DEVICE_ID` | `flutter build ipa` |

## Connect Firebase

The default demo stores profiles and reports on the device or in the current browser. For shared reports, register the target app in your Firebase project, enable Email/Password authentication, and create a Firestore database and Storage bucket. Enable Google sign-in if you plan to use it. Native Linux uses the local demo. Use the web target on Linux for Firebase. [Firebase setup for Flutter](https://firebase.google.com/docs/flutter/setup)

1. Copy `config/firebase.example.json` to `config/web.json` for a web build, or a separate JSON file for each native target. Fill in the values from the corresponding registered app. These local files are gitignored.
2. Deploy the rules and indexes in this repository to your selected project with `firebase deploy --only firestore,storage --project YOUR_PROJECT_ID`.
3. For web push, enter the public VAPID key in `config/web.json` and run `node tools/web-push-config.mjs config/web.json` before launching or building. For progress notifications, install the Node 22 function dependencies with `npm ci --prefix functions` and deploy with `firebase deploy --only functions --project YOUR_PROJECT_ID`.
4. Launch the connected web app with `dart run.dart -d chrome --dart-define-from-file=config/web.json`. For another target, use its device ID and matching JSON file. Pass the same define flag to the release build command.

## Tests

Run `flutter test` for the domain and widget tests. To exercise report submission on a configured native device, run `flutter test integration_test/submit_report_test.dart -d DEVICE_ID` in demo mode.
