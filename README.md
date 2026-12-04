# MoneyManager Mobile — Build & Run Guide

Step-by-step instructions to set up the toolchain, generate Drift database code, run tests, and build/run the Flutter app.

For a full explanation of the domain model, database schema, double-entry invariants, and architecture, see [PROJECT.md](PROJECT.md).

---

## 1. Prerequisites

Ensure the following tools are installed and available on your `PATH`:

- **Flutter SDK** `>= 3.24.0` (includes **Dart SDK** `>= 3.5.0`)
- **Android Studio / Android SDK** (for Android emulator or device builds)
- **Xcode** on macOS (for iOS simulator or device builds)
- **Git**

Verify your installation:

```powershell
flutter --version
dart --version
flutter doctor
```

---

## 2. One-Time Platform Initialization

This repository currently contains the Flutter application source (`pubspec.yaml`, `lib/`, `test/`, `analysis_options.yaml`) without generated native platform runner directories (`android/`, `ios/`, etc.).

From the project root, generate the native platform folders without overwriting existing files:

```powershell
flutter create --platforms=android,ios .
```

> **Note:** If `flutter create` generates a default `test/widget_test.dart`, you can remove it since the project already has dedicated unit, integration, and widget tests under `test/`.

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

To run in release mode on a connected device:

```powershell
flutter run --release
```

---

## 7. Build Release Artifacts

### Android APK / App Bundle

```powershell
flutter build apk --release
# or for Google Play:
flutter build appbundle --release
```

### iOS (macOS only)

```powershell
flutter build ios --release
```

---

## 8. Quick In-App Workflow After Launch

1. **Create Accounts:** Open the **Accounts** tab and tap the **Add Account** icon (`+`) to add cash containers (e.g., `Bank BCA` in `IDR`, `Stockbit RDN` in `IDR`, `Moomoo Cash` in `USD`).
2. **Create Categories:** Open the **Categories** tab to create root folders (`expense`, `savings`, `investment`) and nested subcategories.
3. **Register Assets (Optional):** In the **Accounts** tab, tap **Add Asset** to register tickers (`BBCA.JK` with `yahoo`, `BTC` with `coingecko`, or Reksadana funds with `manual`).
4. **Record Movements:** Tap the **Record** floating action button to log Deposits (including split lines / payday templates), Withdrawals, Account Transfers, Category Reallocations, Asset Buys/Sells, Dividends, or Balance Reconciliations.
5. **Offline & Manual Updates:** Use **Accounts -> Batch Price / NAV Update** for rapid manual NAV updates, or **Accounts -> Backup & Export** for encrypted `.db` backups and double-entry `.csv` exports.

---

## 9. Troubleshooting

- **Missing `*.g.dart` compile errors:** Re-run `dart run build_runner build --delete-conflicting-outputs`.
- **Android SQLCipher native library conflict:** `pubspec.yaml` uses `sqlcipher_flutter_libs` (not `sqlite3_flutter_libs`) to support optional `PRAGMA key` encryption alongside standard SQLite. Do not add `sqlite3_flutter_libs` simultaneously, as the native libraries will collide on Android.
- **Offline / HTTP 429 during market sync:** Background sync skips updates gracefully and preserves cached SQLite prices in `assets.last_price` and `fx_rates`. Pull down on the **Dashboard** to trigger a manual refresh once online.
