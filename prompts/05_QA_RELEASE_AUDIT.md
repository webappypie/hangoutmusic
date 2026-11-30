# Prompt 05 — Independent QA and Release Readiness Audit

Act as an independent QA lead. Do not trust previous completion claims.

Inspect every feature against PRD and acceptance criteria. Search for:
- TODO, FIXME, stub, mock, fake, hardcoded sample content;
- buttons with no action;
- screens disconnected from real data;
- error states that silently fail;
- permissions not handled;
- lifecycle and background playback defects;
- unhandled async errors;
- purchase entitlement weaknesses;
- leaked secrets or excessive logs;
- unlicensed assets or online content;
- performance and memory risks.

Run all applicable tests and builds. Install and test on emulator/device if available. Validate release signing without exposing secrets. Verify WAPCentral outage fallback and local playback independence.

Produce a severity-ranked report with file references, reproduction steps, evidence and fix recommendations. Fix P0 issues and safe P1 issues. Do not call the app release-ready while any P0 remains.
