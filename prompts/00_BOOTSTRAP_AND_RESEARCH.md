# Prompt 00 — Bootstrap, Repository Audit and Research

Read `AGENTS.md` and all relevant project docs before acting.

Your task is Phase 0 only. Do not start implementing app features.

1. Inspect the complete repository tree, Git status, current code, existing builds and tests.
2. Find all files relating to old Hangout app, WAPCentral, Firebase, app IDs, package names, signing, Play Console and integration guides.
3. Read the complete WAPCentral guide and produce `docs/WAPCENTRAL_DISCOVERY_REPORT.md` with exact documented contracts. Never invent missing endpoints or credentials.
4. Classify every Firebase JSON file. Determine whether it is client config or privileged service-account material. Protect secrets and update `.gitignore`. Do not print secret values.
5. Search for original package ID, source code, old Play Store listing and removal notice. Do not infer enforcement status.
6. Audit Flutter, Dart, Android SDK, JDK, Gradle, AGP, Kotlin, NDK and device/emulator setup. Verify compatible stable versions from official documentation.
7. Research official Media3, MediaStore, Android permission, foreground playback, MediaSession, Play Billing and Google Play policy documentation.
8. Review candidate APIs in `docs/API_AND_DATA_SOURCES.md`; confirm current terms, commercial use, attribution, rate limits and caching. Flag anything requiring written approval.
9. Create:
   - `docs/PHASE_0_AUDIT.md`
   - `docs/WAPCENTRAL_DISCOVERY_REPORT.md`
   - `docs/TECHNOLOGY_BASELINE.md`
   - `docs/RISK_REGISTER.md`
   - `docs/DECISIONS_AND_OPEN_ITEMS.md` updates
10. Identify blockers that require the user. Ask only concise questions that block safe progress.

Output a clear GO / CONDITIONAL GO / NO-GO recommendation for development. Do not claim Play eligibility until the old enforcement notice and account status are known.
