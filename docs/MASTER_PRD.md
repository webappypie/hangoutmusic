# Hangout — Master Product Requirements Document

**Version:** 1.0  
**Date:** 30 November 2026  
**Product tagline:** Your Music. Your World.  
**Platform:** Android first; iOS only after Android product validation  
**Product model:** Free + one-time Premium unlock; optional future licensed discovery ecosystem

## 1. Executive summary

Hangout is a premium, privacy-first hybrid music utility. It combines reliable local music playback, intelligent library organization, audio customization, legally sourced music discovery and compliant shortcuts/integrations to external music services.

Hangout is not a replacement streaming catalogue for Spotify, YouTube Music, Apple Music or JioSaavn. It does not extract streams or bypass the official experience of those services.

## 2. Product vision

Make every user's personal music collection enjoyable, organized and easy to control, while offering a safe path to discover new music.

## 3. Core value propositions

1. Excellent local playback that works offline.
2. A fast, intelligent library for large personal collections.
3. Audio customization that works reliably on supported devices.
4. Optional discovery from authorized sources.
5. Privacy-first design with no mandatory account or automatic audio uploads.

## 4. Target audiences

- Offline music listeners with downloaded/local audio.
- Music collectors with large libraries.
- Users who value equalizer and audio controls.
- Regional and independent music explorers.
- Users who use multiple music services but want a personal music home.

## 5. Product pillars and scope

### 5.1 Local Library — P0

- Scan audio via Android MediaStore.
- Handle runtime permission grants, denial, partial/limited access where applicable, revocation and rescan.
- Songs, albums, artists, folders, genres where metadata exists.
- Search, sort, filter and multi-select.
- Favorites and recently played.
- Custom playlists and queue.
- Incremental indexing and change observation.
- Exclude folders and unsupported items.
- Metadata editor only where file write permission and OS policy permit; otherwise clearly explain limitations.
- Duplicate detection using metadata first; optional file hashing only when justified and performant.
- Large-library performance and cancellation/progress UI.

### 5.2 Player — P0

- Native Android playback service using AndroidX Media3 / ExoPlayer.
- Background playback, media notification, lock-screen controls and MediaSession.
- Play/pause, next/previous, seek, shuffle, repeat, queue.
- Audio focus, noisy/headphone unplug handling, Bluetooth controls.
- Restore playback state and queue after process death/restart where technically possible.
- Handle corrupt, missing, inaccessible and unsupported files.
- Gapless playback and crossfade only where supported and verified.
- Sleep timer.
- Playback speed where supported.
- Audio route/device changes.
- Android Auto only after MediaSession browsing is compliant and tested.

### 5.3 Audio Studio — P1

- Equalizer UI backed by real Android audio effects.
- Presets and custom user presets.
- Bass boost / virtualizer only when supported.
- Clear capability detection and graceful fallback.
- Visualizer with no false claims about DSP.
- Never claim a global system-wide effect if it only affects Hangout playback.

### 5.4 Smart Library — P1

- Smart playlists: recently added, recently played, most played, favorites, never played.
- User-defined filters.
- Optional on-device mood/genre hints only if quality is validated.
- No cloud AI dependency for core use.
- Recommendations must be explainable and dismissible.
- Do not infer sensitive traits from listening behaviour.

### 5.5 Lyrics and artwork — P1/P2

- Prefer embedded artwork and user-owned metadata.
- External artwork lookup must respect provider terms, attribution and image rights.
- Lyrics provider integration only after rights and API terms review.
- Cache metadata/lyrics according to provider terms.
- Clearly distinguish unavailable lyrics from instrumental tracks.
- Do not scrape lyric websites.

### 5.6 Discover — P2

- Launch with a small, verified catalogue of artist-authorized, public-domain or properly licensed recordings.
- Artist and track pages, categories, search and curated collections.
- Track rights metadata: owner, territory, permitted uses, start/end date, takedown status, attribution and source evidence.
- Uploads require artist verification, rights declaration, moderation, takedown process and storage controls.
- No major-label catalogue assumption until signed agreements exist.

### 5.7 Connect — P2/P3

- External app launch and universal links where supported.
- Official OAuth/API only after policy and commercial-use review.
- No extraction, proxy playback, background playback or ad bypass.
- Spotify API use is restricted and must be separately approved for the intended non-streaming use.
- YouTube API use must follow YouTube policies and preserve the official player experience.

### 5.8 Monetization — P0/P1

Free:
- Unlimited local playback.
- Background playback.
- Basic library, search, playlists, queue and playback controls.
- Basic themes and essential controls.
- Non-intrusive advertising only in suitable non-playback surfaces, subject to Play policy.

Premium lifetime:
- Ad-free.
- Advanced themes and visual customization.
- Advanced equalizer presets and supported effects.
- Advanced smart playlists and library tools.
- Additional visualizer styles.
- Premium customization.

Never paywall the user's ability to play their own local music or basic background playback.

### 5.9 WAPCentral — P1

Use the user's supplied integration guide. Candidate responsibilities:
- Ad configuration and remote enable/disable.
- Promotion campaigns.
- Notification campaigns.
- Premium configuration/feature flags if supported by existing contract.
- Remote config and app announcements.
- Optional aggregated analytics only with privacy review.

WAPCentral failure must never break local playback. Use cached last-known-good configuration and conservative defaults.

## 6. Non-goals for initial release

- Building a Spotify/YouTube Music clone.
- Hosting mainstream commercial music without agreements.
- Extracting audio from video services.
- Uploading local user libraries to cloud.
- Mandatory login.
- Social network, public user profiles or chat.
- AI cloud features that materially increase cost without approved business case.
- iOS launch before Android validation.

## 7. User journeys

### First launch
1. Welcome screen explains local-first value.
2. Explain why audio access is needed.
3. Request the minimum relevant Android media permission.
4. Show scan progress and allow cancellation.
5. Show useful empty state if no music is found.
6. Start playback in one or two clear actions.
7. Do not force login, subscription or notifications.

### Daily listening
1. Home offers continue listening, recently added and useful library shortcuts.
2. User starts a track.
3. Mini-player remains accessible.
4. Full player offers clear controls and artwork.
5. Notification and lock-screen controls stay synchronized.

### Discover
1. Explain online connection and data usage.
2. Show only authorized catalogue entries.
3. Handle offline and unavailable states gracefully.

### Premium purchase
1. Show clear lifetime price and benefits.
2. Explain one-time purchase, not recurring billing.
3. Use Google Play Billing.
4. Verify purchase state and restore entitlement.
5. Handle pending, cancelled, refunded and network failure states.

## 8. Success metrics

Initial internal targets, to be validated:
- First successful playback: >= 90% of users who grant media access.
- Crash-free sessions: >= 99.5%.
- D7 retention: >= 20%.
- D30 retention: >= 10%.
- Local library scan completion: >= 99% for supported test fixtures.
- Premium conversion: 2–5% exploratory target.
- Playback failures and interruptions: minimize and segment by device/API level.

## 9. Product principles

- Playback reliability beats visual gimmicks.
- Fast and responsive on mid-range Android devices.
- No mandatory network for local use.
- Honest feature availability.
- Beautiful, accessible and calm UI.
- User control over permissions, data and ads.
- Legal content only.
- Test evidence over claims.
