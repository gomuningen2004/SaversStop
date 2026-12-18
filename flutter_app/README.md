# SaversStop Flutter client

This app is being developed alongside the existing React frontend. It currently
supports username/password sign-in, a dashboard, account summaries, and
transaction browsing and creation. The bottom navigation provides Home,
Accounts, Transactions, and More; the remaining sections are still being
migrated.

## Run on web

The app uses the deployed Render API by default. To use a local backend while
developing, run:

```powershell
flutter pub get
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For a different backend, set `API_BASE_URL` to its base URL (without `/api`).

## Run on Android

The Android app compiles and targets API 36 (Android 16). It uses the deployed
Render API by default, so a phone does not need to be connected to the
development PC. Android still needs an internet connection to sign in and
fetch current data.

Install Android SDK Platform 36 and Build-Tools 36.0.0 with Android Studio's
SDK Manager, or run:

```powershell
sdkmanager "platforms;android-36" "build-tools;36.0.0"
flutter doctor --android-licenses
```

To use a local backend instead, pass its URL when launching. For an Android
emulator, use `http://10.0.2.2:8000`. For a physical device, start the backend
with `--host 0.0.0.0`, ensure the phone and computer are on the same network,
and use your computer's LAN IP:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8000
```

Use an HTTPS API URL for release builds. iOS builds require macOS and Xcode.
