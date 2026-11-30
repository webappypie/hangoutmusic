# WAPCentral Provider Architecture & Integration Report

**Branch:** `D:\Mobile-App\WAPCentral` → `feat/radio-catalog-provider` @ `6a8d000` (not merged, not deployed).
**Tests:** admin-api 224/224 (18 new), validation 41/41, dashboard `tsc` clean.

## New `radio` platform service
| Endpoint | Auth | Purpose |
|---|---|---|
| `GET /api/platform/v1/radio/stations/search?name&countryCode&state&language&tag&order&limit&offset` | App key + `radio` service | Normalized stations, cache metadata, attribution |
| `GET /api/platform/v1/radio/countries` | App key + `radio` | Countries with station counts |
| `POST /api/platform/v1/radio/stations/:uuid/report` `{reason, appVersion}` | App key + `radio` | Broken/offensive station moderation reports (no user identifiers) |
| `GET /api/platform/v1/radio/status` | Admin JWT | Server health, circuit state, cache/upstream/report counters, terms review date |

### Provider behaviour (`platformRadioService.ts`)
- **Discovery per official docs:** DNS A/AAAA of `all.api.radio-browser.info` + reverse lookups → host names; never hard-coded; rediscovery hourly.
- **Failover:** randomized server order; every request walks the pool; per-server circuit breaker (3 failures → open 120 s; success closes).
- **Cache:** canonical query key; 6 h search / 24 h countries; bounded (2,000 entries); **stale-while-error** up to 7 days.
- **Controls:** provider kill switch `radio-browser`, service kill switch `radio`, per-app `serviceQuotas.radio` (rpm/day), app kill switch.
- **Not proxied:** station click counting (`/json/url/{uuid}`) — the provider counts one click per *end-user IP* per day, so proxying would corrupt their data. The app calls it directly.
- **Validation:** strict zod schema (ISO country codes, bounded limits/offsets, whitelisted `order`, character filtering).

### Kill-switch fix (affects every service)
Dashboard and API now share `platformKillSwitches/current`; API loads on start and every 30 s (`startKillSwitchSync`). Provider switches can be set via `POST /kill-switch {providerId}`.

## Hangout ↔ WAPCentral
- App uses `RadioCatalogSource`: `DirectRadioBrowserSource` (default, shipped) and a WAPCentral shape parser (`RadioStation.fromWapCentral`) ready for a `WapCentralRadioSource` once the service is deployed and authorized.
- Existing `WapCentralClient` (service-status, fail-open) unchanged.

## Activation checklist (needs product-owner approval — production changes)
1. Review & merge `feat/radio-catalog-provider`; deploy admin-api (existing `scripts/deploy-admin-api.*`).
2. In the dashboard, enable **Radio Catalog** for Hangout and set `serviceQuotas.radio` (suggest 120 rpm, 20k/day).
3. Ship app build with `WapCentralRadioSource` preferred, direct fallback.
4. Optional: add **MET Norway** as a second weather provider (ToS recommends a proxy; requires identifying UA + attribution).

## Future provider modules (designed, not built)
| Module | Provider | Blocker |
|---|---|---|
| weather (2nd provider) | MET Norway | Approval to deploy |
| metadata | MusicBrainz | Commercial plan |
| facts | Wikidata (CC0) | Product priority |
| events | Ticketmaster | Written permission (revenue clause) |
| podcasts | Podcast Index | Terms unverified |
