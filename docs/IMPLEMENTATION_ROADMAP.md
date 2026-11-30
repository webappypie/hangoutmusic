# Implementation Roadmap (post-rebuild)

| Phase (prompt 08) | Status |
|---|---|
| A — Audit app + WAPCentral | Done (`WAPCENTRAL_CURRENT_STATE_AUDIT.md`, audit findings in final report) |
| B — API research & rights matrix | Done (`API_TERMS_AND_RIGHTS_MATRIX.md`) |
| C — Strategy & Home UX | Done (`PRODUCT_REPOSITIONING.md`, `HOME_SCREEN_UX_SPEC.md`) |
| D — Radio Browser + location discovery | Done, device-verified |
| E — Player reliability for radio | Done (reconnect, errors, background); HLS untested on device |
| F — Regional discovery; metadata/lyrics | Regional discovery done (languages on air); metadata/lyrics **deferred** (rights) |
| G — WAPCentral provider mgmt | Built on branch; **awaiting approval to deploy** |
| H — Modes, themes, studio, personalization | Done; Audio Studio fix needs audible verification |
| I — Nearby events | **Deferred** (no compliant provider) |
| J — QA & audit | Done for this scope (`DEVICE_TEST_REPORT.md`) |

## Next (ordered)
1. Product-owner approvals (see final report §6).
2. `WapCentralRadioSource` preferred with direct fallback once `radio` is enabled.
3. Device pass: deny paths, offline, local files + Audio Studio audible check, lock screen, Bluetooth, TalkBack, release/R8 build, a 360 dp phone.
4. MET Norway weather provider in WAPCentral → enable "Rainy Day" auto-suggestion with attribution.
5. Redesign Library/Playlists/Queue to the new visual language; Library ↔ modes integration.
6. Station takedown/moderation SOP using WAPCentral reports.
7. Large-screen (tablet/foldable) two-pane Home and Radio.
