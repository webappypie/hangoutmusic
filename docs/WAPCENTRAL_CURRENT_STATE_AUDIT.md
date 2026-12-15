# WAPCentral — Current State Audit (Hangout perspective)

**Audited:** 30 Nov 2026 · Source: `D:\Mobile-App\WAPCentral` @ `840683f` (main) · Dashboard not modified, nothing deployed.

## Architecture (from source)
- pnpm/turbo monorepo. Services: `admin-api` (Express 5, platform gateway at `/api/platform/v1`), `ai-gateway`, `promotion-api`, `workers`. Packages: `types`, `config`, `validation` (zod), `provider-sdk`, `ui`. Dashboard: `apps/dashboard` (React/Vite).
- **App auth:** `X-App-Id` + `X-App-Key` → `requirePlatformService(service)` checks app status, app kill switch, service authorization (`allowedServices` / `enabledModules`), per-app `serviceQuotas` (rpm + daily).
- **Kill switches:** global / service / app / provider (`killSwitchService.ts`).
- **Existing platform services:** ai, image, ocr, files, promotion, ads, notifications, **weather** (WeatherAPI.com, secret in Secret Manager, memory cache, monthly quota tracker).
- **Flutter SDKs exist locally** in `sdks/` (`wap_core_sdk`, `wap_ads_sdk`, `wap_notifications_sdk`, `wap_promo_sdk`, `wap_weather_sdk`, …). Earlier Hangout docs said they were missing — they are not on pub.dev but are available as path/git dependencies.

## Hangout's registration (from the user's integration guide)
- App ID `app_1796034286191`, package `com.webappypie.hangoutmusic`; enabled services: **Ads, Notifications, Promotion**. Radio and weather are **not** enabled.

## Findings
| # | Finding | Severity | Status |
|---|---|---|---|
| 1 | Dashboard writes kill switches to `platformKillSwitches/current`; API read/wrote `platformKillSwitches/config` and **never loaded them at startup**. Dashboard kill switches therefore had no effect on the API. | High (remote disable didn't work) | **Fixed** on branch `feat/radio-catalog-provider`: shared doc, merge-persist, load on start + 30 s sync |
| 2 | `POST /kill-switch` could not set provider switches and did not persist. | Medium | **Fixed** (`providerId`, persisted) |
| 3 | No radio/station capability. | — | **Added** `radio` service |
| 4 | Weather module is single-provider (WeatherAPI.com); free-tier commercial terms not re-verified. | Medium | Open — recommend adding MET Norway as a provider |
| 5 | Kill-switch state is per-instance memory between syncs (≤30 s skew across Cloud Run instances). | Low | Documented |
| 6 | Pre-existing lint errors in `platform/routes/index.ts` (5) unrelated to this work. | Low | Not touched |

## Reuse decisions
- Reused: app auth, quotas, kill switches, Firestore wrapper, zod validation, test harness (supertest + in-memory Firestore), dashboard service/switch lists.
- Not duplicated: no new dashboard page; radio appears in existing *Application → Services* and *Platform → Switches*.
