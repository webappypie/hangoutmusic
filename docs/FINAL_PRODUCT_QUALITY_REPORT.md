# Hangout — Final Product Quality Report (Location-Aware Rebuild)

**Date:** 30 Nov 2026 · **App branch:** `feat/location-aware-rebuild` · **WAPCentral branch:** `feat/radio-catalog-provider` (`6a8d000`)
**Overall:** `DONE_VERIFIED` for live radio, location context, Home/Radio/You redesign, background playback on one physical device · `DONE_AUTOMATED` for failover/cache/ranking/reconnect/privacy logic · `BLOCKED` for store release (unchanged blockers + new approvals below).

## 1. What changed
**Repositioning:** Hangout is now "Music That Moves With You" — your own music offline + real internet radio from your area + time-aware listening modes. See `PRODUCT_REPOSITIONING.md`.

**Implemented (app)**
| Area | Status |
|---|---|
| Radio Browser client: DNS/reverse discovery, failover, circuit breaker, UA, click counting | DONE_VERIFIED |
| On-device catalog cache with live/cached/stale-offline states | DONE_AUTOMATED |
| Transparent ranking + duplicate collapse | DONE_VERIFIED |
| Coarse opt-in location, on-device geocoding, phone-region fallback, manual picker, reset | DONE_VERIFIED (grant), DONE_AUTOMATED (deny) |
| Regional honesty rule (region only with ≥4 exact stations) | DONE_VERIFIED |
| 10 listening modes, time-based suggestion with reason | DONE_AUTOMATED + device |
| Live streams in Media3 session: HLS, redirects, ICY titles, background, notification | DONE_VERIFIED (non-HLS) |
| Reconnect with backoff (2/5/10 s), failure memory, retry | DONE_AUTOMATED |
| Data-use notice + data saver | DONE_VERIFIED |
| Home, Radio tab, radio player, You screen, 4 palettes × dark/light, dark launch | DONE_VERIFIED (dark), goldens (light) |
| Real sleep timer | DONE_AUTOMATED |
| Audio Studio attached to real audio session; 10→N band mapping; persists across sessions | IMPLEMENTED_UNVERIFIED (audibly) |

**Defects in the previous build that were fixed** (found during audit — the old report called these done):
fixture tracks shown as the user's library; fake playback ticker ignoring native events; Audio Studio never attached to playback; "Buy Premium" granted premium with no billing; onboarding claimed permission without requesting it; "Grant Access"/"Retry" buttons that only flipped UI state; QA toggles in production Settings; two no-op toggles; missing `INTERNET` permission in the release manifest; fixture-based Discover catalogue.

**WAPCentral:** new `radio` platform service + fixed dashboard→API kill-switch sync (was non-functional). See `WAPCENTRAL_PROVIDER_ARCHITECTURE.md`.

## 2. Verification
| Check | Result |
|---|---|
| `flutter analyze` | 0 issues |
| `flutter test` | **67/67** (radio core 23, state 23, screens 10 incl. 1.4×/2.0× text, goldens 8, services 3) |
| `flutter build apk --debug` | Built |
| Device | 15 scenarios PASS — `DEVICE_TEST_REPORT.md` |
| WAPCentral admin-api | 224/224 (18 new); validation 41/41; dashboard `tsc` clean |
| Secret scan (staged) | No new secrets. Note: `app/android/app/google-services.json` (committed earlier) contains the Firebase Android API key — client config by design; **restrict it** to package + SHA-1 in Google Cloud Console |

## 3. Self-critique & improvements made during QA
1. Duplicate station listings → normalized-name collapse.
2. Active mode chip off-screen → active mode first.
3. Vague "Play radio" CTA → "Play *Mode* radio" + "Top pick".
4. Unexplained "Worldwide" → "Worldwide · few *Mode* stations in *Country*".
5. Carousels clipped at large text → text-scale-aware heights (tested 2.0×).
6. Radio header overflow at 2.0× text → flexible area button.
7. Data-use sheet overflow (9/16 cap) → scroll-controlled sheets.
8. Sheets under bottom nav → root navigator.
9. Redundant region in subtitles; nameless country row; "1 stations".
10. White launch flash → brand-dark launch/window background.

## 4. Known limitations / risks
- Radio Browser has no SLA; during testing only one API server (`de1`) was live. Mitigated by cache + stale-serve + WAPCentral proxy (when deployed).
- Station streams are third-party: some will fail, some are unencrypted (cleartext permitted for streams only; API hosts pinned to https).
- Station logos are displayed as directory listings; a takedown path exists (Hide; WAPCentral reports) but no formal process document yet.
- `kotlin.incremental=false` added to work around a Windows cross-drive Kotlin cache bug (slower builds).
- Legacy screens (Library/Playlists/Queue/Lyrics/Audio Studio) were not redesigned beyond fixes; Lyrics still renders only embedded/fixture data and must stay local-only.
- Market review is hypothesis-level (not store-data-backed).

## 5. Costs
No paid services added. Radio Browser is free. WAPCentral radio runs on existing infrastructure (only if deployed).

## 6. Decisions needing the product owner
1. **Merge & deploy** WAPCentral `feat/radio-catalog-provider`, then enable *Radio Catalog* for Hangout in the dashboard (production change).
2. **Weather context:** approve adding MET Norway via WAPCentral (free, commercial-compatible, attribution) — or enable the existing WeatherAPI.com service after verifying its free-tier commercial terms.
3. **Lyrics / metadata:** commercial plan with MetaBrainz? lyrics licensing route? Until then these stay off.
4. **Events:** pursue a Ticketmaster agreement (revenue clause) or keep deferred.
5. Existing release blockers unchanged: Play Console standing, Billing product ID, release signing.
