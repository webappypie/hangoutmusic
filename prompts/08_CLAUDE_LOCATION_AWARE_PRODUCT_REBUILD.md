# Claude Code Master Mission — Rebuild Hangout as a Location-Aware Music & Audio Companion

You have explicit permission from the product owner to inspect and coordinate work across BOTH local projects:

- Hangout app project: identify its actual path from the currently opened workspace / user-provided repository.
- WAPCentral project: `D:\Mobile-App\WAPCentral`
- WAPCentral production dashboard: `https://wapcentral.webappypie.com/`

Do not assume the website's visible capabilities equal backend API contracts. Inspect source code, routes, controllers, services, database schema, Firebase configuration, deployment docs and the user's WAPCentral App Integration Guide.

## Core product correction

The current Hangout implementation is considered too generic and insufficiently differentiated. Do not merely polish the existing basic offline player.

Reposition it as:

**HANGOUT — Music That Moves With You.**
A location-aware music and audio companion combining:
1. Premium local music player.
2. Global and location-aware internet radio.
3. Regional music discovery.
4. Optional local events/concert discovery where a compliant provider exists.
5. Context-aware listening recommendations using time, user-selected modes and optionally approved environmental data.
6. Audio Studio and deep personalization.
7. WAPCentral-powered provider orchestration and remote configuration where appropriate.

The product must remain useful when location is denied, network is unavailable, or WAPCentral is down.

## Your autonomy

Do not ask the user to choose every API or screen. You are expected to research the internet broadly, inspect official provider docs, compare candidates, evaluate legal/commercial terms and propose/implement the best safe options.

Do not assume every "free API" permits commercial apps with ads. Verify each provider's:
- commercial use permission;
- licence and data rights;
- rate limits and quotas;
- authentication and secret requirements;
- attribution;
- caching and redistribution rules;
- availability/SLA and deprecation risks;
- country coverage and data quality.

Use official primary documentation. Record the access date and source URL for each finding. Search beyond the APIs already listed in `docs/LOCATION_RADIO_API_RESEARCH.md`. Aim to identify 15–25 relevant candidates across radio, metadata, lyrics, events, geolocation, time, weather, public data, podcasts, ambient audio and licensed independent music. Do not integrate APIs just to hit a number.

## Mandatory repository discovery

1. Inspect current Hangout repository and preserve user changes.
2. Inspect `D:\Mobile-App\WAPCentral` fully.
3. Locate and read the supplied WAPCentral app integration guide and all referenced docs.
4. Inspect live dashboard only as supplementary context; source code and documented API contracts are authoritative.
5. Map current WAPCentral modules, routes, auth, app registration, remote config, ads, promotions, notifications, Firebase and secrets.
6. Identify what can be reused and what is missing.
7. Never invent endpoints, payloads, credentials, app IDs, Firestore paths or authentication rules.
8. Classify Firebase JSON files. Service account JSON is private and server-only; never copy into the app or commit it.
9. Do not print secrets into reports, logs or chat.

## API research priorities

### A. Internet radio — top priority
Use Radio Browser as a leading candidate:
- https://api.radio-browser.info/
- https://docs.radio-browser.info/
- https://www.radio-browser.info/faq

Implement robust server discovery/failover as official docs prescribe. Use `stationuuid`, `countrycode`, descriptive User-Agent and station click-count API. Search by country, state, language, tag and name. Validate station streams, codecs, redirects, SSL, content type, broken status and playback. Provide favourites, recently played, search, language filters and report-broken controls.

Important: this is INTERNET RADIO, not an FM hardware tuner. Do not claim local terrestrial FM receiver functionality unless a device exposes supported FM hardware and Android APIs. Online radio can be offered through internet streams. Explain data use and support background playback with proper MediaSession.

### B. Location-aware experience
- Request location only after user enables nearby radio or location-based discovery.
- Prefer coarse/foreground permission; no continuous tracking.
- Use city/country code and user-selected location.
- Use Android locale/timezone as fallback.
- Provide manual location picker.
- Query country/state/language radio station data.
- Never label country-level data as nearby city radio.
- Refresh only on meaningful location change or user action.
- Provide a clear location indicator, edit and reset action.

### C. Contextual listening
Design useful modes:
- Morning
- Focus / Work
- Workout
- Relax
- Night Drive
- Travel
- Sleep
- Local Radio
- Rainy Day (only if approved weather source or user-selected mode)
- Party

Do not pretend AI knows a user's mood. Recommendations must be transparent and user-controllable. Local time and user-selected preferences can work offline.

### D. Music data
Evaluate LRCLIB, MusicBrainz, Cover Art Archive, ListenBrainz and alternatives. Respect the restrictions documented in `docs/LOCATION_RADIO_API_RESEARCH.md`. MusicBrainz public API is non-commercial per its official FAQ; do not use in production commercial traffic without commercial approval. LRCLIB access does not itself grant a blanket copyright licence to republish lyrics.

### E. Nearby events
Investigate official Ticketmaster Discovery, Bandsintown, Songkick and regional provider access. Verify public registration and commercial terms. If access is restricted or rights unclear, defer the feature. Never scrape event sites.

### F. Weather and geodata
Open-Meteo free public API is non-commercial only according to its terms; ads make Hangout commercial. Do not use free tier for production without a suitable commercial plan/permission. Public Nominatim has strict 1 req/sec, no autocomplete and caching/attribution requirements. Consider manual location selection, Android location plus country-code resolution, self-hosting or a commercial provider. Never assume donated public servers are production infrastructure.

## Direct vs WAPCentral integration

For each candidate, make an explicit architecture decision:
- Direct app: no secret, permitted public client use, low quota and clear client-side policy.
- WAPCentral: secrets, shared caching, provider failover, rate limits, quota monitoring, remote kill switch or cross-app reuse.
- Self-host: open-source service/data with suitable licence and realistic operations budget.
- Reject/defer: commercial use prohibited, terms unclear, no rights, unreliable or no genuine user value.

A proxy must never be used to bypass provider terms or commercial restrictions.

## WAPCentral work

Propose and implement reusable provider modules only after inspecting current architecture. Potential modules include:
- Radio catalog aggregation and cache.
- Provider registry and remote kill switch.
- Location context (coarse city/country, no unnecessary precise coordinate retention).
- Lyrics and metadata adapters.
- Events adapter if approved.
- Context recommendation configuration.
- Admin provider settings, quotas, health, error metrics and cache TTL.

Reuse existing WAPCentral admin patterns and auth. Do not build duplicate dashboards. Add provider-specific enable/disable, rate-limit and fallback controls. Keep secrets server-side. Do not deploy to production or change production data without approval.

## Premium home screen redesign

Do not keep the old generic music-player home screen. Research and design a location-aware dashboard with:
- Dynamic greeting and selected/approximate location chip.
- "Radio Near You" / regional station carousel.
- Continue Listening from local library.
- Local language/region discovery.
- Contextual listening modes.
- Recently played radio and tracks.
- Nearby events only if verified API integration exists.
- Global discovery.
- Compact mini-player and clear navigation.

Do not make the screen noisy. Prioritize the current user intent and real available data. Empty/error/offline states must remain polished. Never fabricate local stations, events or tracks.

Create complete dark and light themes, multiple user-selectable visual themes/modes, premium customization, large-screen layouts, accessibility and motion design. Use original artwork or properly licensed/generated assets.

## Required deliverables before major implementation

Create/update:
- `docs/PRODUCT_REPOSITIONING.md`
- `docs/MARKET_AND_COMPETITOR_REVIEW.md`
- `docs/LOCATION_RADIO_API_RESEARCH.md`
- `docs/API_TERMS_AND_RIGHTS_MATRIX.md`
- `docs/WAPCENTRAL_CURRENT_STATE_AUDIT.md`
- `docs/WAPCENTRAL_PROVIDER_ARCHITECTURE.md`
- `docs/LOCATION_PRIVACY_DESIGN.md`
- `docs/HOME_SCREEN_UX_SPEC.md`
- `docs/IMPLEMENTATION_ROADMAP.md`
- `docs/DECISIONS_AND_OPEN_ITEMS.md`

For every API create a row:
Provider | Feature | Official docs | Free tier | Commercial use | Auth | Rate limit | Attribution | Cache | Direct/WAPCentral | Risk | Decision.

## Execution order

Phase A: Audit current app and WAPCentral; do not code integrations before reading contracts.
Phase B: Market research and API/rights matrix.
Phase C: New product strategy and home-screen UX.
Phase D: Radio Browser integration and location-aware station discovery (after terms and architecture check).
Phase E: Player reliability and internet radio playback.
Phase F: Regional discovery and metadata/lyrics only where approved.
Phase G: WAPCentral provider management, cache, rate limits and remote kill switches.
Phase H: Contextual modes, themes, audio studio and personalization.
Phase I: Nearby events only if an approved provider is available.
Phase J: full QA, device tests, privacy/security and market-quality audit.

Continue sequentially without asking the user for routine approvals. If a provider needs payment, contract, sensitive permission or legal approval, defer that provider and continue independent work.

## Quality expectations

- The result must be meaningfully more useful than a generic local music player.
- Every station must be real and stream-tested; never seed fake station entries.
- Location denial must not break app functionality.
- Internet radio must have buffering, reconnect, retry, timeout, stream error and data-usage handling.
- Do not let radio playback break local playback.
- Add station favourites, search, country/language filters, recent stations and playback history.
- Build tests for API failover, broken streams, offline mode, denied location and location changes.
- Test on actual Android devices and report untested items honestly.
- No dead controls, fake events, mock APIs in production, or placeholder screens.
- No unapproved production deployment or recurring cost.

At the end produce a final product-quality report with implementation evidence, test matrix, market differentiation, provider rights, WAPCentral integration status, costs and release blockers.
