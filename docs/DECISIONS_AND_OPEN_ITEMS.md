# Hangout — Decisions and Open Items

**Last Updated:** 2026-11-30 (Location-aware rebuild)

## Confirmed Product & Technical Direction
- **Product name:** Hangout ("Your Music. Your World.").
- **Architecture:** Flutter (`3.47.1` / Dart `3.13.1`) UI + Kotlin native Android playback (`Media3 1.11.1` `MediaSessionService`) + local-first SQLite (`Drift`).
- **Android Target:** `compileSdk 36`, `targetSdk 36`, `minSdk 26`, AGP 9.0+ built-in Kotlin (`android.builtInKotlin=true`).
- **Package ID (Provisional):** `com.webappypie.hangoutmusic` (confirmed in `google-services.json` and WAPCentral guide; subject to old Play enforcement check).
- **Firebase Project:** `hangout-music-516310` — `google-services.json` and `GoogleService-Info.plist` verified as client configurations (not service-account keys).
- **WAPCentral Base URL & App ID:** `https://wapcentral.webappypie.com/api/platform/v1`, `app_1796034286191`. Enabled modules: `Ads`, `Notifications`, `Promotion`, `Service Control`.
- **No YouTube/Spotify audio extraction or streaming:** Strictly enforced.
- **No MusicBrainz / Cover Art Archive in production** without commercial agreement/rights clearance.

## Decisions Made Autonomously in Phase 0
1. **ADR-001 — Media3 1.11.1 `MediaSessionService`:** Chosen over Flutter-only audio plugins for reliable background playback, lock-screen controls, audio focus, and Android 15/16 `mediaPlayback` FGS compliance.
2. **ADR-002 — Drift (SQLite) + MediaStore:** Chosen for fast, indexed, offline-first library queries over thousands of tracks without reading audio files on the UI thread.
3. **ADR-003 — Riverpod + GoRouter:** Chosen for compile-safe state management and declarative shell navigation with persistent mini-player.
4. **ADR-004 — Secret Protection in `.gitignore`:** Added `WAPCentral_Hangout_Music_Integration_Guide.md` and `docs/integrations/` to `.gitignore` because the guide contains an unmasked `X-App-Key`.

## Blocking / Open Items Requiring User Input
1. **[PLAY BLOCKER]** Original Hangout package ID (if different from `com.webappypie.hangoutmusic`), 2022 Google Play removal/suspension notice, and current Play Console developer account standing.
2. **[WAPCENTRAL SDK]** `wap_core_sdk`, `wap_ads_sdk`, `wap_notifications_sdk`, and `wap_promo_sdk` are not on `pub.dev`. Should we:
   - (a) wait for private Git/local package paths, OR
   - (b) implement direct HTTP clients for the documented endpoints (and if so, please share sample JSON payloads for `/ads/config`, `/ads/custom/track`, `/notifications/devices/register`, and `/notifications`)?
3. **[MONETIZATION]** Final Play Console `INAPP` product ID and lifetime price for Hangout Premium (can be deferred until Phase 7, using a placeholder product ID in dev).
4. **[SCOPE CONFIRMATION]** Confirm whether Discover (Phase 8) is post-launch or if you have a specific rights-cleared audio catalogue ready for launch.


## Location-Aware Rebuild — Decisions (30 Nov 2026)
5. **ADR-005 — Radio Browser direct from app, WAPCentral proxy optional.** Click counts are per end-user IP, so clicks always go direct; search can go through WAPCentral for cache/kill switch once deployed. Alternative (proxy-only) rejected: corrupts provider stats, single point of failure.
6. **ADR-006 — On-device Geocoder over web geocoders.** Keeps coordinates on the phone; public Nominatim/Photon/BigDataCloud rejected (policy, or coordinates leave device).
7. **ADR-007 — Regional label threshold.** "On air in *Region*" only with ≥4 exact `state` matches; otherwise country + explanation.
8. **ADR-008 — Cleartext for streams only.** Many stations are `http://`; base config permits cleartext, API domains pinned to https; artwork https-only.
9. **ADR-009 — No weather in this build.** Open-Meteo free tier is non-commercial; MET Norway recommended via WAPCentral (pending approval).
10. **ADR-010 — Premium is not sold without Play Billing.** UI shows "unavailable"; never grants entitlement locally.
11. **ADR-011 — `shared_preferences` for small on-device state** (settings, favourites, recents, location label, catalog cache) — simple, maintained, no schema migration needed for JSON blobs; SQLite stays for the music library.

## Resolved
- WAPCentral SDKs: present locally in `D:\Mobile-App\WAPCentral\sdks` (path/git dependencies), not missing.

## Open (need product owner)
- Deploy WAPCentral `feat/radio-catalog-provider` and enable `radio` for Hangout.
- Weather provider choice (MET Norway recommended).
- Lyrics/metadata licensing; events partnership.
