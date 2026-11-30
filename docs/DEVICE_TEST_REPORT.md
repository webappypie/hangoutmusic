# Device Test Report

**Device:** Xiaomi/Redmi `2201116SI`, Android 13 (API 33), 1080×2400, MIUI · Wi-Fi, no SIM signal
**Build:** debug APK from `feat/location-aware-rebuild` (`d2eb239` + docs) · installed via adb · 30 Nov 2026
**Evidence:** `docs/qa/device/01–09_*.png` (app screens only), `adb dumpsys` output quoted below.

| # | Scenario | Result | Evidence |
|---|---|---|---|
| 1 | Fresh install → onboarding renders, copy fits | PASS | `01_onboarding.png` |
| 2 | "Start with radio only" → Home without any permission; country from phone region (India) | PASS | `02_home_dark.png` |
| 3 | Live Radio Browser data on Home (mode radio, On air in India) | PASS | `02`, `05` |
| 4 | First play shows data-use notice with real MB/hour (≈58 MB/h at 128k) | PASS | `03_data_notice.png` |
| 5 | Live stream plays through Media3 session | PASS | `media_session state=3`, audio focus `GAIN`, metadata = station name + descriptor |
| 6 | ICY "now playing" from station reaches UI ("Quant – Stimulus") | PASS | `04_radio_playing.png` |
| 7 | Duplicate listings collapsed (SomaFM Groove Salad shown once) | PASS (after fix) | `05` |
| 8 | Approximate area grant → "Delhi, IN · Approximate, from this phone" | PASS (grant performed by the device owner during the session) | `08`/`09` |
| 9 | Regional honesty on live data: "Few stations list Delhi, so showing the whole country" | PASS | `05`, `07_radio_tab.png` |
| 10 | Radio tab list, codec/bitrate, favicons + monogram fallback | PASS | `07` |
| 11 | Location sheet above nav bar, countries list | PASS (after fix: nav bar covered sheet; nameless country row) | `08` (before) → `09` (after) |
| 12 | Settings/favourites/location persist across reinstall (`install -r`) and relaunch | PASS | `05` |
| 13 | Dark launch background (no white flash) | PASS (after fix) | `06_launch_dark.png` |
| 14 | Background playback 30 s after HOME | PASS | `state=3`; `isForeground=true`; notification `category=transport`, `vis=PUBLIC`; Hangout is media-button session |
| 15 | Pause via hardware media key | PASS | `KEYCODE_MEDIA_PAUSE` |

## Not verified on device (honest gaps)
- Location **denied / permanently denied** paths on device (covered by unit tests only).
- Offline mode on device (would require toggling Wi-Fi on the owner's phone; covered by widget tests).
- Local-file playback and Audio Studio audible effect after the session-attach fix (no music files granted on this device during the session).
- Lock-screen controls, Bluetooth/headset unplug, Android Auto, OEM battery killers over long sessions.
- HLS station playback specifically (code path present; not exercised).
- Light theme / other palettes on device (verified in golden renders only).
- Small (≤360 dp) and tablet physical devices; TalkBack pass.
- Release (R8/minified) build.

## Privacy note
One screenshot of the notification shade accidentally captured the owner's personal notifications; it was deleted immediately and never committed. Subsequent notification checks used filtered `dumpsys` output only.
