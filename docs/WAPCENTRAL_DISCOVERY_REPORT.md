# Hangout — WAPCentral Discovery Report

**Source Document:** `WAPCentral_Hangout_Music_Integration_Guide.md` (identical copies in root and `docs/integrations/`)  
**Guide Version:** `2.0 • WAPCentral 1.0`  
**Generated Date:** `30 Nov 2026`  
**Status:** Verified against user-provided guide; no endpoints or payloads invented.

---

## 1. Application Identity & Environment Model

| Field | Documented Value |
|---|---|
| **Application Name** | `Hangout Music` |
| **WAPCentral App ID** | `app_1796034286191` |
| **Android Package ID** | `com.webappypie.hangoutmusic` |
| **iOS Bundle ID** | `com.webappypie.hangoutmusic.ios` |
| **Firebase Project ID** | `hangout-music-516310` |
| **Firebase Android App ID** | `1:167291987016:android:6bbd9e5a5a48c0526d247d` |
| **Firebase iOS App ID** | `1:167291987016:ios:40db72aed97b64896d247d` |
| **FCM Sender ID** | `167291987016` |
| **Enabled WAP Services** | `Ads`, `Notifications`, `Promotion` |
| **Ads Status** | `Enabled (Testing)` |
| **Service Status** | `Active (Online)` |
| **Notifications Status** | `Enabled (FCM required)` |

---

## 2. Base URL & Authentication

- **Production Base URL:** `https://wapcentral.webappypie.com/api/platform/v1`
- **Transport:** TLS 1.3 / HTTPS
- **Authentication Headers:**
  - `X-App-Id: app_1796034286191`
  - `X-App-Key: <redacted; provided in local guide; inject via --dart-define=WAP_APP_KEY>`
- **Security Rules:**
  - Never commit `X-App-Key` to Git or print it in production logs (redact headers in HTTP interceptors).
  - Never bundle FCM server keys, service-account JSON, or third-party AI keys in the APK.

---

## 3. Documented Endpoints & Permissions

| Service | Method | Route | Status for Hangout Music |
|---|---|---|---|
| **Health** | `GET` | `/api/platform/v1/health` | Public (Available) |
| **Service Control** | `GET` | `/api/platform/v1/apps/app_1796034286191/service-status` | Active (Public / Authenticated) |
| **Ads Config** | `GET` | `/api/platform/v1/ads/config` | Enabled |
| **Custom Ads Track** | `POST` | `/api/platform/v1/ads/custom/track` | Enabled |
| **Device Register (FCM)** | `POST` | `/api/platform/v1/notifications/devices/register` | Enabled |
| **Notification Feed** | `GET` | `/api/platform/v1/notifications` | Enabled |
| **AI / Image / OCR / Files** | `POST` | `/api/platform/v1/{ai,image,ocr,files}/*` | **Not enabled (403 Forbidden)** |

> **Gap / Unresolved Contract Detail:** The guide names endpoints for `/ads/config`, `/ads/custom/track`, `/notifications/devices/register`, and `/notifications`, and provides a complete JSON schema + Dart reference implementation for `/service-status`, but does **not** include sample request/response JSON schemas for the Ads or Notifications endpoints (presumably encapsulated inside `wap_ads_sdk`, `wap_notifications_sdk`, `wap_promo_sdk`).

---

## 4. SDK Dependency Gap

The guide lists 4 Flutter SDK packages:
- `wap_core_sdk`
- `wap_ads_sdk`
- `wap_notifications_sdk`
- `wap_promo_sdk`

**Verification result:** None of these 4 packages exist on `pub.dev`.
- **Action needed from user:** Provide the private Git URL / local path for `wap_*_sdk` packages, OR confirm we should implement direct HTTP clients for the documented endpoints (and request sample JSON schemas for `/ads/config`, `/ads/custom/track`, `/notifications/devices/register`, and `/notifications`).

---

## 5. Ads & Monetization Contract

- **Demand Sources:** Google AdMob (Direct GMA, `google_mobile_ads: ^5.2.0`, Android `play-services-ads:23.6.0`) + WebAppyPie Promotions (`custom_inhouse` house fallback).
- **Testing Mode:** Active. Official Google AdMob test App ID (`ca-app-pub-3940256099942544~3347511713`) and sample unit IDs are documented. Production Ad Unit IDs are currently `Not configured`.
- **Manifest Requirement:** `com.google.android.gms.ads.APPLICATION_ID` meta-data in `AndroidManifest.xml`.
- **Rule:** Do not bundle AppLovin MAX or Unity LevelPlay alongside AdMob unless enabled in WAPCentral; never hardcode production Ad Unit IDs (fetch dynamically from `/api/platform/v1/ads/config`); collapse ad containers gracefully on zero fill.

---

## 6. Remote Service Control Contract

- **Endpoint:** `GET /api/platform/v1/apps/app_1796034286191/service-status`
- **Documented Response Schema:**
  ```json
  {
    "success": true,
    "appId": "app_1796034286191",
    "service": "service_control",
    "data": {
      "enabled": true,
      "title": "Service Notice",
      "message": "We are currently performing scheduled maintenance. Please check back shortly.",
      "buttonText": "Learn More",
      "destinationUrl": "https://webappypie.com",
      "updatedAt": "2026-11-30T10:25:25.129Z"
    }
  }
  ```
- **Offline / Error Resilience:** Must **fail-open** (`enabled: true`) on timeout, DNS/network failure, HTTP 5xx, or invalid JSON so offline users are never locked out of local music playback. Re-check on cold start and app foreground resume.

---

## 7. Notifications Contract

- **FCM:** Required (`google-services.json` for `hangout-music-516310`).
- **Flow:** Obtain FCM token via `firebase_messaging` -> register device via `POST /api/platform/v1/notifications/devices/register` -> fetch feed via `GET /api/platform/v1/notifications`.
- **Privacy / Play Policy:** Request `POST_NOTIFICATIONS` (Android 13+) only with clear user rationale; never block local playback if notification permission is denied.

---

## 8. Hangout Adapter Mapping

| Capability | Hangout Interface | Resilience Fallback |
|---|---|---|
| Service Control | `RemoteServiceControlGateway` | Fail-open (`enabled: true`) on network/parse error |
| Ads Config & House Promo | `AdsConfigGateway` | Disabled / collapsed ad slot on offline or error |
| Notifications | `NotificationGateway` | Local-only operation if FCM/permission unavailable |
| Premium Entitlement | **Not in WAPCentral** (owned by Google Play Billing) | Local cached Play Billing verification |
