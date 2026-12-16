# Hangout 4.0.2 (42) — Play Console submission sheet

Changes against `store_assets/PLAY_CONSOLE_4.0.1.md`. Anything not listed here stays as in that sheet.

## Release
- Track: Production, prepared as a **draft** (roll out only with the owner's go-ahead).
- Artifact: `app/build/app/outputs/bundle/release/app-release.aab`, versionCode 42, versionName 4.0.2, signed with the same production upload key as 4.0.1 (see `docs/RELEASE_4_0_2_REPORT.md`).
- Release name: `4.0.2 (42)`

### Release notes (en-US, max 500 chars)
```
• New Home: your own music on a spinning record, with one-tap mixes for every mood
• Voice notes and call recordings are hidden from your music (Settings → Privacy)
• Better sleep timer and Now Playing styles: Classic and CD
• Premium: no ads, Turntable, Cassette, Vintage radio and Boombox players, Ember/Monsoon/Gold/Neon themes, sleep fade-out, saved EQ presets
• Bug fixes and polish
```

## Must change before this release goes live
| Item | 4.0.1 answer | 4.0.2 answer | Why |
|---|---|---|---|
| **Privacy policy URL content** | 2 Dec version | Publish `docs/legal/privacy-policy.html` (effective 16 Dec 2026) and `docs/legal/terms-conditions.html` (16 Dec 2026) at the same URLs | Ads and analytics are new; Premium no longer removes promotions |
| **Ads** declaration | Yes (house ads) | **Yes** (Unity LevelPlay, Unity Ads, Meta Audience Network + house promotions) | Third-party ad SDKs |
| **Advertising ID** | No | **Yes** — used for advertising (ads SDKs) and analytics (Firebase). `AD_ID` permission is in the manifest | Ads and Firebase Analytics |
| **Data safety** | see 4.0.1 | Add the rows below | New SDKs collect data |
| Target audience | 13+ | 13+ (unchanged). Not designed for children; the ad SDKs are not configured for child-directed traffic | Families policy |
| Full description, Premium paragraph | "Remove sponsored promotions…" | Replace with the paragraph below | Premium changed |

### Data safety — rows to add
| Data type | Collected | Shared | Optional | Purpose |
|---|---|---|---|---|
| Device or other IDs — advertising ID | Yes | **Yes** (Unity LevelPlay / Unity Ads / Meta for ads) | No (free tier) | Advertising or marketing; Analytics |
| App interactions (ad impressions, clicks) | Yes | Yes (ad networks) | No | Advertising or marketing; Analytics |
| App info and performance — crash/diagnostics from ad SDKs | Yes | Yes | No | Analytics |
| App interactions — screens viewed, app opens (Firebase Analytics) | Yes | No (Google is a service provider) | **Yes** (Settings → Privacy → "Share anonymous usage statistics") | Analytics |
| Approximate location (from IP, by ad networks) | Yes | Yes | No | Advertising or marketing |

Keep all 4.0.1 rows. Encryption in transit: Yes. Deletion request: Yes (support page).

### Full description — new Premium paragraph
```
HANGOUT PREMIUM (OPTIONAL, ONE-TIME)
No ads, plus Turntable, Cassette, Vintage radio and Boombox players, Ember, Monsoon, Gold and Neon themes, sleep timer fade-out and "end of song", saved EQ presets and lossless WAV / 256 kbps Studio exports. Radio, your music, Studio editing and background play are free for everyone.
```

## Not changed
Screenshots, feature graphic, icon, category, contact details, content rating answers (still: uncurated internet content Yes, digital purchases Yes), foreground service declaration, permissions other than `AD_ID`.

Optional later: new screenshots of the vinyl Home and the Premium players.
