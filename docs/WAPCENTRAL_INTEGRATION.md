# Hangout — WAPCentral Integration Handoff

## Important

The user will place an existing WAPCentral App Integration Guide in the repository root. The coding agent MUST locate and read the actual document before implementing any WAPCentral feature.

Do not invent endpoint paths, API base URLs, app IDs, authentication, headers, payloads, notification topics, ad-unit IDs, Remote Config keys, entitlement rules or Firestore collections.

## Required agent procedure

1. Search root and docs for filenames containing WAPCentral, integration, Firebase, app guide or similar.
2. Read the complete integration guide and relevant referenced files.
3. Identify the exact supported capabilities and required app registration/configuration.
4. Create `docs/WAPCENTRAL_DISCOVERY_REPORT.md` containing:
   - source file names and version/date;
   - exact integration method;
   - API base URL and endpoints as documented;
   - authentication and token lifecycle;
   - app identifier and environment model;
   - ads, promotions, notifications and remote config contracts;
   - error handling and offline behavior;
   - data collected and privacy implications;
   - unresolved questions.
5. Map each capability to a Hangout adapter.
6. Add contract tests using documented sample payloads.
7. Never log tokens, credentials, device identifiers or private user data.

## Desired Hangout capabilities (only if the existing guide supports them)

- App registration and app identity.
- Remote configuration.
- Ad network and ad placement configuration.
- Promotion campaigns.
- Notification registration and delivery.
- Premium configuration/feature flags.
- Optional aggregated analytics.

## Resilience requirements

- Local music playback must never depend on WAPCentral.
- Remote config must have safe defaults.
- Cache last-known-good config with expiry.
- On invalid config, fall back to safe local defaults.
- Ads can be remotely disabled.
- Notifications require user permission and appropriate opt-in.
- Never display a remote promotion as a system warning or mislead users.
- Do not remotely unlock paid features without verified entitlement rules.

## Firebase file handling

The user may place Firebase JSON configuration in root. Determine what the file is:
- Android `google-services.json`: client configuration; do not treat as a service-account credential.
- Firebase service-account JSON: privileged private key; never include in app, Git or public build artifact.
- Other JSON: inspect schema and classify before use.

Add sensitive credential patterns to `.gitignore`. If a secret has already been committed, advise rotation/revocation; deleting it from the latest commit is not enough.
