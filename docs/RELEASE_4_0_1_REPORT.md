# Hangout 4.0.1 (build 41) — release report

Date: 2026-12-02 · Branch: `feat/location-aware-rebuild`

## Build and signing — DONE_VERIFIED
| Item | Value |
|---|---|
| Package | `com.webappypie.hangoutmusic` |
| versionName / versionCode | `4.0.1` / `41` (verified with `aapt2 dump badging` and on the device with `dumpsys package`) |
| AAB (Play upload) | `app/build/app/outputs/bundle/release/app-release.aab`, 60,554,640 bytes, SHA-256 `76578cb6…303218` |
| APK (side-load/test) | `app/build/app/outputs/flutter-apk/app-release.apk`, 60,810,062 bytes, SHA-256 `17e271e8…87bda7` |
| Signing certificate | `CN=Md Azad, OU=Web Appy Pie`, SHA-256 `4D:BF:6E:24:E1:CE:C4:06:42:5F:34:BD:F0:67:FC:C0:8B:35:D9:75:AD:76:7B:44:DB:34:95:27:25:C9:A3:81` (the only key in `D:\Mobile-App\keystore\HangoutMusic\keystore.jks`; matched in the AAB with `keytool -printcert -jarfile` and in the APK with `apksigner verify`: one signer, APK Signature Scheme v2) |
| Signing config | `app/android/app/build.gradle.kts` reads the git-ignored `app/android/key.properties`, which holds only two paths. Passwords are never in the repo, and none were printed in logs. |
| Permissions | INTERNET, ACCESS_NETWORK_STATE, ACCESS_COARSE_LOCATION, WAKE_LOCK, READ_MEDIA_AUDIO, READ_EXTERNAL_STORAGE (≤ API 32), POST_NOTIFICATIONS, FOREGROUND_SERVICE(+MEDIA_PLAYBACK), c2dm RECEIVE, BILLING. **No `AD_ID`.** |

Note: the Play listing may use Play App Signing. Then this certificate is the *upload* key, and Play Console has to show the same SHA-256 under **App integrity → Upload key certificate**.

## Tests
- `flutter analyze`: no issues.
- `flutter test`: **88/88 pass**, including a new test that checks every Settings link and confirms Credits and the data blurb are gone.

## Device verification (Xiaomi 2201116SI, Android 13, production-signed release APK)
| Scenario | Result |
|---|---|
| Install production-signed build (the debug-signed 1.2.0 was uninstalled first) and cold launch | Pass: COLD start in 3.28 s, no crash, Firebase initialised |
| Home: suggestions, local stations, Relax radio | Pass |
| Radio tab: local / worldwide / genre chips | Pass |
| Listening area: manual country, then region; Forget restores the phone region | Pass |
| Radio playback, ICY now-playing, favourite, sleep timer sheet | Pass |
| Background playback (HOME pressed): session stays PLAYING, foreground `mediaPlayback` service running | Pass |
| Local music album playback, next track, queue | Pass |
| Studio: trim selection, preview, fades, M4A 192 kbps export, "Export ready" sheet | Pass |
| Sound & EQ presets, Effects tab | Pass |
| Notification Center: WAPCentral feed, detail, read sync | Pass |
| Themes: Dark/Light, 4 palettes | Pass |
| Settings → Help & Contact / More Apps / Privacy Policy / Terms of Use open in Chrome at the exact URLs | Pass (intent check). The Privacy and Terms pages return **404** until they are published. |
| Settings → Rate App opens the Play Store app via `market://`, with an https fallback | Pass (intent). Play shows **"Item not found"**: the listing is not publicly live. |
| Premium screen | Opens. There is no price because the Play product `hangout_premium_lifetime` doesn't exist yet. |
| Sponsored row | Not shown in this session (no active WAPCentral campaign). The row stays hidden in that case. |

## Settings changes — DONE_VERIFIED
- Added a **Support** group: Help & Contact, Rate App (Play app first, then the Play web page), More Apps.
- Added **Privacy Policy** and **Terms of Use** to About. The version row reads from the installed package ("Hangout 4.0.1 (41)").
- Removed "What leaves your phone" and **Credits**. Open-source licence notices are still reachable by tapping the version row, because Apache/MIT/BSD dependencies require attribution.
- If no app can open a link, a snackbar appears with a "Copy link" action.

## Legal documents — written, NOT yet published
`docs/legal/privacy-policy.html` and `docs/legal/terms-conditions.html` are written from the actual data flows (WAPCentral install ID + FCM token + language/timezone; anonymous promo counts; radio-browser queries and play counts; coarse location resolved on device; Play Billing; no ads/analytics/crash SDKs).
**Needs owner confirmation:** governing law is set to India. Contact is the support page only, because no support email was supplied.

## Play policy audit
| Area | Finding |
|---|---|
| Ads declaration | **Yes.** The Home "Sponsored" row is a house ad (Play counts house ads; only a menu "More apps" link is exempt). The row is labelled "Sponsored", is compact, and never covers controls or interrupts playback. |
| Data safety | Collected: device/other IDs (install ID, FCM token), app interactions (promo counts), purchase history. Location and audio files are processed on device and not collected. Encrypted in transit. Deletion via support. See `store_assets/PLAY_CONSOLE_4.0.1.md`. |
| Foreground service | `mediaPlayback`. Declare it and provide a short video of background playback. |
| Content rating / audience | Uncurated internet radio. Target 13+, not designed for children. |
| Permissions | All tied to visible features. Location is coarse, foreground-only and user-initiated. |
| Advertising ID | Not used; there is no AD_ID permission in the merged manifest. |
| Metadata | Listing copy avoids rankings or other claims we can't support. Station names and logos appear only inside the app's own UI. |

## Demo video
`store_assets/demo/hangout_demo_1920x1080.mp4`, about 104 s, 1080p30. All app footage comes from the 4.0.1 release build on the phone. The soundtrack is original and synthesized. Personal audio files are kept out of every frame.

## Blocked on the owner
1. Sign in to webappypie.com/control, Play Console (the Google account that owns developer 7029198685590142388) and YouTube in the browser Claude uses.
2. Confirm the legal text (governing law, contact) before publication.
3. Create the Play in-app product `hangout_premium_lifetime` and set its price.
4. Final authorization before any production rollout.
