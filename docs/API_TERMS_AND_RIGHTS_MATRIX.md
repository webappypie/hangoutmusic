# Hangout — API Terms & Rights Matrix

**Reviewed:** 30 Nov 2026 (official pages fetched that day; see "Source" column).
**Business model assumed:** commercial — ads + one-time Premium. Several providers explicitly define ad-supported apps as commercial.
**Not legal advice.** Verdicts are engineering decisions based on published terms; items marked *Verify* need a human/legal read before production.

## Decision key
- **INTEGRATED** — in the app now.
- **WAPCENTRAL** — server-side module built (not deployed).
- **DEFER** — blocked by terms, cost, or missing rights; provider abstraction ready where useful.
- **REJECT** — terms prohibit our use.

## Matrix

| Provider | Feature | Official docs | Free tier | Commercial use (as published) | Auth | Rate limit | Attribution | Cache | Direct / WAPCentral | Risk | Decision |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **Radio Browser** | Internet-radio station directory | docs.radio-browser.info, api.radio-browser.info | Yes | "You may use it in free and non free software." | None | None published; click counted once/IP/station/day; vote once/IP/10 min | Not required (we credit it anyway) | No rule published | **Direct** (clicks must come from user IP) + **WAPCentral** proxy for shared cache/kill switch | Community data, no SLA; currently 1 live server (de1); streams are third-party | **INTEGRATED** + **WAPCENTRAL** |
| **Station streams** (via directory) | Audio | Each station | — | Hangout is a directory/player of the station's own public stream; never records, re-hosts or modifies | — | — | Station name/logo shown as directory listing | Not cached | Direct | Station-level licensing is the station's responsibility; Hangout must honour takedown requests (Hide + WAPCentral report) | **INTEGRATED** |
| **Android Geocoder** (on-device) | Coarse area → country/region | developer.android.com/reference/android/location/Geocoder | Platform | Platform API | None | None stated | None stated | Our result saved locally only | On device | Backend varies by OEM; may be absent (`isPresent()` handled) | **INTEGRATED** |
| **Device locale** | Country fallback | Platform | — | Platform | None | — | — | — | On device | Locale ≠ location (labelled "phone region") | **INTEGRATED** |
| **MET Norway Locationforecast** | Weather context | api.met.no/doc/TermsOfService, /doc/License | Yes | No commercial restriction in ToS; NLOD 2.0 / CC BY 4.0 | None (identifying UA mandatory; Android default UAs banned) | 20 req/s total per app; ≤4-decimal coords; honour `Expires`; no identical calls <30 min/3 h | "Based on data from MET Norway" required | Required (Expires/If-Modified-Since) | **WAPCentral** (ToS: mobile apps "should not contact the API directly" — use a proxy) | Low; global coverage, Nordic-focused detail | **DEFER** — best candidate for Rainy-Day/weather context; add as a second WAPCentral weather provider |
| **WAPCentral Weather (WeatherAPI.com)** | Weather | WAPCentral `/weather/*` (existing) | Free tier 100k/mo per WAPCentral config | *Verify* WeatherAPI.com free-tier commercial terms (not re-checked this session) | WAPCentral app key | Per-app quota in WAPCentral | Required ("Powered by WeatherAPI.com") | 30 min / 6 h server cache | WAPCentral (exists) | Enabling for Hangout is a production dashboard change | **DEFER** (needs approval + terms check) |
| **Open-Meteo** | Weather | open-meteo.com/en/terms | Non-commercial only | Free tier non-commercial; "apps that ... display advertisements" are commercial | None / paid key | 10k/day free | CC BY 4.0 | — | — | Paid plan required | **REJECT (free)** / paid option |
| **Nominatim (public OSM)** | Geocoding | operations.osmfoundation.org/policies/nominatim | Yes | Usable but not for app-scale traffic; periodic app requests "strongly discouraged" | None | 1 req/s absolute max | ODbL attribution | Must cache | Only via self-host | Can be withdrawn | **REJECT (public)**; self-host later if needed |
| **GeoNames** | Place search/gazetteer | geonames.org/export/web-services.html | 10k credits/day | "commercial usage is allowed" | Username | 1k/h, 10k/day per app | CC BY credit | Not stated | WAPCentral (username is a credential) | Low | **DEFER** — candidate for city search in the manual picker |
| **BigDataCloud client reverse-geocode** | Coords → city | bigdatacloud.com/free-api/... | Yes | Client-side only; commercial status not explicit; Fair Use Policy not read | None | Not stated | Not stated | Not stated | Direct only | Would send coordinates to a third party | **REJECT** (on-device Geocoder avoids sending coords) |
| **Photon (komoot public)** | Geocoding | photon.komoot.io | Yes | No commercial statement; "extensive usage will be throttled" | None | Unpublished | (OSM) | — | — | Unclear terms | **REJECT** |
| **sunrise-sunset.org** | Sun times | sunrise-sunset.org/api | Yes | Allowed with attribution (no explicit commercial clause) | None | "Reasonable"; 429 | Visible link required | Immutable per date | — | Unneeded: can compute offline | **NOT NEEDED** (offline NOAA algorithm if ever required) |
| **US NWS** | Weather (US only) | weather.gov/documentation/services-web-api | Yes | "free to use for any purpose" | UA required | Unpublished | — | Cache-friendly | WAPCentral | US-only | **DEFER** (regional add-on) |
| **OpenWeatherMap free** | Weather | openweathermap.org/price | 1M/month | *Unverified* — T&C PDF returned 404 | Key | 60/min | — | — | — | Unknown | **DEFER** |
| **Nager.Date / Nager.Holidays** | Public holidays | nagerholidays.com/legal/termsofservice | Yes | "For commercial purposes we require active sponsorship." | None | "No limits" | — | — | — | Sponsorship cost | **DEFER** |
| **WorldTimeAPI** | Time zones | worldtimeapi.org | — | Page unreachable (ECONNRESET) | — | — | — | — | — | Unreliable | **REJECT** (device time zone is authoritative) |
| **LRCLIB** | Lyrics | lrclib.net/docs | Yes | No commercial restriction stated; **no lyrics licence stated** | None (optional app id) | ~45–180/min | Not stated | Not stated | Direct (no secret) | Lyrics are copyrighted works; API access ≠ licence | **DEFER** — keep local LRC/embedded only; existing Lyrics screen must not fetch remote lyrics until rights are cleared |
| **MusicBrainz API** | Metadata | musicbrainz.org/doc/MusicBrainz_API | Non-commercial | "Non-commercial use of this web service is free" — commercial needs a supporter plan | None (UA mandatory) | 1 req/s | Core data CC0; supplementary CC BY-NC-SA | Don't poll | WAPCentral (shared cache, 1 rps) | Plan cost | **DEFER** — needs MetaBrainz commercial plan (e.g. "Bronze") |
| **Cover Art Archive** | Album art | musicbrainz.org/doc/Cover_Art_Archive/API | Yes | Image licence not stated | None | None | Not stated | — | — | Image rights unclear | **REJECT** (embedded art + original procedural art) |
| **ListenBrainz** | Listening stats | listenbrainz.readthedocs.io | Yes | Commercial terms not stated | User token | 1 req/s | — | — | — | Would upload history | **REJECT** (privacy model: history stays on device) |
| **Last.fm** | Metadata/scrobble | last.fm/api/tos | — | ToS page returned HTTP 402 — unverifiable | — | — | — | — | — | Unknown | **DEFER** |
| **Deezer API** | Catalogue | developers.deezer.com/termsofuse | Approval | "shall not receive... any revenue"; "private, personal and non-commercial" | Credentials | — | — | "No local copy" | — | Prohibited | **REJECT** |
| **Apple iTunes Search** | Metadata/previews | performance-partners.apple.com/search-api | Yes | Promo content only, "not for entertainment purposes" | None | ~20/min | "provided courtesy of iTunes" + badge | Search caching OK; previews stream-only | — | Use mismatch | **REJECT** |
| **TheAudioDB** | Artist data/art | theaudiodb.com/docs_terms_of_use.php | Key `123` | "You cannot publish apps to an appstore unless you are a paid subscriber." | Key | 30/min free | "must mention us" | Allowed via official endpoints | WAPCentral (key) | $8/month | **DEFER** (paid) |
| **Discogs** | Metadata | discogs.com/developers | — | Pages returned 403 — unverifiable | — | — | — | — | — | Unknown | **DEFER** |
| **Wikidata** | Artist facts | wikidata.org/wiki/Wikidata:Data_access | Yes | CC0 | None (UA policy) | 429 back-off | Not required (requested) | Allowed | WAPCentral (cache) | Low; data quality varies | **DEFER** — good candidate for artist/genre facts |
| **Wikipedia/Wikimedia** | Artist bios | mediawiki.org/wiki/Wikimedia_APIs | Yes | Text CC BY-SA; Enterprise for high-volume commercial | None (UA) | Rate-limits page not read | CC BY-SA attribution + share-alike | — | WAPCentral | Share-alike obligations on displayed text | **DEFER** |
| **Ticketmaster Discovery** | Nearby events | developer.ticketmaster.com | 5k/day | Terms prohibit using the API to "derive revenues" | API key in URL | 5/s, 5k/day | Image attribution; 24 h removal | "reasonable periods" | WAPCentral | Conflicts with ad-supported app | **DEFER** — needs written permission/affiliate agreement |
| **Songkick** | Events | songkick.com/developer | Closed | "non-commercial and informational use only"; not approving hobby keys | Key (no sharing) | "reasonable" | Logo + link | ≤24 h | — | Paid partnership | **REJECT (free)** |
| **Bandsintown** | Artist events | help.artists.bandsintown.com | — | Artist-keyed; commercial terms not stated | app_id | — | RSVP button | — | — | No location search | **DEFER** |
| **SeatGeek** | Events | developer.seatgeek.com | — | Page is JS-only; unverified | — | — | — | — | — | Unknown | **DEFER** |
| **Podcast Index** | Podcast directory | podcastindex-org.github.io/docs-api | — | Docs JS-only, API 403 — unverified | Key + secret | — | — | — | WAPCentral (secret) | Unknown | **DEFER**; user-added RSS is the safe path |
| **Jamendo** | CC music catalogue | developer.jamendo.com/v3.0 | 35k req/mo non-commercial | Commercial via licensing.jamendo.com | Client id | 35k/mo | — | — | WAPCentral | Licence cost | **DEFER** |
| **Freesound** | Ambient sounds | freesound.org/help/tos_api | 2k/day | "commercial use ... negotiated case by case"; per-sound CC licences | Token (no sharing) | 60/min, 2k/day | Per sound | Limited copies | WAPCentral | Licensing per sound | **REJECT** for now; use original/generated ambience |
| **Openverse** | CC audio | docs.openverse.org | — | Licence filter not verified | OAuth | Unpublished | Per item | — | — | Unverified | **DEFER** |
| **Internet Archive** | Audio | archive.org/developers | — | No blanket licence; per-item | — | — | Per item | — | — | Per-recording verification needed | **DEFER** |
| **Free Music Archive** | Music | freemusicarchive.org | — | No public API found; commercial via paid tier | — | — | — | — | — | — | **REJECT** |
| **AudD / ACRCloud** | Song recognition | audd.io, acrcloud.com/terms | Trial | Free tier evaluation only / customer-facing needs order | Token | Plan quotas | Possibly required | — | WAPCentral only | Cost + uploads ambient audio | **REJECT** (cost, privacy) |
| **Spotify / YouTube** | — | developer.spotify.com/policy; YouTube API policies | — | No streaming/extraction (AGENTS.md §8) | — | — | — | — | — | Prohibited | **REJECT** |

## What this means for the product
1. **Radio is the only external content source shipped**, and it is the one with a clear "free and non-free software" grant.
2. **Location never leaves the device as coordinates.** The on-device Geocoder replaces every third-party geocoder.
3. **Weather context is deferred.** MET Norway is the recommended provider (no commercial restriction, attribution, proxy recommended) and fits WAPCentral's existing weather module as a second provider. "Rainy Day" ships as a user-chosen mode only.
4. **No lyrics, artwork or metadata APIs** until rights/plans are approved; the existing lyrics screen must remain local-only.
5. **Nearby events are deferred**: every surveyed provider restricts ad-supported commercial use or requires a partnership.
