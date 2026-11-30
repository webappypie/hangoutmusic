# Hangout — Visual Reference Screens and Design Direction

These reference boards are visual inspiration for the product, not final pixel-perfect specifications and not proof that every depicted feature is implemented.

## Reference boards
- `design_references/a_high_resolution_composite_ui_mockup_two_side.png`
- `design_references/a_clean_mockup_collage_of_a_music_app_ui_in_a_dark.png`

## Screens represented
1. Home / listening dashboard
2. Library / albums
3. Full-screen Now Playing
4. Queue / Playing Next
5. Playlists
6. Discover
7. Audio Studio / Equalizer
8. Settings / Premium

## Required additional screens for the implementation design system
The AI design agent must create and review complete designs for:
- First launch / onboarding
- Permission rationale and permission denied
- Empty library / scanning progress / scan complete
- All Songs / Artists / Albums / Folders / Genres
- Search results / filters / sorting
- Playlist create, edit and detail
- Queue empty state and reorder interactions
- Lyrics unavailable / available
- Sleep timer
- Audio effects and unsupported-device state
- Premium offer, purchase pending, success, restore and failure
- Discover offline / empty / track detail / artist detail
- Connect services / external app unavailable
- Settings subpages: playback, library, appearance, privacy, notifications, about
- WAPCentral promotions and notification consent where supported

## Visual direction
- Dark-first AMOLED-friendly experience with a restrained violet accent.
- Light theme must be designed as a first-class theme, not a colour inversion.
- Artwork should provide colour and emotion; UI chrome stays calm.
- Consistent type scale, spacing, radii, icon weights and motion.
- Use realistic, licensed or generated placeholder artwork during development; do not ship copyrighted artwork without permission.
- Do not copy another commercial app's exact layout or assets.
- Avoid excessive gradients, neon glow, glass panels, tiny labels and card overload.
- Keep mini-player and primary playback actions consistent across screens.
- Maintain at least 48dp touch targets and readable contrast.
- Respect system text scaling, TalkBack and reduced-motion preferences.

## AI design execution instructions
1. Treat these boards as a starting direction, not a ceiling.
2. Inspect current top-tier music and audio utility apps for interaction patterns, then create an original Hangout design language.
3. Produce screen specs and reusable Flutter components before implementing many screens.
4. Create screenshot previews for small, medium and large Android phones.
5. Inspect dark and light themes, large text, empty/error/loading/offline states.
6. Perform an independent visual critique and fix all P0/P1 defects.
7. Never leave screens as static mockups: connect them to real app state and real functionality.
8. If an element shown in a reference is not in the approved scope or cannot be implemented legally/reliably, redesign it honestly rather than creating a fake control.
