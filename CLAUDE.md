# Claude Code — Hangout Project Instructions

Read `AGENTS.md` first. It is the highest-priority repository-specific engineering contract.

Then read:
- `docs/MASTER_PRD.md`
- `docs/ARCHITECTURE.md`
- `docs/UI_UX_SYSTEM.md`
- `docs/SECURITY_PRIVACY_COMPLIANCE.md`
- `docs/QA_RELEASE_GATES.md`
- the relevant phase in `docs/ROADMAP.md`
- the applicable prompt under `prompts/`

Operate autonomously within the authority granted by `AGENTS.md`. Do not ask the user to micromanage UI decisions. Research, implement, inspect, improve and verify.

Before modifying WAPCentral integration, locate and read the actual user-provided integration guide. Before Firebase use, identify which file is client configuration and which is a service-account/private credential. Never expose or commit secrets.

Do not begin coding until Phase 0 repository, old-app and policy audit has been completed or explicitly marked blocked.
