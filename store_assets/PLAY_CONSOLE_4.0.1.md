# Hangout 4.0.1 (41) — Play Console submission sheet

Every answer below comes from the 4.0.1 code (see `docs/legal/privacy-policy.html` for the data-flow evidence).

## Release
- Track: Production, prepared as a **draft** (not rolled out without final owner authorization).
- Artifact: `app/build/app/outputs/bundle/release/app-release.aab`, versionCode 41, versionName 4.0.1, signed with the production upload key (SHA-256 `4D:BF:6E:24:E1:CE:C4:06:42:5F:34:BD:F0:67:FC:C0:8B:35:D9:75:AD:76:7B:44:DB:34:95:27:25:C9:A3:81`).
- Release name: `4.0.1 (41)`

### Release notes (en-US, max 500 chars)
```
Hangout is reborn as a music & radio companion:
• Live radio from your area and around the world
• Play the music saved on your phone, with background play
• Audio Studio: trim, merge, mix and export your tracks
• Sound & EQ, sleep timer and data saver
• Notification Center for news and updates
• New look with dark, light and colour palettes
• Optional one-time Premium: no promotions + WAV/256 kbps exports
```

## Main store listing
- **App name (30):** `Hangout: Radio & Music Player`
- **Short description (80):** `Live local radio, your own music and a pocket audio studio. No account needed.`
- **Full description:**
```
Hangout is a music and radio companion that moves with you.

LIVE RADIO FROM WHERE YOU ARE
• Thousands of internet radio stations from the community directory radio-browser.info
• Stations for your area: pick a country or region, use your phone's region, or share your approximate area once
• Search by name, genre or country; save favourites and hide stations you don't want
• Live song info where stations provide it, sleep timer and data saver

YOUR MUSIC, BEAUTIFULLY PLAYED
• Plays the audio files already on your phone
• Playlists, favourites and recently played
• Keeps playing in the background with lock-screen and notification controls
• Sound & EQ: equaliser, bass boost and virtualizer

AUDIO STUDIO IN YOUR POCKET
• Trim with a live waveform, fade in and out
• Merge and mix tracks
• Export and save to Music, save anywhere, or share

MADE FOR YOU
• Dark, light and auto themes with colour palettes
• Large-text friendly and reduced-motion support
• No sign-up. Your songs, playlists and history stay on your phone.

HANGOUT PREMIUM (OPTIONAL, ONE-TIME)
Remove sponsored promotions and unlock lossless WAV and 256 kbps Studio exports. Radio, your music, Studio editing and background play are free for everyone.

Radio stations are independent third parties; station names and logos belong to their owners.
```
- **App icon:** `store_assets/play_icon_512.png`
- **Feature graphic:** `store_assets/feature_graphic.png`
- **Phone screenshots:** `store_assets/screenshots/01…08_*.png` (Settings changes in 4.0.1 do not appear in any screenshot except the palette shot, which is unaffected)
- **Video:** YouTube demo URL (when published)
- **Category:** Music & Audio
- **Contact:** website `https://webappypie.com/apps-products`, support via `https://webappypie.com/support?platform=android&type=mobile-app&application=hangoutmusic` (Play also requires a contact email — use the account's existing developer email)
- **Privacy Policy URL:** `https://webappypie.com/apps-products/hangoutmusic/privacy-policy`

## App content (policy declarations)
| Declaration | Answer | Evidence |
|---|---|---|
| Privacy policy | URL above | must be live first |
| App access | All functionality available without special access (no login) | no account system |
| **Ads** | **Yes, contains ads** | Home "Sponsored" row is a house ad (WAPCentral cross-promotion). Play counts house ads as ads; only a menu "More apps" link is exempt. |
| Content rating (IARC) | Music/radio app; answer **Yes** to "users can access unfiltered/uncurated content from the internet" (radio streams), no user-to-user communication, no location sharing with others, digital purchases **Yes** | radio streams are uncurated third-party content |
| Target audience | 13+ (13–15, 16–17, 18+); **not** designed for children; appeal-to-children: No | uncurated radio; Families policy not targeted |
| News app | No | |
| Health / Financial features / Government | No | |
| Data safety | see below | |
| Foreground service | `mediaPlayback` — "Media playback: radio and local music keep playing in the background when the user leaves the app"; provide a short video of background playback | `HangoutPlaybackService` |
| Permissions: READ_MEDIA_AUDIO | core feature: playing the user's music | |
| Location (approximate, foreground only) | not a sensitive "background location" declaration; none required | coarse, user-initiated |
| Advertising ID | **No** — app does not use the advertising ID | no ads/analytics SDKs; check that no dependency adds `AD_ID` (verified in merged manifest) |

## Data safety
Encryption in transit: **Yes** for all collected data (WAPCentral and radio-browser are HTTPS-only by network security config). Deletion request: **Yes** — users can request via the support page.

| Data type | Collected | Shared | Optional | Purpose |
|---|---|---|---|---|
| Device or other IDs (random install ID, FCM token) | Yes | No (WAPCentral is the developer's own service; FCM is a service provider) | Yes (only if notifications run; the install ID is created on first use of the Notification Center/push) — mark **Required** if unsure | App functionality (notifications), Developer communications |
| App interactions (promotion views/taps — aggregate count, no identifier) | Yes | No | No | Analytics (promotion counting) |
| Purchase history | Yes (purchase status from Google Play) | No | Yes | App functionality |
| Approximate location | **No** — processed on device only, never sent off-device (ephemeral/on-device processing is not "collection") | No | — | — |
| Audio files / music files | **No** — processed on device only | No | — | — |
| Search terms sent to radio-browser.info | **Not declared.** The app sends them directly to the public directory only to answer a search the user typed. This qualifies for Play's "user-initiated action" sharing exemption. We never receive or store them. | — | — | — |

Notes:
- Language and time-zone name sent at push registration are not in Play's data-type list as personal data on their own; if Play's form asks, list under "App info and performance → Other" — not required.
- Never claim "No data collected": the install ID and push token are collected.
