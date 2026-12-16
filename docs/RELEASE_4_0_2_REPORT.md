# Hangout 4.0.2 (build 42) — release report

Date: 2026-12-16 · Branch: `feat/themes-and-store-listing` (final build from commit `6d582f2`)

## Build and signing — DONE_VERIFIED
| Item | Value |
|---|---|
| Package | `com.webappypie.hangoutmusic` |
| versionName / versionCode | `4.0.2` / `42` (`pubspec.yaml`, WAPCentral `appVersion`, radio-browser User-Agent; verified with `aapt2 dump badging` and on the device with `dumpsys package`) |
| AAB (Play upload) | `app/build/app/outputs/bundle/release/app-release.aab`, 71,132,063 bytes, SHA-256 `da2a5392…66f1f2c7` |
| APK (side-load/test) | `app/build/app/outputs/flutter-apk/app-release.apk`, 70,129,805 bytes, SHA-256 `e8a8b415…c66841f30` |
| Signing certificate | `CN=Md Azad, OU=Web Appy Pie`, SHA-256 `4D:BF:6E:24:E1:CE:C4:06:42:5F:34:BD:F0:67:FC:C0:8B:35:D9:75:AD:76:7B:44:DB:34:95:27:25:C9:A3:81` — same upload key as 4.0.1 (AAB via `keytool -printcert -jarfile`, APK via `apksigner verify`: one signer) |
| Build flags | `--dart-define-from-file=dart_defines/wapcentral.json` only. No `HANGOUT_ADS_LOG`, no `HANGOUT_ADS_TEST_SUITE` |
| New permissions since 4.0.1 | `com.google.android.gms.permission.AD_ID`, `android.permission.ACCESS_ADSERVICES_AD_ID` (ads and analytics) |

Rebuilt on 16 Dec 2026 (same version 4.0.2 / 42) with: 6 themes (2 free, 4 Premium), the disc artwork fix for station logos and the full "N songs" label on Home. Checked again on the phone: start 1.9 s, Home, live radio with the CD style, no crashes.

Final rebuild on 16 Dec 2026 (same version 4.0.2 / 42, commit `6d582f2`) adds the ads pacing and the Ad-Free hour:
- Interstitials only at natural breaks (Studio save, radio stop, leaving the player after 10+ min idle): at most 5 a day, 3 minutes apart, none in the first 24 hours after install or the first 2 minutes of a session, never while audio plays.
- Rewarded ads are opt-in only, at most 5 a day.
- Home header pill "Ad-Free for 1 Hour" (theme colour; green countdown while on, amber in the last 5 minutes) and the "Get 1 Hour Ad-Free" dialog: one rewarded ad gives no ads and every Premium feature for 1 hour.
- Tapping a locked Premium feature offers "Go with Premium" or "Use Ad-Free for 1 hour".

Checked on the phone with this production-signed APK: update install keeps data and a running Ad-Free hour, green countdown pill, no banner during the hour, Premium themes unlocked during the hour, Home mix plays and pauses, no crashes. Earlier test build of the same code: rewarded ad granted the hour (`rewardGranted: true`), radio-stop interstitial shown once and not again within 3 minutes.

## What's new
See `docs/CHANGELOG.md` (entries of 15 and 16 December 2026): LevelPlay ads, WAPCentral runtime config and analytics, vinyl Home top, "Hide voice notes and recordings", rebuilt Premium page, Premium themes / sleep extras / EQ presets / Turntable, Cassette, Vintage radio and Boombox players, free CD player.

## Tests
- `flutter analyze`: no issues.
- `flutter test`: **147/147 pass**.

## Device check (Xiaomi 2201116SI, Android 13, production-signed APK installed over 4.0.1)
| Scenario | Result |
|---|---|
| Update install over the signed 4.0.1, no data loss | Pass |
| Cold start | Pass, 2.3 s, no crash |
| Home: vinyl stage (real song up first), mode chips, Mediovo promotion | Pass |
| Play the Home mix (media session PLAYING), pause | Pass |
| Earlier today on the same code: banner and interstitial (Unity test ads), Premium page, player style picker, CD player, Settings switch, library filter (537 → 9 songs) | Pass |
| Live ads after resetting the LevelPlay test device | Request reaches LevelPlay; "509 No fill" (ironSource account pending approval, Meta not set up, app not yet live) |

Engine log note: Impeller prints "SetInheritedOpacity" validation messages during the first frames. They are not errors in app code and caused no visible or functional problem.

## Before rolling out (owner)
1. Publish `docs/legal/privacy-policy.html` and `docs/legal/terms-conditions.html` (both effective 16 Dec 2026) at the existing URLs.
2. Update Play Console as listed in `store_assets/PLAY_CONSOLE_4.0.2.md`: Ads, Advertising ID, Data safety, Premium description.
3. Create the in-app product `hangout_premium_lifetime` if not done (price showed ₹1,299.00 on the device, so it exists for this account).
4. Block real-money gambling ads and ads that open the Play Store without a tap: Unity Ads content filtering and LevelPlay Ad Quality.
5. Remove the phone from LevelPlay Setup → Test devices to see live ads.
6. Publish Hangout's runtime config in WAPCentral so the dashboard ad limits (5 interstitials, 5 rewarded) reach the app; until then the app's built-in limits apply.
7. Upload the AAB to Production as a draft and roll out when ready.
