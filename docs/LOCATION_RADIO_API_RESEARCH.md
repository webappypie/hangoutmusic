# Hangout — Location, Radio and API Research Blueprint

**Prepared:** 30 November 2026  
**Purpose:** Give Claude Code a research baseline. This is not blanket approval to integrate every listed provider. Re-check official terms before production.

## Product concept

Hangout should evolve from a generic offline player into a location-aware music and audio companion:
- Personal local music library and playback.
- Global internet radio discovery, with location/language-aware ranking.
- Regional music discovery using lawful metadata and licensed recordings.
- Weather/time/context-aware recommendations where data and commercial rights allow.
- Nearby live music events only where a suitable event provider grants commercial API access.
- Travel mode, saved places/stations and optional location-aware experiences.
- Deep personalization without requiring an account or uploading listening history.

## Strong candidate: Radio Browser

Official API docs: https://docs.radio-browser.info/  
Official API: https://api.radio-browser.info/  
FAQ: https://www.radio-browser.info/faq

What it provides:
- Station search by name, country, state, language, tag, codec and bitrate.
- Station UUIDs, stream URLs, favicon and station metadata.
- Community-maintained directory of internet radio stations.
- Documentation says API is completely free and open source, including use in non-free software.

Implementation requirements from docs:
- Discover available API servers dynamically through `all.api.radio-browser.info` DNS or documented SRV method.
- Randomize/select a server and fail over to another if unavailable.
- Use a descriptive User-Agent including app name/version.
- Use stable `stationuuid`, not old `id` fields.
- Use `countrycode`, not old `country` fields.
- Call station click counter endpoint when a user plays a station, as requested by the API documentation.
- Treat stations/streams as community data: validate stream URL, content type, redirects, codec support and availability.
- Add report-broken-station and hide/block controls.
- Never assume a station has rights to every song it broadcasts; Hangout is only a directory/player for station streams. Review provider/station terms and applicable local law.
- No guarantee of uptime; implement caching, health checks, retries, circuit breaker and server failover.
- Do not use a single hard-coded server.

### Location-aware radio logic

1. Ask permission only after the user chooses "Nearby Radio" or enables a clearly explained setting.
2. Prefer foreground/coarse location; do not track continuously.
3. Resolve country/state/city using an approved geocoding method, or use Android locale/timezone and explicit user-selected location as fallback.
4. Query Radio Browser by country code, state and language.
5. Rank by a transparent blend of:
   - exact country/state/language match;
   - user favourites and manually selected languages;
   - station health/last check;
   - stream codec/bitrate preference;
   - popularity as a weak signal, not the only signal.
6. Show location source and allow changing city manually.
7. Cache results and refresh only when meaningful location change occurs or user requests refresh.
8. If location is denied, show country/language selection and global radio.

Important: Do not label a station "nearby" unless its location metadata is sufficiently specific and trustworthy. Country-only metadata is not a city-level station location.

## Strong candidate: LRCLIB

Official docs: https://lrclib.net/docs

- No API key required for public read access.
- Supports plain and synced lyrics.
- Requires identifiable User-Agent / client identification.
- Rate limits vary by client type and may change.
- Registration can provide app identification and higher quotas.
- Lyrics copyright/redistribution rights must be assessed separately; API access does not automatically grant a blanket licence to republish lyrics.
- Use track title + artist + duration matching; show confidence and allow manual correction.
- Cache conservatively and provide "lyrics unavailable" state.

## Conditional candidate: MusicBrainz

Official docs: https://musicbrainz.org/doc/MusicBrainz_API  
Rate limit: https://musicbrainz.org/doc/MusicBrainz_API/Rate_Limiting

- Excellent music metadata: artists, recordings, releases, labels, works, genres/tags and events.
- No API key for public read access; meaningful User-Agent required.
- Maximum average one request per second per client/IP under published guidance.
- Official FAQ says free web service is for non-commercial use; commercial products should review commercial plans/contact MetaBrainz.
- Do not use for Hangout's commercial production traffic until terms are approved.
- Candidate for development prototype only with fixtures, or production after commercial agreement.

## Conditional candidate: Cover Art Archive

Official docs: https://musicbrainz.org/doc/Cover_Art_Archive/API

- Returns artwork metadata associated with MusicBrainz releases.
- Does not automatically grant unrestricted commercial image rights.
- Check image-level rights and attribution.
- Prefer embedded user artwork or properly licensed/generated artwork where unclear.
- Do not hotlink as a permanent guaranteed CDN.

## Location and geocoding: OpenStreetMap / Nominatim

Official policy: https://operations.osmfoundation.org/policies/nominatim/

- Public Nominatim is not a high-volume commercial geocoding backend.
- Maximum 1 request/second, identifying User-Agent, attribution, no autocomplete, no systematic reverse-grid queries.
- App must be switchable to another provider; proxy/cache recommended.
- Use explicit user action, cache, and low volume only if chosen after deliberate policy review.
- Consider self-hosted Nominatim/Photon or a suitable commercial provider if usage grows.
- Do not use the public API as a generic autocomplete service.

For map/POI data, investigate Overpass and self-hosting, but do not assume public endpoints provide an SLA or unlimited production capacity. OSM data is ODbL and attribution/share-alike implications must be reviewed.

## Weather/context: Open-Meteo

Official terms: https://open-meteo.com/en/terms

- Weather data can power optional contextual recommendations.
- Public free API is non-commercial only; apps with ads/subscriptions are commercial under their terms.
- Do not integrate the free public tier into the commercial Hangout build without a commercial plan or written permission.
- Evaluate paid plan, alternative licensed provider, or omit weather-based features.
- Weather is a suggestion input, never a claim about the user's mood or mental state.

## Events / concerts

Do not assume a free, unrestricted worldwide concerts API exists.
Research current official options, including:
- Ticketmaster Discovery API: https://developer.ticketmaster.com/products-and-docs/apis/discovery-api/v2/
- Bandsintown API / artist integrations: https://artists.bandsintown.com/support/api
- Songkick partner/API availability and current access terms.
- Regional ticketing providers and tourism/open-data feeds.

For each provider verify:
- commercial app eligibility;
- API key and quota;
- attribution and deep-link rules;
- allowed display/cache fields;
- country coverage;
- whether public registration is open;
- whether the API can be used for commercial promotion.
If no approved provider is available, defer Nearby Events rather than scrape websites.

## Other API research tracks Claude must investigate

- Sunrise/sunset and timezone: evaluate provider terms and offline calculation libraries.
- Public holidays: Nager.Date and government open data; check country coverage and terms.
- Local language identification: Android locale, user choice and verified station metadata.
- Artist radio / similar artists: only from providers with approved commercial terms.
- Public-domain / Creative Commons recordings: verify the exact recording licence, attribution and territory, not just composition status.
- Ambient sounds: use original recordings or libraries with commercial redistribution rights.
- Podcasts: use user-added RSS feeds or documented directories; respect publisher terms and feed metadata.
- Shazam-like audio recognition: do not assume a free commercial fingerprint API exists; evaluate licensing/cost and avoid uploading ambient recordings without consent.

## Direct app vs WAPCentral

### Direct app integration is appropriate when:
- no secret is required;
- provider explicitly permits public mobile-client access;
- usage quota is per-client and can be respected;
- data is not sensitive;
- caching is permitted;
- app can disable or switch provider remotely.

### WAPCentral backend integration is appropriate when:
- provider secret must be protected;
- shared cache/rate limiting is needed;
- multiple apps reuse the same provider;
- central monitoring, provider failover or kill switch is useful;
- the provider explicitly permits proxy/server-side access.

A proxy does not bypass licensing, commercial restrictions, rate limits or attribution requirements.

## WAPCentral architecture proposal

Do not implement until Claude has read the actual integration guide and inspected `D:\Mobile-App\WAPCentral`.

Potential service modules, only if they fit the existing architecture:
- `radio-catalog`: Radio Browser server discovery, station search, station health cache, favourites sync only if opted in.
- `location-context`: coarse location resolution, city selection and privacy-safe context.
- `music-metadata`: provider adapters and licensed metadata.
- `lyrics`: LRCLIB adapter and cache with terms review.
- `events`: approved event provider adapters.
- `context-recommendations`: rules engine combining local time, selected mode, optional weather and user preferences.
- `provider-registry`: enable/disable, credentials, quota, terms review date, cache TTL and health status.

Possible admin controls:
- Provider enable/disable.
- API base URL and credential stored server-side.
- Per-provider quota and rate limits.
- Cache TTL.
- Health and error metrics.
- Country/language filters.
- Station moderation / broken-stream reports.
- Emergency kill switch.
- Feature flags per app version/country.
- API spend / quota alerts.

Do not duplicate WAPCentral capabilities if they already exist. Reuse actual APIs and contracts.

## Privacy rules

- Location is optional.
- Explain the feature before requesting permission.
- Prefer approximate/coarse location and foreground access.
- Never continuously track location for music recommendations.
- Never upload precise coordinates unless absolutely required and explicitly disclosed.
- Prefer city/country code after local resolution.
- Allow manual city selection and clear/reset location.
- Do not send precise location or listening history to analytics.
- Location-aware radio must still work with manual country/language selection.

---

## Research outcome (30 Nov 2026)

This blueprint was verified against official pages on 30 Nov 2026. ~38 providers were assessed;
the full verdicts, quotes and sources are in `docs/API_TERMS_AND_RIGHTS_MATRIX.md`. Summary:

- **Shipped:** Radio Browser (direct, with documented DNS discovery/failover and click counting),
  Android on-device Geocoder, device locale.
- **WAPCentral module built:** `radio` catalog proxy (cache, failover, kill switch, reports).
- **Recommended next:** MET Norway weather via WAPCentral (commercial-compatible, attribution, proxy recommended).
- **Deferred for rights/cost:** LRCLIB (no lyrics licence), MusicBrainz (commercial plan), Ticketmaster
  (revenue clause), TheAudioDB (paid), Jamendo, Podcast Index, GeoNames, Wikidata/Wikipedia.
- **Rejected:** Open-Meteo free tier, public Nominatim, Deezer, iTunes previews, Songkick free, Freesound
  (case-by-case), BigDataCloud (would send coordinates), Cover Art Archive (image rights unstated), Spotify/YouTube.
