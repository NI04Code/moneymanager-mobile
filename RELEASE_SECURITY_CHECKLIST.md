# Movest — Pre-Publish Security & Store Release Checklist

> Local on-device SQLCipher database encryption (`moneymanager.db`) and optional biometric/device App Lock are already implemented in code.
> Complete items **1–4** below before building final production packages for Google Play or Apple App Store.

---

## 1. Android Release Signing & OS Backup Hardening
- [ ] **Generate a private release keystore** (keep it outside the repository and back it up safely):
  ```powershell
  & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\movest-release-key.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias movest
  ```
- [ ] **Configure release signing in `android/app/build.gradle.kts`:**
  - Currently `buildTypes.release` uses `signingConfigs.getByName("debug")`.
  - Add a gitignored `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias=movest`, `storeFile=...`) and wire `signingConfigs.create("release")` in `android/app/build.gradle.kts`.
- [ ] **Disable Android OS auto-backup in `android/app/src/main/AndroidManifest.xml`:**
  - Add `android:allowBackup="false"` on `<application>` so `adb backup` / Android Auto Backup cannot copy local files or cause Keystore/Keychain mismatches (Movest already uses AES-256 SQLCipher + Google Drive backup).
- [ ] **Google Play Notification Listener Review:**
  - `AndroidManifest.xml` declares `MovestNotificationListenerService` (`BIND_NOTIFICATION_LISTENER_SERVICE`) for on-device transaction alert parsing. Be prepared to justify its local-only financial automation purpose in Play Console's Permissions Declaration (or remove the `<service>` block if publishing a manual/paste-only store build).
- [x] **Enable R8 shrinking in `android/app/build.gradle.kts` (`isMinifyEnabled = true`, `isShrinkResources = true`, and `android/app/proguard-rules.pro`).**
- [ ] **Build with `--split-per-abi` (or `.aab`) + Dart obfuscation and smoke-test release APK:**
  ```powershell
  flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
  ```
  Verify cold startup, SQLCipher local DB, Biometric App Lock, WorkManager recurring notifications, and Google Drive backup/restore on a physical device.

---

## 2. Strip Developer Secrets From Release `.env` Defines
- [ ] **Never pass `--dart-define-from-file=.env` blindly into public store builds** if `.env` contains your personal `STITCH_API_KEY`, `FINNHUB_API_KEY`, `TWELVE_DATA_API_KEY`, or `EODHD_API_KEY`.
- [ ] Only pass the public Web OAuth client ID at release build time (OAuth Client IDs are public app identifiers, not secrets):
  ```powershell
  flutter build appbundle --release `
    --obfuscate --split-debug-info=build/symbols `
    --dart-define=GOOGLE_SERVER_CLIENT_ID=728124908451-epibl4bq2q4ea2bsf3rgrjejlikr1r81.apps.googleusercontent.com
  ```
- [ ] End users can add their own market API keys in **Settings → Market Data APIs** (stored encrypted in Android Keystore / iOS Keychain).

---

## 3. Google Cloud OAuth & Play Console Production Setup
- [ ] **Register Production Android OAuth Client IDs** in the Google Cloud project (package name `com.nishdev.movest`):
  1. **Upload Keystore SHA-1** (for local release APK verification):
     ```powershell
     & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -list -v -keystore "$env:USERPROFILE\movest-release-key.jks" -alias movest
     ```
  2. **Google Play App Signing SHA-1** (copy from **Play Console → Release → Setup → App signing** once uploaded — required for Play Store downloads to sign in with Google).
- [ ] **Publish OAuth Consent Screen:**
  - Switch **Audience / Publishing status** from **Testing** to **In production**.
  - Complete Google's **OAuth App Verification** for the `https://www.googleapis.com/auth/drive.appdata` scope (requires your hosted Privacy Policy URL + short YouTube demo video of connecting Google Drive backup & restoring).

---

## 4. Apple App Store & Store Policy Compliance
- [ ] **Privacy Policy URL:** Publish a clear Privacy Policy explaining:
  - Financial ledger data stays strictly local on device (SQLCipher encrypted).
  - Optional Google Drive backup uploads only an AES-256 encrypted database file into `appDataFolder`.
  - Background requests only fetch market prices and FX rates.
- [ ] **iOS App Review (Google Sign-In):** Keep Google Sign-In strictly scoped as optional cloud backup storage in **Settings** (never an app login wall) so App Store Review does not mandate Sign in with Apple; verify `CFBundleURLTypes`, `GIDClientID`, `GIDServerClientID`, and `NSFaceIDUsageDescription` are intact in `ios/Runner/Info.plist`.
- [ ] **Run full QA before every store upload:**
  ```powershell
  flutter analyze --no-fatal-infos
  flutter test
  ```
