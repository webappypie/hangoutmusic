# Hangout — Delivery Roadmap

## Phase 0 — Discovery, compliance and repository audit
- Inspect repository and old Hangout source if available.
- Locate old package ID, signing history and Play enforcement notice.
- Confirm developer account status and compliant path.
- Inspect WAPCentral integration guide and Firebase JSON.
- Audit installed SDKs and current official docs.
- Create architecture decision records and risk register.
- No production feature coding until blockers are understood.

Exit: repository audit, policy report, WAPCentral discovery report, technology decision and scope approved.

## Phase 1 — Foundation and design system
- Create Flutter app structure and native Android module.
- Configure linting, formatting, CI, environments and secret protection.
- Build tokens, typography, navigation, theme and reusable components.
- Create clickable prototype with real navigation and representative states.

Exit: stable shell, design review screenshots, CI green.

## Phase 2 — Media access and indexing
- Permission rationale and permission flows.
- MediaStore bridge.
- Incremental index and local DB.
- Library lists, search, sorting and folder exclusion.
- Empty/error/revoked states.

Exit: large-library tests and device verification.

## Phase 3 — Native playback
- Media3 service and MediaSession.
- Queue, transport controls, audio focus and notifications.
- Background, lock-screen, Bluetooth and recovery.
- Flutter bridge.

Exit: playback matrix passes on target devices.

## Phase 4 — Library completion
- Albums, artists, playlists, favorites, history.
- Search and filters.
- Smart rescan, missing-file recovery.
- Metadata and duplicate tools where supported.

Exit: library acceptance suite passes.

## Phase 5 — Audio Studio
- Capability detection.
- Equalizer, presets, supported effects and visualizer.
- Device compatibility testing.

Exit: no false capability claims; supported-device matrix.

## Phase 6 — Smart features
- Smart playlists and listening insights.
- On-device classification only if validated.
- Performance/privacy evaluation.

Exit: useful with no cloud dependency.

## Phase 7 — Monetization and WAPCentral
- Play Billing lifetime product.
- Entitlement verification and restore.
- Ads with safe placements and remote disable.
- Promotions and notification integration only per actual WAPCentral contract.

Exit: release-mode purchase/ads tests and WAPCentral outage resilience.

## Phase 8 — Discover pilot
- Rights-cleared catalogue.
- Artist/track pages and search.
- Rights metadata and takedown workflow.

Exit: documented rights for every playable track.

## Phase 9 — Connect and Android Auto
- External service links and approved APIs.
- MediaSession browsing and Android Auto if eligible.
- Policy review for each provider.

Exit: official API terms and device tests pass.

## Phase 10 — Production hardening and launch
- Full regression, security, privacy, performance and Play review.
- Store listing assets that accurately represent shipped features.
- Staged rollout and crash monitoring.
- Rollback plan.

Exit: signed production AAB and evidence pack.
