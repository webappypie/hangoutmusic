# Hangout — Technical Architecture

## 1. Architectural principles

- Local-first, offline-first.
- Native Android owns long-running playback.
- Flutter owns presentation and product workflows.
- Domain logic must not depend directly on UI widgets or provider SDKs.
- Backend is optional and modular.
- Provider integrations sit behind interfaces/adapters.
- No secret is shipped in the APK.
- Local playback must remain operational if every remote service is down.

## 2. Recommended stack

| Layer | Recommendation |
|---|---|
| UI | Flutter stable channel |
| Android platform | Kotlin |
| Playback | AndroidX Media3 / ExoPlayer |
| Session and notification | MediaSessionService |
| Library discovery | Android MediaStore |
| Local persistence | SQLite via Drift or equivalent maintained library |
| State management | Choose one maintained approach and use consistently |
| Routing | Declarative router with deep-link support |
| DI | Lightweight, testable dependency injection |
| Network | Typed HTTP client with timeouts/retry/backoff |
| Crash reporting | Firebase Crashlytics after privacy review |
| Analytics | Minimal Firebase Analytics or WAPCentral-approved aggregation |
| Purchase | Google Play Billing |
| Backend | Existing WAPCentral APIs where documented; otherwise defer |
| CI | GitHub Actions or existing project CI |

Version selection:
- Verify latest stable Flutter/Dart and compatible packages at bootstrap.
- Research checked on 30 Nov 2026 listed Flutter 3.50.1 / Dart 3.14.0 and Media3 1.11.1 as current stable. Re-check official release pages before pinning.
- Avoid alpha/beta dependencies in production unless justified and approved.

## 3. Layered architecture

### Flutter
- Presentation: screens, components, design tokens, navigation.
- Application: use cases, state, orchestration.
- Domain: entities, repository interfaces, business rules.
- Data: local DB, MediaStore bridge, provider adapters, remote clients.
- Platform bridge: typed event and command interface to Kotlin playback service.

### Kotlin Android
- PlaybackService extends MediaSessionService.
- ExoPlayer lifecycle and audio focus.
- MediaSession and notification.
- MediaStore query/index bridge.
- Audio effect capability manager.
- Android Auto integration later.
- Platform permission and media access handling.

## 4. Playback contract

Create a typed bridge with commands:
- initialize
- setQueue
- play
- pause
- seek
- skipNext
- skipPrevious
- setShuffle
- setRepeatMode
- setPlaybackSpeed
- addToQueue
- removeFromQueue
- moveQueueItem
- getSnapshot

Events:
- playbackStateChanged
- currentTrackChanged
- positionChanged (throttled)
- queueChanged
- audioRouteChanged
- playbackError
- audioFocusChanged
- serviceReady

Requirements:
- Do not send position updates every frame. Throttle sensibly.
- Reconnect Flutter UI to existing service after activity recreation.
- Service is source of truth for playback.
- Handle stale media URI and revoked permissions.
- Use stable media IDs, not list indices as identity.

## 5. Media indexing

- Use MediaStore as source of truth for device media.
- Store normalized metadata and stable content URI references.
- Track last scan state and provider change/version markers.
- Use incremental change observation where available; full rescan fallback.
- Do not assume filesystem paths are available.
- Do not read full audio files merely to display library lists.
- Build indexes off the main thread.
- Support cancellation, progress and recoverable errors.
- Keep duplicate detection optional and resource-aware.

## 6. Suggested database entities

- Track(id, mediaStoreId, contentUri, title, artist, album, albumArtist, durationMs, mimeType, sizeBytes, dateAdded, dateModified, trackNumber, discNumber, genre, artworkKey, availabilityState)
- Album(id, normalizedTitle, albumArtist, artworkKey, year)
- Artist(id, normalizedName, displayName)
- Playlist(id, name, createdAt, updatedAt, sortOrder, isSmart)
- PlaylistTrack(playlistId, trackId, position, addedAt)
- Favorite(trackId, createdAt)
- PlayHistory(id, trackId, playedAt, durationPlayedMs, completionRatio)
- UserPreset(id, name, bandsJson, createdAt, updatedAt)
- ExcludedLocation(id, locationKey, displayName)
- AppSetting(key, value, updatedAt)
- CachedProviderMetadata(provider, externalId, payload, fetchedAt, expiresAt, licenseNotes)

Do not store raw audio or unnecessary full paths. Add schema migrations and indexes.

## 7. Repository layout

```text
hangout/
├── AGENTS.md
├── CLAUDE.md
├── GEMINI.md
├── README.md
├── app/
│   ├── lib/
│   │   ├── app/
│   │   ├── core/
│   │   ├── design_system/
│   │   ├── features/
│   │   │   ├── home/
│   │   │   ├── library/
│   │   │   ├── player/
│   │   │   ├── playlists/
│   │   │   ├── audio_studio/
│   │   │   ├── lyrics/
│   │   │   ├── discover/
│   │   │   ├── connect/
│   │   │   ├── premium/
│   │   │   └── settings/
│   │   └── shared/
│   ├── android/
│   │   └── app/src/main/kotlin/<package_path>/
│   │       ├── playback/
│   │       ├── mediastore/
│   │       ├── audio/
│   │       └── platform/
│   └── test/
├── backend/                  # only if/when online catalogue needs it
├── docs/
├── prompts/
├── config/
└── .github/workflows/
```

## 8. Backend boundary

Do not create a backend just because the architecture diagram has one. Add backend only for a concrete requirement:
- licensed discovery catalogue;
- artist accounts and uploads;
- server-held API credentials;
- verified purchase/entitlement validation if required;
- WAPCentral integration that is already supported by its contract.

Use WAPCentral if it already provides the required capability. Do not duplicate services.

## 9. Reliability and performance

- Startup should show usable UI without waiting for network.
- Avoid loading full artwork bitmaps into memory; use bounded thumbnails and caching.
- Paginate/virtualize large lists.
- Avoid synchronous file hashing for every track.
- Use background isolates/threads for expensive work.
- Measure memory, battery, cold start and scan speed on mid-range devices.
- Cache only data allowed by source terms.
