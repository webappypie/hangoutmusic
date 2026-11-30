# Hangout — UX Discovery & Design System Specification

**Phase:** 1 (Foundation & Design System)  
**Date:** 2026-11-30  
**Tagline:** *Your Music. Your World.*

---

## 1. User Personas & Jobs-to-be-Done (JTBD)

1. **Aarav — Offline Commuter & Collector**
   - *Context:* Large local FLAC/MP3 library (2,000+ tracks), commutes through low-signal metro areas, values battery life and zero-lag playback.
   - *JTBD:* "When I open Hangout on the train, I want to resume my last track in one tap, browse by album or folder without internet, and never see a login wall."
2. **Maya — Sound Enthusiast**
   - *Context:* Listens on wired IEMs and Bluetooth headphones, tweaks EQ per genre.
   - *JTBD:* "When I switch from podcasts to bass-heavy electronic music, I want a real, responsive equalizer with saved presets—and honest feedback if a Bluetooth device blocks an effect."
3. **Rohan — Independent Music Explorer**
   - *Context:* Wants to discover indie/public-domain tracks legally without ad-bloated video apps.
   - *JTBD:* "When I'm in the mood for something new, I want a calm, curated discovery space that works cleanly alongside my local library."

---

## 2. Information Architecture & Navigation

### Primary Shell (Bottom Navigation + Persistent Mini-Player)
Five balanced destinations optimized for one-handed thumb reach:
1. **Home** — Continue Listening, Daily Mix, Mood Mixes, Recently Added.
2. **Library** — Songs, Albums, Artists, Folders, Genres + Search, Sort, Filter.
3. **Discover** — Rights-cleared & independent music showcase, genre chips, artist spotlights.
4. **Playlists** — Featured mixes, Create Playlist, custom & smart playlists.
5. **Settings** — Local profile, Hangout Premium, Playback, Library, Appearance, Privacy, About.

### Dedicated / Modal Flows
- **Onboarding & Permission Rationale** (first-launch + permission recovery)
- **Full-Screen Now Playing** (hero artwork, seek bar, transport controls, Sleep Timer, Favorite, Lyrics, Queue)
- **Playing Next (Queue)** (drag-to-reorder, remove, clear queue, empty state)
- **Lyrics** (synced/plain view + unavailable/instrumental state)
- **Audio Studio** (accessible from Now Playing & Settings; 10-band EQ, presets, reactive visualizer, Bass Boost, Virtualizer, capability status)
- **Search** (instant filter across songs, albums, artists, playlists)
- **Playlist Detail** (track list, play all, shuffle, add/remove tracks)
- **Hangout Premium** (one-time lifetime unlock, restore purchase, state handling)

---

## 3. Original Visual Direction & Design Tokens

- **Personality:** Calm, tactile, artwork-heroic, AMOLED-conscious. No neon glow spam, no glassmorphism clutter, no stock Material template feel.
- **Dark Theme (Primary):**
  - `bgBase`: `#09090D` (deep obsidian, near-AMOLED)
  - `bgElevated`: `#12121A` (cards, mini-player, bottom nav)
  - `bgSurface`: `#1A1A26` (chips, inputs, secondary surfaces)
  - `accentPrimary`: `#8B5CF6` (restrained electric violet)
  - `accentSoft`: `#2E2348` (selected pill/surface tint)
  - `textPrimary`: `#F5F5FA`
  - `textSecondary`: `#A0A0B8`
  - `textMuted`: `#6E6E85`
- **Light Theme (First-Class, Not Inverted):**
  - `bgBase`: `#F7F6FB` (warm alabaster tint)
  - `bgElevated`: `#FFFFFF` (crisp elevated cards with subtle `#E8E5F2` hairline border)
  - `bgSurface`: `#EFEBF8` (chips, inputs)
  - `accentPrimary`: `#6D28D9` (deep accessible violet, >= 4.5:1 contrast on white)
  - `accentSoft`: `#EDE9FE`
  - `textPrimary`: `#14121D`
  - `textSecondary`: `#524E66`
  - `textMuted`: `#7B7691`
- **Typography Scale:** Clean geometric sans (`Plus Jakarta Sans` / system fallback) with tabular numerals (`fontFeatures: [FontFeature.tabularFigures()]`) for track durations and EQ dB readouts.
- **Spacing & Radii:** 4dp base grid (`4, 8, 12, 16, 20, 24, 32`); radii `8` (small chips), `14` (cards/art), `20` (sheets/featured banners), `999` (pills).
- **Touch Targets & Accessibility:** Minimum `48x48dp` interactive targets, semantic labels on all icon buttons and sliders, `MediaQuery.disableAnimations` respected in all transitions.
