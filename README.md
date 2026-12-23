# Movest (MoneyManager Mobile) — Build & Run Guide

Step-by-step instructions to set up the toolchain, generate Drift database code, run tests, and build/run the Flutter app.

For a full explanation of the domain model, database schema, double-entry invariants, encryption, and architecture, see [PROJECT.md](PROJECT.md). For store publishing and signing instructions, see [RELEASE_SECURITY_CHECKLIST.md](RELEASE_SECURITY_CHECKLIST.md).

---

## 1. Prerequisites

Ensure the following tools are installed and available on your `PATH`:

- **Flutter SDK** `>= 3.24.0` (includes **Dart SDK** `>= 3.5.0`)
- **Android Studio / Android SDK** (for Android emulator or device builds; accept licenses via `flutter doctor --android-licenses`)
- **Xcode & CocoaPods** on macOS (for iOS simulator or device builds)
- **Git**

Verify your installation:

```powershell
flutter --version
dart --version
flutter doctor
```

---

## Supported Platforms & Device Requirements

| Platform | Minimum OS / Deployment Target | Target / Compile SDK | Supported Architectures | Build Toolchain Requirements |
|---|---|---|---|---|
| **Android** | **Android 7.0 (API 24)** | Compile API **37** / Flutter target SDK | `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64` | Java **17**, AGP `9.3.1`, Kotlin `2.4.20`, Android NDK (`30.0.16248370` in `android/app/build.gradle.kts`) |
| **iOS** | **iOS 15.0+** | Latest Xcode iOS SDK | `arm64` (devices & Apple Silicon simulator), `x86_64` (Intel simulator) | macOS with Xcode & CocoaPods |
| **Web (Chrome/Edge)** | *Not supported* | — | — | Uses native `dart:io` and `sqlcipher_flutter_libs` C FFI |

> **Android Permissions:** `android/app/src/main/AndroidManifest.xml` declares `INTERNET` (market sync & optional Google Drive backup), `POST_NOTIFICATIONS` / `RECEIVE_BOOT_COMPLETED` (recurring workflow reminders), and `USE_BIOMETRIC` (App Lock). All core ledger and portfolio features work 100% offline.

---

## 2. Platform Folders (Already Initialized)

The `android/` and `ios/` runner folders are already generated in this repository. If you ever need to regenerate platform files (or add desktop support such as Windows), run:

```powershell
flutter create --platforms=android,ios .
```

> **Note:** If `flutter create` generates a default `test/widget_test.dart`, delete it since the project already has dedicated unit, integration, and widget tests under `test/`.

---

## 3. Install Dependencies

Fetch all Dart and Flutter packages declared in `pubspec.yaml`:

```powershell
flutter pub get
```

---

## 4. Generate Drift Database & DAO Code

`AppDatabase` and all Drift DAOs (`AccountDao`, `CategoryDao`, `InvestmentDao`, `LedgerDao`, `MarketCacheDao`) rely on `drift_dev` code generation (`*.g.dart`).

Run `build_runner`:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

If you modify Drift tables or DAO queries during development, watch and regenerate automatically with:

```powershell
dart run build_runner watch --delete-conflicting-outputs
```

---

## 5. Run Static Analysis & Tests

Verify lint rules (`analysis_options.yaml`) and run the test suite (pure-Dart math tests, mocked UseCase tests, mocked HTTP provider tests, in-memory SQLite CTE/trigger integration tests, and Dashboard widget test):

```powershell
flutter analyze
flutter test
```

To run a specific test file (for example, the recursive category rollup integration test):

```powershell
flutter test test/features/categories/data/recursive_rollup_integration_test.dart
```

---

## 6. Run the App

Start an Android emulator, iOS simulator, or connect a physical device, verify it is detected, and run:

```powershell
flutter devices
flutter run
```

To run in release or profile mode (recommended to verify true startup speed without debug JIT overhead) on a connected device:

```powershell
flutter run --profile
# or:
flutter run --release
```

---

## 7. Build Release Artifacts

`flutter run` builds a universal debug APK (~133 MB because it includes all ABIs plus debug/JIT runtime). Production release builds enable R8 code & resource shrinking (`android/app/build.gradle.kts` + `android/app/proguard-rules.pro`) and should split per ABI so each device only downloads binaries for its own architecture.

### Android App Bundle / Split APKs

```powershell
# Recommended for Google Play:
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols

# Or split APKs for direct device installation (e.g., app-arm64-v8a-release.apk):
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

See [RELEASE_SECURITY_CHECKLIST.md](RELEASE_SECURITY_CHECKLIST.md) before public store builds (keystore signing, stripping developer `.env` API keys, and Google OAuth production SHA-1 setup).

### iOS (macOS only)

```powershell
flutter build ios --release --obfuscate --split-debug-info=build/symbols
```

---

## 8. Quick In-App Workflow After Launch

1. **Switch Workspaces:** Open the top-left drawer menu to switch between **Daily Expense** and **Investments**.
2. **Create Accounts & Categories:** Add cash containers with account kinds (`Bank Account`, `E-Wallet`, `Credit Card`, `Cash`, `Brokerage`, `Other`) in **Accounts** and nested purpose folders in **Categories**.
3. **Register & Trade Assets:** Manage assets via **Accounts → Asset Registry** (supporting Stocks, ETFs, Crypto, Gold, Deposito, and Mutual Funds) and log trades or split deposits via **Record**.
4. **Auto-Capture Alerts & 1-Tap Paste:** Open **Overview → Auto-Capture Inbox** (or **Settings → Auto-Capture & Rules**) to map notification sources to accounts (`e.g. GoPay`) and keywords to custom categories (`e.g. grabfood → Jajan`), use **Paste Alert** inside **Record** on iOS/Android, and review Top-Ups before posting.
4. **Security & Backups (`Settings`):**
   - Local data is automatically encrypted on-device with SQLCipher; enable **App Lock** for biometric/passcode protection.
   - Use **Google Drive Cloud Backup** (`appDataFolder`) for zero-knowledge AES-256 cloud sync, and save your 24-character recovery key before clearing data or switching phones.
   - Export/import encrypted `.db` snapshots or `.csv`/`.json` ledger exports via **Backup & Export**.

---

## 9. Troubleshooting

- **Missing `*.g.dart` compile errors:** Re-run `dart run build_runner build --delete-conflicting-outputs`.
- **Android NDK version error (`Android sdkmanager did not install NDK ...`):** Check your installed NDK version under `$env:LOCALAPPDATA\Android\sdk\ndk` (or Android Studio **SDK Manager → SDK Tools → Show Package Details → NDK (Side by side)**) and ensure `ndkVersion` in `android/app/build.gradle.kts` matches an installed NDK folder (currently `"30.0.16248370"`).
- **Android SQLCipher native library conflict:** `pubspec.yaml` uses `sqlcipher_flutter_libs` (not `sqlite3_flutter_libs`) to support `PRAGMA key` encryption alongside standard SQLite. Do not add `sqlite3_flutter_libs` simultaneously, as the native libraries will collide on Android.
- **Google Drive Sign-In errors on test devices:** Ensure the app package ID (`com.nishdev.movest`) and debug/release SHA-1 fingerprint are registered as an Android OAuth Client in Google Cloud Console, and configure `GOOGLE_SERVER_CLIENT_ID` in `strings.xml` / `--dart-define`.
- **Restoring on a new phone / after Clear Data:** Choose **Restore Backup** on the **Existing Cloud Backup Found** prompt and enter your saved 24-character AES-256 recovery key (fresh keys cannot decrypt older snapshots).
- **Offline / HTTP 429 during market sync:** Background sync skips updates gracefully and preserves cached SQLite prices in `assets.last_price` and `fx_rates`. Pull down on the **Overview** screen to trigger a manual refresh once online.
