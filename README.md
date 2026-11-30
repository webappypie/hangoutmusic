# HANGOUT — Development Kit

**Product:** Hangout  
**Positioning:** Your Music. Your World.  
**Product type:** Android-first hybrid music utility and discovery platform  
**Architecture:** Flutter UI + native Kotlin Android playback service + local-first data

## Start here

1. Copy the contents of this kit into the root of your Hangout repository.
2. Add your existing WAPCentral integration document to `docs/integrations/` (or keep it in root; the AI must find and read it).
3. Add Firebase configuration files locally. **Never commit service-account JSON, private keys, signing keys, or secrets.**
4. Open the repository in Claude Code, Antigravity, or another coding agent.
5. Read `AGENTS.md` and `CLAUDE.md` / `GEMINI.md`.
6. Run the bootstrap prompt in `prompts/00_BOOTSTRAP_AND_RESEARCH.md`.
7. Do not allow implementation to skip Phase 0 audit and compliance checks.

## Non-negotiable product rules

- The local music player must work offline, without login, backend, or cloud.
- Never upload or copy users' local audio files to any server.
- Do not scrape YouTube, extract audio, bypass ads, or enable background YouTube playback through unofficial methods.
- Do not stream Spotify content through Hangout or build a commercial Spotify streaming integration. Use only permitted metadata/authorization/deep-link capabilities after policy review.
- Do not ship fake, hardcoded, placeholder, or simulated functionality as complete.
- No UI-only feature claims. Every control must work, be disabled with a clear reason, or be removed.
- No unlicensed lyrics, album artwork, recordings, samples, or artist content.
- Use free/open APIs only after verifying current terms, attribution, rate limits, commercial use and data rights.
- Never expose API secrets or Firebase service-account credentials in the mobile app or Git.
- AI must test on actual Android devices/emulators where possible and clearly disclose tests not run.

## Repository files

- `AGENTS.md`: autonomous engineering contract for coding agents.
- `CLAUDE.md`, `GEMINI.md`: agent entry points.
- `docs/MASTER_PRD.md`: product requirements.
- `docs/ARCHITECTURE.md`: technical architecture.
- `docs/UI_UX_SYSTEM.md`: premium design system and UX quality bar.
- `docs/API_AND_DATA_SOURCES.md`: API research and safe integration rules.
- `docs/WAPCENTRAL_INTEGRATION.md`: WAPCentral integration handoff.
- `docs/SECURITY_PRIVACY_COMPLIANCE.md`: privacy, security, Play policy and rights.
- `docs/QA_RELEASE_GATES.md`: verification requirements.
- `docs/ROADMAP.md`: phased delivery plan.
- `docs/DECISIONS_AND_OPEN_ITEMS.md`: decisions and unresolved items.
- `prompts/`: executable agent prompts.
- `config/.env.example`: safe configuration template.

## First command

Tell your coding agent:

> Read `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, and every file under `docs/` and `prompts/` relevant to Phase 0. Do not start feature coding yet. Execute `prompts/00_BOOTSTRAP_AND_RESEARCH.md`. Inspect the repository, locate the WAPCentral guide and Firebase config, protect all secrets, research current official documentation, and produce the Phase 0 audit and decision log. Ask me only for genuinely blocking information. Do not invent the old app's package ID, removal reason, API credentials, or WAPCentral contracts.

## Technology version policy

Do not blindly pin versions from this kit. At project bootstrap, inspect installed SDKs and verify the latest compatible stable versions from official sources. As of 30 November 2026, Flutter 3.50.1 / Dart 3.14.0 and AndroidX Media3 1.11.1 are listed as current stable versions in the sources researched for this kit. Confirm compatibility and exact current releases again before adopting them.
