# Hangout 1.2 — Notifications, Audio Studio, WAPCentral Promotions, Premium

Date: 2026-12-02 · Branch: `feat/location-aware-rebuild`

## 1. What changed

| Area | Change | Status |
|---|---|---|
| Header | Home header: **Notification bell** (unread badge) + **Settings gear**. The old bottom-right "You" (profile) tab now opens as a Settings page from the gear. | DONE_VERIFIED |
| Navigation | Bottom tab 5 is now **Studio**. Settings, Notifications and Premium are pushed pages. | DONE_VERIFIED |
| Notification Center | FileZen-style list + detail: filter chips (All / Unread / Updates / Offers), unread dots, swipe to delete with Undo, mark all read, clear all, pull to refresh, light-markdown (`**bold**`) detail, https image hero, link button (https → browser, `hangout://…` → in-app). On-device inbox (100 items), deletions never re-imported. | DONE_VERIFIED |
| WAPCentral notifications | Feed `GET /notifications?deviceId=…` (`data.items`), read sync `POST /notifications/{id}/read`, `POST /notifications/read-all`, device registration `POST /notifications/devices/register` with the FCM token. Random per-install id (`hg_…`), never a hardware id. | DONE_VERIFIED (feed, read) · push delivery IMPLEMENTED_UNVERIFIED (needs a dashboard send) |
| Push (FCM) | `firebase_core` + `firebase_messaging`; token registered with WAPCentral; foreground messages land in the inbox; tapping a push opens the notification. Android 13 permission is asked **only** from the "Turn on" card in the Notification Center, never at launch. | DONE_VERIFIED (init, token, permission prompt) |
| Audio Studio | Native Kotlin engine (`studio/StudioEngine.kt`): MediaExtractor + MediaCodec (async) → 44.1 kHz stereo PCM temp files → **Trim, Cut out, Split, Merge (crossfade), Mix (layer, offset, volumes, fades), Fade in/out, Volume, Normalize** → AAC `.m4a` (128/192/256 kbps) or WAV. Waveform editor with draggable handles, 0.1 s nudges, preview player, progress, cancel. Exports: **Save to Music** (MediaStore `Music/Hangout Studio`, no storage permission), **Save as…** (system picker, e.g. Downloads), **Share**, rename, delete. Sources: songs on the phone or any audio file via the system picker. The existing EQ screen is reached as "Sound & EQ". | DONE_VERIFIED |
| WAPCentral promotions | `wap_promo_sdk` (cache-first, background refresh, **RS256 signature verified** with WAPCentral's public key, frequency cap, impression/click analytics). Compact **100 dp "Sponsored" row** on Home between "Your music" and "Around the world". Hidden when the campaign is disabled/expired/unsigned/capped, when WAPCentral is unreachable, and for Premium users. Re-checked on every app resume. One impression per campaign per session. | DONE_VERIFIED |
| Service control | `GET /apps/{appId}/service-status` on start and resume; fail-open; blocking notice only when WAPCentral explicitly disables the service. | DONE_AUTOMATED |
| Premium | Real Google Play Billing (`in_app_purchase`), non-consumable `hangout_premium_lifetime` (override with `--dart-define=HANGOUT_PREMIUM_PRODUCT_ID=…`). Purchases acknowledged; entitlement cached and re-verified with Play at launch (refunds revoke, offline keeps). Localized Play price shown when available. Compact **Lifetime Premium banner** at the bottom of Home; **Premium card** at the top of Settings. | DONE_VERIFIED (flow/unavailable path) · BLOCKED for a real purchase until the Play Console product exists |
| Home | Header cleaned (bell + gear only), compact sponsored row, compact Premium banner; all palettes and dark/light preserved. | DONE_VERIFIED |
| Theme | Selected bottom tab now uses the accent colour (was low-contrast in light mode). | DONE_VERIFIED |

## 2. Google Play policy review (and fixes)

| Policy area | Finding | Action |
|---|---|---|
| Payments | Premium flow was a placeholder; a test fake granted Premium without Play. | Real Play Billing; fake marked `@visibleForTesting` and never wired in `main.dart`. Premium only granted for an owned Play purchase. |
| Misleading claims | Premium screen promised "Unlimited custom EQ presets" (free for everyone) and "No ads". | Replaced with accurate benefits in one shared list: no sponsored promotions, WAV/256 kbps Studio exports, support the app. |
| Ads / promotions | Sponsored content must be labelled and must not interrupt use. | Always labelled "Sponsored" (or the campaign's label); never in the player, notifications or over controls; no interstitials; Premium hides it. |
| User Data / disclosure | WAPCentral receives an install id, push token, promo view/tap events. | Settings → Privacy "What leaves your phone" now discloses WAPCentral and Google Play. Update the Play **Data safety** form accordingly (device/other ids, app interactions). |
| Permissions | Push permission could be requested at launch by FCM setups. | Only requested from an explicit "Turn on" action. No new runtime permissions; Save to Music uses MediaStore (no storage permission). |
| Copyright / IP | Editing could be used on radio streams or third-party content. | Studio only accepts local files / user-picked files; radio streams cannot be recorded or edited; in-app notice "Only edit audio you own or have the rights to use". |
| Credentials | WAPCentral `X-App-Key` must not be committed. | Supplied at build time from git-ignored `app/dart_defines/wapcentral.json` (example committed). Never logged. |
| Background | Foreground service is `mediaPlayback` only (Media3). Studio work runs only while the app is open. | No change needed. |

Still required before release (not code): Play Console in-app product, Data safety form update, release signing (currently debug signing), FCM test send from WAPCentral.

## 3. Build & automated tests

- `flutter analyze` → **No issues found**.
- `flutter test` → **86 tests passed** (19 new in `test/features_test.dart`: WAPCentral client, notification sync/merge/read-sync/delete/undo/offline, link safety, promotions gating incl. Premium, entitlement persistence/revocation, Studio request mapping, bell/Notification Center/Studio widgets; goldens regenerated for the new header and Studio/Settings pages).
- `flutter build apk --release --dart-define-from-file=dart_defines/wapcentral.json` → built (57.1 MB, universal APK).

## 4. Real-device testing

Device: Xiaomi 2201116SI, Android 13, 1080×2400. Release build. Screenshots in `docs/qa/device2/`.

| # | Scenario | Result |
|---|---|---|
| 1 | Cold launch, new header (bell + gear) | Pass (`01_launch.png`, `07_home_header.png`) |
| 2 | Notification Center pulls live WAPCentral feed ("Welcome aboard!") | Pass (`02_notifications.png`) |
| 3 | Detail page, bold markdown, marks read; Unread count clears | Pass (`03_notification_detail.png`) |
| 4 | "Turn on" alerts → Android 13 permission prompt → granted, card disappears | Pass (`04_push_permission.png`) |
| 5 | Firebase initializes; FCM token obtained | Pass (logcat `FirebaseApp initialization successful`) |
| 6 | Live WAPCentral promotion (`camp_01`) verified (RS256) and shown as compact 100 dp Sponsored row | Pass (`08_home_sponsored_compact.png`) |
| 7 | Lifetime Premium banner at bottom of Home | Pass (`06_home_scrolled.png`) |
| 8 | Studio hub, tools, Sound & EQ entry, light/dark | Pass (`09_studio.png`, `40_studio_dark.png`) |
| 9 | Trim: waveform, drag handles, preview, export M4A 192 kbps | Pass — output verified with ffprobe: AAC 44.1 kHz stereo, 45.9 s = selection |
| 10 | Save to Music → `Music/Hangout Studio/` | Pass |
| 11 | Merge MP3 (44.1 k) + M4A (48 k mono) + WAV (22.05 k), 2 s crossfade, normalize | Pass — 176.0 s (= 75+60+45−2×2), peak −0.2 dBFS |
| 12 | Mix: layer at 25 s offset, −4 dB, fades | Pass — 85.4 s (layer extends past base) |
| 13 | Split at 0:30 → two files | Pass (`29_split_done.png`) |
| 14 | Cut out 15 s from the middle | Pass — 59.95 s |
| 15 | Share sheet with the export | Pass (screenshot omitted: shows personal contacts) |
| 16 | Save as… → system picker → Downloads | Pass (identical size written; test file removed afterwards) |
| 17 | Source file deleted underneath → export fails gracefully with clear message | Pass |
| 18 | Radio playback, live ICY title | Pass (`31_radio_playing.png`) |
| 19 | Background (Home button) and screen-off playback; media notification | Pass (PlaybackState=PLAYING after 10 s screen off) |
| 20 | Premium page → purchase → Play connected, product not found → honest "unavailable, nothing charged" | Pass (`39_premium_purchase_attempt.png`) |
| 21 | Settings page, Premium card, palettes, theme switch | Pass (`38_settings.png`) |
| 22 | No crashes / `AndroidRuntime` errors during the session | Pass |

Fixed during device testing:
- Sponsored card disappeared after scrolling: every rebuild counted an impression and hit the campaign's 40/day frequency cap → now one impression per campaign per session.
- Waveform loading was slow (~5 s for 85 s audio): decoder moved to MediaCodec async mode and waveform analysis split across 4 parallel codec instances → 2.6 s, with a % progress indicator.
- Save confirmations were hidden behind the export sheet → now shown inside the sheet.
- Studio tool cards overflowed at large text → height scales with text size, single column above 1.6×.
- Sponsored card was a large banner → compact 100 dp row (per product direction).

Not verifiable on this device/session: a real purchase (no Play Console product), receiving a WAPCentral push (needs a dashboard send), WAV export (Premium-gated; WAV writer covered by code review only).

## 5. Running locally

```
cd app
flutter run --release --dart-define-from-file=dart_defines/wapcentral.json
```
Without the defines file the app runs normally with all WAPCentral features hidden.

## 6. Branding, splash and store assets (2026-12-02/03)

| Item | Status | Evidence |
|---|---|---|
| Launcher icon: adaptive (background + foreground + **monochrome** for Android 13 themed icons), round, legacy densities, 512 px Play icon | DONE_VERIFIED | `store_assets/icon_preview.png`; checked on the device's MIUI launcher, where the mark was shrunk to clear MIUI's tighter mask |
| Animated splash: Android 12+ system splash (same night colour and mark) → Flutter `AnimatedSplash` (live equalizer bars, radio ripples, wordmark, tagline "Music That Moves With You", dissolve into Home; reduced motion → short fade; tap to skip) | DONE_VERIFIED | Cold-start screen recordings. The hand-off had a blank frame and a dimmed mark; fixed by keeping the mark in the window background and removing the system splash exit fade |
| Play Store screenshots, 8 × 1080×1920 | DONE | `store_assets/screenshots/` (genuine device captures) |
| Feature graphic 1024×500 | DONE | `store_assets/feature_graphic.png` |
| Promo Reels video 1080×1920, 26 s, original soundtrack | DONE | `store_assets/reels/hangout_reel_1080x1920.mp4` |

Live WAPCentral check (2026-12-02): the promotion endpoint now returns `enabled: false`, and the app hides the Sponsored row, so the "disabled in WAPCentral → hidden" requirement is confirmed against production.
