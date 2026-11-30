# Hangout — Phase 0 Audit Report

**Date:** 2026-11-30  
**Scope:** `prompts/00_BOOTSTRAP_AND_RESEARCH.md` (Phase 0 only; no app implementation started)  
**Overall Recommendation:** **CONDITIONAL GO** for local-first engineering (Phases 1–6); **NO-GO for Google Play submission** until original Play enforcement status and account standing are confirmed.

---

## 1. Repository & Old App Audit

### Current Repository State
- **Workspace:** `d:\Mobile-App\HangoutMusic`
- **Git status at audit start:** Not a Git repository (no `.git` directory).
- **Existing application code:** None. No `pubspec.yaml`, `lib/`, `android/`, `ios/`, or test suites exist yet. The repository contains only the development kit (`docs/`, `prompts/`, `config/.env.example`, `README.md`, `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`), visual reference boards (`design_references/`), Firebase client configs (`google-services.json`, `GoogleService-Info.plist`), and the WAPCentral integration guide.
- **Old Hangout source code / Play listing:** Not present in this repository. Original package ID (if different from `com.webappypie.hangoutmusic`), 2022 Play Store removal/suspension notice, and signing keystore lineage were **not found** in the workspace.

### Design References Inspected
- [a_clean_mockup_collage_of_a_music_app_ui_in_a_dark.png](file:///d:/Mobile-App/HangoutMusic/design_references/a_clean_mockup_collage_of_a_music_app_ui_in_a_dark.png)
- [a_high_resolution_composite_ui_mockup_two_side_by.png](file:///d:/Mobile-App/HangoutMusic/design_references/a_high_resolution_composite_ui_mockup_two_side_by.png)
- **Visual direction:** Dark AMOLED-friendly surfaces, restrained violet/purple accent, artwork-first Now Playing, persistent mini-player above 5-tab navigation (`Home`, `Library`, `Discover`, `Playlists`, `Settings`), dedicated Queue, Audio Studio (10-band EQ, presets, visualizer, Bass Boost), and Settings + Hangout Premium card.
- **Scope/honesty adjustments required in Phase 1+:** Light theme must be designed as a first-class theme (references show dark only); Audio Studio controls must be backed by real Android `AudioEffect` capability detection; Discover must launch only with rights-cleared content.

---

## 2. Firebase Configuration Classification

| File | Classification | Project ID | App ID / Bundle / Package | Action |
|---|---|---|---|---|
| [google-services.json](file:///d:/Mobile-App/HangoutMusic/google-services.json) | **Android Client Config** (not a service-account private key) | `hangout-music-516310` | `com.webappypie.hangoutmusic` (`1:167291987016:android:6bbd9e5a5a48c0526d247d`) | Safe for `app/android/app/google-services.json` when Android module is created. Restrict API key in Google Cloud Console to Android package + SHA-1/SHA-256. |
| [GoogleService-Info.plist](file:///d:/Mobile-App/HangoutMusic/GoogleService-Info.plist) | **iOS Client Config** (not a service-account private key) | `hangout-music-516310` | `com.webappypie.hangoutmusic.ios` (`1:167291987016:ios:40db72aed97b64896d247d`) | Keep for future iOS phase (`ios/Runner/GoogleService-Info.plist`). |

- **Service-account / Admin SDK JSON:** None found in repository.
- **Secret Protection Finding:** `WAPCentral_Hangout_Music_Integration_Guide.md` (present in root and `docs/integrations/`) contains an unmasked `X-App-Key` credential. `.gitignore` has been updated to exclude both copies so it is never committed or pushed to GitHub.

---

## 3. Local Development Toolchain Audit

| Tool / SDK | Verified Local State | Notes |
|---|---|---|
| **Flutter** | `3.47.1` (channel `stable`, Dart `3.13.1`, DevTools `2.60.0`) | Installed at `C:\Users\azadt\develop\flutter` |
| **Android SDK** | `C:\Users\azadt\AppData\Local\Android\Sdk` | Platforms: `android-31`, `33`, `34`, `35`, `36`, `37`, `37.0` |
| **Build Tools** | `35.0.0`, `36.0.0`, `36.1.0` | Ready for `targetSdk 36` |
| **NDK / CMake** | NDK `27.0.12077973`, `28.2.13676358`; CMake `3.22.1` | Installed |
| **JDK** | Android Studio JBR `21.0.8`; System `JAVA_HOME` Microsoft OpenJDK `17.0.21` | Compatible with AGP 8/9 |
| **Android Licenses** | **Incomplete** (`flutter doctor --android-licenses` needed) | Must accept licenses before Android Gradle builds |
| **Emulator / Devices** | Emulator `36.3.10.0`; AVD `WappTidy_Marketing`; `android-36`/`36.1` system images; no physical device attached | Create dedicated small/medium/large Hangout test AVDs in Phase 1 |
| **Git** | `2.53.0.windows.1` | Ready |

---

## 4. Official Platform & Policy Research Summary

- **Google Play Target API Level (2026):** As of August 31, 2026, new apps and updates must target **Android 16 (API 36)** or higher. Hangout must configure `compileSdk 36` and `targetSdk 36`.
- **AndroidX Media3:** Latest stable is **1.11.1** (`media3-exoplayer`, `media3-session`, `media3-ui`). Use `MediaSessionService` with `android:foregroundServiceType="mediaPlayback"`, `FOREGROUND_SERVICE`, and `FOREGROUND_SERVICE_MEDIA_PLAYBACK`. Do not start `mediaPlayback` FGS from `BOOT_COMPLETED` (prohibited on Android 15+).
- **Flutter & AGP 9.0+:** Flutter `3.47.1` supports AGP 9.0+ built-in Kotlin (`android.builtInKotlin=true` in `gradle.properties`). Avoid legacy `kotlin-android` plugin conflicts.
- **Google Play Billing:** Latest Billing Library is **9.1.0**. Lifetime Premium must be a non-consumable `INAPP` product, acknowledged within 3 days (`acknowledgePurchase` or backend acknowledgment), with restore support.
- **Media Permissions:** Use `READ_MEDIA_AUDIO` (API 33+) and `READ_EXTERNAL_STORAGE` (API <= 32, `maxSdkVersion="32"`), plus `POST_NOTIFICATIONS` (API 33+, optional for WAPCentral notifications, never blocking local playback).

---

## 5. Candidate API Terms Audit (`docs/API_AND_DATA_SOURCES.md`)

| Provider | Commercial Use Status | Action Required |
|---|---|---|
| **LRCLIB** | Free/public, no key required, requires descriptive `User-Agent`, CORS/client OK | Legal/rights review of lyrics redistribution in a commercial app before production enabling; ship behind provider adapter + kill switch. |
| **MusicBrainz** | **Non-commercial only** on free public API; commercial apps require a MetaBrainz commercial plan/contact | **Blocked for production** until commercial agreement/plan is obtained. |
| **Cover Art Archive** | Images remain under **copyright of respective owners/uploaders** | **Do not use** in commercial app without rights clearance; prefer embedded local artwork. |
| **ListenBrainz** | CC0 listen histories; embedded players bind to YouTube/Spotify ToS | Defer; out of launch scope. |

---

## 6. GO / CONDITIONAL GO / NO-GO Recommendation

- **Engineering & Design (Phases 1–6 — Offline Player, Library, Audio Studio, Smart Library):** **CONDITIONAL GO**
  - Conditions: Accept Android SDK licenses (`flutter doctor --android-licenses`), keep `WAPCentral_Hangout_Music_Integration_Guide.md` out of Git history, and use `com.webappypie.hangoutmusic` only as a provisional package ID until old Play enforcement is clarified.
- **WAPCentral & Monetization (Phase 7):** **CONDITIONAL GO**
  - Conditions: Clarify whether `wap_core_sdk`, `wap_ads_sdk`, `wap_notifications_sdk`, `wap_promo_sdk` are provided via private Git/local path (not on pub.dev) or should be implemented directly against the documented REST endpoints.
- **Google Play Publishing (Phase 10):** **NO-GO (BLOCKED)**
  - Cannot claim Play Store eligibility until the 2022 enforcement notice, original package ID, signing history, and current Play Console developer account standing are verified.
