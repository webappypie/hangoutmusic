# Changelog

## 2026-12-16 — Unreleased: paced interstitials and opt-in rewarded ads
- **Interstitial** only at natural breaks: after a Studio save, when the user stops the radio, and when leaving Now Playing after 10+ minutes with nothing playing. At most 5 a day, 3 minutes apart, never while audio plays, never on the first day after install or in the first 2 minutes of a session, never for Premium or during a rewarded ad-free hour. WAPCentral `frequency.dailyCap` / `minIntervalSeconds` override the defaults.
- **Rewarded**, always user-chosen from an unlock sheet ("Get Premium" or "Watch a short ad"), at most 5 a day: a Premium theme or player for 24 hours, one WAV/256 kbps export, sleep timer extras for 12 hours, no ads for 1 hour (Premium page). Granted only when the network reports the reward; trials survive restarts and end on time.
- Ad pacing anchors the install day and session start at app launch. QA-only `--dart-define=HANGOUT_ADS_QA=true` drops the day-one and session waits.
- 139 Flutter tests (new: `test/ad_pacing_test.dart`).

## 2026-12-16 — 4.0.2 (42): Premium refresh, vinyl Home, recordings filter
- **Home top (option D):** vinyl record stage that leads with your own music: the song that plays first, sleep timer, shuffle / play / next, and a small Radio button. Becomes the Now Playing card (spinning record, prev / pause / next). Mix = mode keyword matches → favourites → tagged songs; never voice notes or clips under a minute.
- **Hide voice notes and recordings** (Settings → Privacy, on by default): WhatsApp and WhatsApp Business audio, call and voice recordings, Telegram, ringtones and notification sounds are hidden everywhere in the app (never deleted; switching off needs no rescan).
- **Ads:** banner and native ads sit in a slim grid-pattern card, shown only after a fill, with no extra label (the creative carries its own ad mark). Fixed the banner losing its view when its frame changed on fill (GlobalKey); LevelPlay Test Suite behind `--dart-define=HANGOUT_ADS_TEST_SUITE=true`.
- **Promotions** now show to everyone; Premium removes third-party ads only.
- **Premium page** rebuilt ("Go Premium" header + perk list). Themes: 6, each in light and dark; Midnight and Aurora free, Ember, Monsoon, Gold and Neon Premium; sleep timer custom length, "end of this song" and 30 s fade-out (native player volume); saved EQ presets (now persisted, long-press to delete); creative players Turntable, Cassette, Vintage radio and Boombox. New free CD player. Premium themes and players fall back to Midnight / Classic if Premium is no longer owned.
- 127 Flutter tests (new: home mix, recording filter, Premium features, player skins + golden).
- Version 4.0.2 / build 42; legal pages effective 16 Dec 2026 (Premium removes third-party ads only). Release report: `docs/RELEASE_4_0_2_REPORT.md`; Play Console changes: `store_assets/PLAY_CONSOLE_4.0.2.md`.

## 2026-12-15 — (in 4.0.2) LevelPlay ads, WAPCentral kit, new Home top
- **Ads (free tier only):** Unity LevelPlay via `wap_ads_sdk` + `wap_ads_levelplay` (Unity Ads + Meta adapters). App Key, Ad Unit IDs, formats, caps and kill switches come from WAPCentral `/ads/config`; nothing hard-coded. Placements: one inline adaptive banner on Home (`home_banner`, between content sections, away from player controls), native ads in Radio search/local lists and the Library songs list (first after 4–6 rows, then every 12–15, max 3), interstitial after a successful Audio Studio "Save to Music"/"Save as" (`studio_save_interstitial`), skipped while music/radio plays. Premium and the WAPCentral `ads` kill switch hide all ads. There was no AdMob SDK in the app to remove.
- **WAPCentral kit (2026-12-15):** runtime config client (`wap_core_sdk`): bundled key-less `assets/wapcentral.json`, disk cache, RS256 verification, ETag/backoff refresh, kill switches for ads/promotion, and `bundle.serviceStatus` maintenance dialog. Google Analytics for Firebase (`firebase_analytics`) with screen views and a Settings → Privacy opt-out.
- **Promotions:** campaigns now render their WAPCentral-designed animated/video banner (`WapRichPromo`), falling back to the compact card; placed right under the Home top section.
- **Home top redesign:** mode-tinted "stage" card (gradient, broadcast rings, mode watermark), large mode title, white primary CTA, top-pick row; now-playing stage with large artwork, equalizer bars (motion off under reduced motion) and a 60 dp play/pause.
- Privacy policy updated for ads and analytics (`docs/legal/privacy-policy.html`, effective 15 Dec 2026). `WAPCentral_Integration_Kit/` is git-ignored (contains the X-App-Key).
- Device QA aid: `--dart-define=HANGOUT_ADS_LOG=true` logs ad events to logcat.
- 96 Flutter tests (new: `test/ads_runtime_test.dart`); Home goldens regenerated.

## 2026-12-02 — 4.0.1 (41): production release
- Version 4.0.1 / build 41 (`pubspec.yaml`, WAPCentral `appVersion`, radio-browser User-Agent).
- Production release signing via git-ignored `android/key.properties` that points at the existing keystore and its credentials file; no secrets in the repo. Release falls back to debug signing with a loud warning only when that file is absent.
- Settings: new **Support** group (Help & Contact, Rate App with Play Store app → Play web fallback, More Apps) and **Privacy Policy** / **Terms of Use** links in About; snackbar with "Copy link" if no browser can open. Removed "What leaves your phone" and **Credits**; open-source licences remain reachable from the version row. Version label now read from the installed package.
- Privacy Policy and Terms of Use written from the actual implementation (`docs/legal/`); Play Console submission sheet (`store_assets/PLAY_CONSOLE_4.0.1.md`).
- Landscape YouTube demo composer (`tools/branding/demo_video.py`); `reel_music.py` accepts a duration and output path.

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
