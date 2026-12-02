# Changelog

## 2026-12-02 — Branding & store assets
- New adaptive launcher icon (incl. themed/monochrome) and animated brand splash with seamless Android 12+ hand-off.
- 8 Play Store screenshots, 1024×500 feature graphic and a 26 s Reels promo with an original soundtrack, all built from real device captures (`store_assets/`, scripts in `tools/branding/`).

## 2026-12-02 — 1.2: Notification Center, Audio Studio, WAPCentral promotions, Premium
- Header: notification bell (unread badge) + Settings gear; bottom "You" tab replaced by **Studio**.
- Notification Center (FileZen-style list/detail) fed by WAPCentral; read sync; FCM push with opt-in permission.
- Audio Studio: on-device trim, cut, split, merge (crossfade), mix, fades, volume, normalize; M4A/WAV export; Save to Music, Save as, Share.
- WAPCentral promotions via `wap_promo_sdk` (RS256-verified, cache-first, frequency-capped) as a compact 100 dp Sponsored row; hidden when disabled/unavailable/Premium.
- Real Google Play Billing for Lifetime Premium; Home banner + Settings card; accurate benefits.
- Play policy review and fixes; WAPCentral service-control check; privacy disclosure updated.
- 86 Flutter tests; 22 real-device scenarios (see `docs/RELEASE_1_2_REPORT.md`).

## 2026-11-30 — Location-aware rebuild ("Music That Moves With You")
- Live internet radio (Radio Browser) with official discovery/failover, cache, ranking, favourites, recents, hide, data saver.
- Opt-in coarse location resolved on-device; phone-region fallback; manual picker; honest regional labelling.
- Listening modes with time-of-day suggestions; new Home, Radio, radio player and You screens; 4 palettes × dark/light.
- Media3: live streams, HLS, ICY titles, reconnect/backoff; Audio Studio attached to real session; real sleep timer.
- Removed fixtures/fake flows (library, Discover, premium purchase, permission grant, QA toggles).
- WAPCentral: `radio` platform service; kill-switch sync fix.
- 67 Flutter tests; 15 device scenarios on Android 13.

## 2026-11-30 — Phases 2–10 Autonomous Engineering & Build Verification
- Implemented Kotlin `MediaStoreScanner.kt`, `HangoutPlaybackService.kt` (`Media3 1.11.1` `MediaSessionService`), `AudioEffectsManager.kt`, and `MainActivity.kt` platform channels.
- Added `HangoutDatabase` (`sqflite`), `WapCentralClient` (fail-open `/service-status`), and `BillingGateway` abstraction.
- Verified `flutter analyze` (0 issues), `flutter test` (16/16 passing), and `flutter build apk --debug` (`app-debug.apk` built).
- Added `docs/AUTONOMOUS_EXECUTION_LOG.md` and `docs/FINAL_PRODUCT_QUALITY_REPORT.md`.

## 2026-11-30 — Phase 1 Foundation, Design System & Navigable Shell
- Added `docs/UX_DISCOVERY_AND_DESIGN_SYSTEM.md` (personas, JTBD, IA, dark/light tokens).
- Scaffolded Flutter Android app in `app/` (`com.webappypie.hangoutmusic`, `compileSdk 36`, `targetSdk 36`, `minSdk 26`) with `google-services.json` and Android 15/16 media/FGS permissions.
- Implemented `HangoutColors` (Dark AMOLED + Light first-class theme), `HangoutTheme`, `HangoutArtwork`, `HangoutMiniPlayer`, and `HangoutStateView`.
- Built reactive Riverpod state and all Phase 1 screens: Onboarding, Home, Library (Songs/Albums/Artists/Folders/Genres + all load/permission states), Now Playing, Queue, Lyrics, Playlists, Playlist Detail, Discover, Audio Studio (10-band EQ, presets, effects, unsupported state), Settings, and Hangout Premium.
- Verified with `flutter analyze` (0 issues) and `flutter test` (13/13 unit, widget, accessibility scaling, and golden visual QA tests).

## 2026-11-30 — Phase 0 Bootstrap & Audit
- Completed repository, Firebase config, and local toolchain audit (`Flutter 3.47.1`, `Dart 3.13.1`, Android SDK `31`–`37.0`).
- Audited `WAPCentral_Hangout_Music_Integration_Guide.md` (`app_1796034286191`, `com.webappypie.hangoutmusic`, `hangout-music-516310`).
- Protected unmasked `X-App-Key` in `.gitignore` by excluding integration guide files.
- Researched official AndroidX Media3 (`1.11.1`), Google Play targetSdk (`36`), AGP 9 built-in Kotlin, Play Billing (`9.1.0`), and candidate API terms.
- Added `docs/PHASE_0_AUDIT.md`, `docs/WAPCENTRAL_DISCOVERY_REPORT.md`, `docs/TECHNOLOGY_BASELINE.md`, `docs/RISK_REGISTER.md`, and updated `docs/DECISIONS_AND_OPEN_ITEMS.md`.

## 2026-11-30 — Development kit baseline
- Defined Hangout hybrid product strategy and local-first principles.
- Added autonomous AI engineering contract.
- Added product, architecture, UX, API, WAPCentral, security, QA and roadmap documents.
- Added phase prompts and bootstrap workflow.
- No app implementation is included in this documentation kit.
