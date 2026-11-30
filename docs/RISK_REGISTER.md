# Hangout — Risk Register

**Last Updated:** 2026-11-30 (Phase 0)

| ID | Risk | Severity | Likelihood | Mitigation / Action |
|---|---|---|---|---|
| **R-01** | **Old Play Store enforcement unknown** (2022 removal/suspension notice, original package ID, and developer account standing unverified) | **Critical** | High | Do not submit to Google Play until enforcement email, account standing, and signing/package lineage are verified. Never evade enforcement with a new account/package. |
| **R-02** | **WAPCentral `X-App-Key` exposed in guide files** (`WAPCentral_Hangout_Music_Integration_Guide.md` in root and `docs/integrations/`) | **High** | High | Exclude guide files in `.gitignore` before any Git commit/push; inject key via `--dart-define=WAP_APP_KEY`; rotate key in WAPCentral Dashboard if ever exposed. |
| **R-03** | **Missing `wap_*_sdk` packages on pub.dev** (`wap_core_sdk`, `wap_ads_sdk`, `wap_notifications_sdk`, `wap_promo_sdk`) and missing JSON schemas for Ads/Notifications endpoints | **High** | Confirmed | Escalate to user for private package repo/paths or sample API payloads; keep local playback 100% decoupled. |
| **R-04** | **MusicBrainz & Cover Art Archive commercial terms** (MusicBrainz requires commercial plan; CAA images are copyrighted by uploaders) | **High** | Confirmed | Do not integrate MusicBrainz or Cover Art Archive into production without commercial license/clearance. Prefer embedded local tags/artwork. |
| **R-05** | **LRCLIB commercial lyrics rights** (Free API does not automatically grant commercial lyrics redistribution rights) | **Medium** | Medium | Gate behind provider adapter + remote kill switch; complete legal review before production enabling. |
| **R-06** | **OEM AudioEffect variance & silent failures** (`Equalizer`, `BassBoost`, `Virtualizer` vary by Android OEM/Bluetooth route) | **Medium** | High | Query `AudioEffect.queryEffects()` and effect capabilities at runtime; show honest unsupported-device states; never fake DSP. |
| **R-07** | **OEM background process killing** (Xiaomi/Samsung/Oppo aggressive battery savers killing playback) | **Medium** | High | Use Media3 `MediaSessionService` with `mediaPlayback` foreground service, proper `AudioFocus`, and state/queue persistence for recovery. |
| **R-08** | **Google Play Target API 36 mandate** (Required after Aug 31, 2026; Android 15/16 FGS & scoped media rules) | **Medium** | Confirmed | Target API 36 from Day 1; test permissions (`READ_MEDIA_AUDIO`, `POST_NOTIFICATIONS`) and FGS start-from-foreground rules on API 36 emulator/device. |
