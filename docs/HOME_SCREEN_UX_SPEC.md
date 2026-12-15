# Home Screen UX Spec (implemented)

Order is by user intent: *what's on now → what fits this moment → what's around me → mine → the world*.

| # | Block | Content & rules | Empty / error / offline |
|---|---|---|---|
| 1 | Header | Time-based greeting; **area chip** (label + "phone region" hint when inferred; opens location sheet); Audio Studio button | Chip reads "Set your area for local radio" |
| 2 | Context hero | If something is playing: artwork, LIVE badge (text + colour), status (Connecting/Reconnecting/Paused/error), title, live ICY title, play/pause/retry. Otherwise: active mode, **reason** ("Suggested because it's 9:30 pm"), "Play *Mode* radio" + "Top pick: *station*", and "*N* of your songs" if library matches; Sleep mode notes the 30-min timer | Button shows "Finding stations…" / "Radio offline" |
| 3 | Mode chips | 10 modes; **active mode first**; tapping the suggested mode again returns to "follow suggestion" | — |
| 4 | *Mode* radio | Mode tag within the user's country if ≥6 stations, else worldwide **with the reason** | Inline notice + Retry; "Radio needs a connection. Your own music still works offline." |
| 5 | On air in *Region/Country* | Region only if ≥4 exact-match stations; else country + explanation; ranked by region, language, health; "See all" → Radio tab | No area → CTA to set area; offline → cached list flagged "Offline · showing saved stations" |
| 6 | Languages on air | Languages found in local stations → Radio tab filtered by language + country | Hidden if <2 languages |
| 7 | Recently on air | On-device recents | Hidden when empty |
| 8 | Your music | 10 recent local tracks | Permission/empty/scanning states with real actions |
| 9 | Around the world | Most-voted stations globally | Hidden on error |
| 10 | Attribution | Streams from stations; directory by radio-browser.info | — |

**Never shown:** fabricated stations, events, tracks or counts. No events section (no approved provider).
**Accessibility:** semantic labels on chips/cards/hero, live region for status, ≥48 dp targets, carousel heights scale with text size (tested at 1.4× and 2.0×).
