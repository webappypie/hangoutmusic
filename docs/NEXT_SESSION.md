# Hangout — status (updated 2026-12-02 evening)

**All planned work is complete.** Store assets are in `store_assets/` (see its README). Only the external blockers below remain.

<details><summary>Earlier pause notes</summary>


Done and committed:
- **Development:** Notification Center, Audio Studio, WAPCentral promotions (compact 100 dp Sponsored row), Play Billing Premium, Home/Settings banners, Play policy fixes. 87 tests pass.
- **Real-device testing:** 22 scenarios on the Xiaomi phone. See `docs/RELEASE_1_2_REPORT.md`.
- **Launcher icon:** adaptive, round, themed/monochrome and 512 px Play icon (`tools/branding/`, `store_assets/play_icon_512.png`). Checked on the MIUI launcher.
- **Animated splash:** `app/lib/app/animated_splash.dart`, plus the Android 12+ system splash and the legacy launch background.

Resume here:
1. **Splash hand-off check.** `NormalTheme` window background now shows the mark behind Flutter, which should remove the one empty frame at the hand-off. This is NOT yet built or checked on the device. Rebuild, then screen-record a cold start:
   `cd app && flutter build apk --release --dart-define-from-file=dart_defines/wapcentral.json`
2. **Play Store screenshots** (8): take them from the real app on the device, with Dark/Midnight and other palettes. Put each in a designed frame with a headline and feature callouts. Save to `store_assets/screenshots/`.
   - The phone's library has personal WhatsApp audio (PTT-/AUD- files). Keep it out of the screenshots and use only the "Hangout Test Audio" tracks.
3. **Feature graphic:** 1024×500, saved to `store_assets/feature_graphic.png`.
4. **Promo Reels video:** 1080×1920, 15–30 s. Use real screen recordings (adb screenrecord falls back to 720×1280 on this phone), with motion graphics and original music synthesized with ffmpeg. Saved to `store_assets/reels/`.
5. **Docs and commit:** update the release report and changelog, then commit.

</details>

External blockers (for the user):
- Create the Play Console in-app product `hangout_premium_lifetime`.
- Update the Data safety form.
- Set up release signing.
- Send a test push from WAPCentral to confirm FCM delivery end to end.
