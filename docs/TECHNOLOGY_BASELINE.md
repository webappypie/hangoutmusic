# Hangout — Technology Baseline

**Last Verified:** 2026-11-30  
**Target Platform:** Android first (`minSdk 26` recommended, `compileSdk 36`, `targetSdk 36`)

---

## 1. Verified Local Toolchain

| Component | Version / Path | Status |
|---|---|---|
| **Flutter** | `3.47.1` (stable) | Verified installed |
| **Dart** | `3.13.1` | Verified installed |
| **Android SDK** | Platforms `31`–`37.0`, Build-Tools `35.0.0`–`36.1.0` | Verified installed (accept licenses before build) |
| **NDK / CMake** | NDK `27.0.12077973`, `28.2.13676358`; CMake `3.22.1` | Verified installed |
| **JDK** | OpenJDK `21.0.8` (Android Studio JBR) / `17.0.21` | Verified installed |
| **Emulator** | `36.3.10.0` (`android-36`, `android-36.1` system images) | Verified installed |

---

## 2. Native Android Baseline

- **Language:** Kotlin (via **AGP 9.0+ built-in Kotlin**, `android.builtInKotlin=true` in `gradle.properties`; do not apply legacy `kotlin-android` plugin).
- **Target & Compile SDK:** `compileSdk = 36`, `targetSdk = 36` (mandatory for Google Play submissions after Aug 31, 2026).
- **Minimum SDK:** `minSdk = 26` (Android 8.0 Oreo — covers modern notification channels, audio focus, and Media3 cleanly; verify if lower is needed).
- **Playback Engine:** AndroidX Media3 **`1.11.1`** (latest stable):
  - `androidx.media3:media3-exoplayer:1.11.1`
  - `androidx.media3:media3-session:1.11.1`
  - `androidx.media3:media3-common:1.11.1`
  - All Media3 artifacts must use the exact same version.
- **Foreground Service:** `MediaSessionService` declared with `android:foregroundServiceType="mediaPlayback"`, `FOREGROUND_SERVICE`, and `FOREGROUND_SERVICE_MEDIA_PLAYBACK`.
- **Audio Effects (Audio Studio):** Android `android.media.audiofx.Equalizer`, `BassBoost`, `Virtualizer` attached to ExoPlayer's `audioSessionId`, with runtime capability checks (`isAvailable` / band count / range) and graceful unsupported-device UI.
- **Library Indexing:** Android `MediaStore.Audio.Media` via `ContentResolver` on background dispatcher (`Dispatchers.IO`), with `ContentObserver` for incremental updates.
- **Permissions:**
  - `READ_MEDIA_AUDIO` (Android 13+ / API 33+)
  - `READ_EXTERNAL_STORAGE` (`android:maxSdkVersion="32"` for Android 12 and below)
  - `POST_NOTIFICATIONS` (Android 13+ / API 33+, optional for WAPCentral push)
- **Billing:** Google Play Billing Library **`9.1.0`** (`com.android.billingclient:billing-ktx:9.1.0`) or Flutter `in_app_purchase` backed by Play Billing, supporting non-consumable lifetime `INAPP` purchase + 3-day acknowledgment + restore.

---

## 3. Flutter Application Stack (Recommended)

| Concern | Choice | Rationale |
|---|---|---|
| **State Management** | `flutter_riverpod` (`riverpod_annotation`) | Compile-safe, testable, clean async/stream support for playback & library indexing |
| **Navigation** | `go_router` | Declarative routing, shell route for persistent mini-player + bottom nav, deep-link support |
| **Local Database** | `drift` + `sqlite3_flutter_libs` | Type-safe SQLite, migrations, indexes, isolate support for large music libraries |
| **Platform Bridge** | Typed `MethodChannel` + `EventChannel` (or `pigeon`) | Strict typed contract between Flutter UI and Kotlin `PlaybackService` / `MediaStore` |
| **HTTP Client** | `dio` or `http` | Timeouts, retry/backoff, header redaction interceptor for WAPCentral |
| **Firebase** | `firebase_core`, `firebase_messaging`, `firebase_crashlytics` | Aligned with WAPCentral guide (`hangout-music-516310`) |
| **Ads** | `google_mobile_ads` (`^5.2.0` per WAPCentral guide) | Enabled behind `AdsConfigGateway` and Premium entitlement check |
| **Testing** | `flutter_test`, `mocktail`, `integration_test`, JUnit5/Kotlin coroutines test | Unit, widget, golden/screenshot, and native playback tests |
