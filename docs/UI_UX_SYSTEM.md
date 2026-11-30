# Hangout — UI/UX Design System and Premium Quality Bar

## 1. Design direction

Create a distinctive, modern music product — not a generic admin dashboard or stock Material app.

Personality:
- Immersive, expressive, calm, confident.
- Music artwork is the visual hero.
- Deep dark theme with carefully controlled accent colour; light theme must be equally polished.
- Strong typography and clear hierarchy.
- Subtle motion, tactile interactions and purposeful transitions.
- No excessive gradients, glassmorphism, glow, cards or decorative clutter.

AI must research current premium music-player UX patterns, then create an original Hangout visual language. Do not copy another app screen pixel-for-pixel.

## 2. Core navigation

Suggested primary destinations:
- Home
- Library
- Discover
- Playlists
- Settings

Persistent mini-player above navigation when a track is loaded. Full player is a dedicated immersive screen. Validate navigation density and one-handed ergonomics; do not force five destinations if research/testing supports a better structure.

## 3. Core screens

1. Onboarding and permission rationale.
2. Home / listening dashboard.
3. All songs.
4. Albums.
5. Artists.
6. Folders.
7. Genres.
8. Search and filters.
9. Playlist details and editor.
10. Full now-playing screen.
11. Queue.
12. Lyrics.
13. Audio Studio / equalizer.
14. Discover home and artist/track details.
15. Connect service shortcuts.
16. Premium offer and purchase status.
17. Settings and privacy.
18. Scan progress, empty, error, offline and permission-recovery states.

## 4. Home screen requirements

- Prioritize Continue Listening / current playback.
- Show recently added and recently played where data exists.
- Quick access to library categories.
- Smart mixes only when there is enough real data.
- Avoid fake statistics or empty carousel shells.
- Provide useful first-run guidance when library is empty.
- Ad placement must not interrupt listening or dominate first viewport.

## 5. Player screen requirements

- Large, high-quality artwork with graceful fallback.
- Track title and artist readable at a glance.
- Accessible seek bar with elapsed/remaining time.
- Clear play/pause, next, previous, shuffle, repeat.
- Queue, lyrics, favourite and audio controls discoverable.
- Gesture controls only when discoverable and non-conflicting.
- Avoid tiny icon buttons.
- Keep artwork and playback controls stable during state changes.
- Handle missing artwork and long metadata beautifully.

## 6. Design tokens

Create tokens for:
- Colour roles (surface, elevated surface, primary, secondary, text, muted, success, warning, error).
- Typography scale.
- Spacing scale.
- Corner radii.
- Elevation.
- Icon sizes.
- Motion durations/curves.
- Minimum touch target.
- Artwork aspect ratios and crop rules.

Do not scatter hardcoded colours and spacing through widgets.

## 7. Accessibility

- Semantic labels for all controls.
- Screen reader order and announcements for playback state.
- Dynamic text sizing.
- High contrast in both themes.
- Minimum 48dp touch targets where practical.
- Reduced-motion support.
- Do not convey status using colour alone.
- Keyboard and switch access for core flows.

## 8. UX resilience

Every feature must include:
- Loading state.
- Empty state.
- Error state with recovery action.
- Offline state where relevant.
- Permission denied/revoked state.
- Unsupported device capability state.
- Long text and missing artwork handling.

## 9. AI visual QA

For each significant screen:
1. Generate screenshot at small, medium and large phone dimensions.
2. Review dark and light theme.
3. Review large font setting.
4. Check overflow, clipping, contrast, alignment and safe areas.
5. Check touch target sizes.
6. Compare visual hierarchy against the design system.
7. Fix issues before marking screen complete.

Do not ask the user to identify obvious defects. The agent owns this review.
