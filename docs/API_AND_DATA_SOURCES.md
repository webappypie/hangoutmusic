# Hangout — API and Data Source Strategy

**Policy:** Free does not mean unrestricted, commercial-use permitted, stable, or rights-cleared. Every provider requires a documented terms, rate-limit, attribution, caching and commercial-use review before production integration.

## 1. API strategy

Prefer this order:
1. On-device metadata and embedded user-owned tags/artwork.
2. Open data sources with verified commercial rights and appropriate attribution.
3. WAPCentral backend proxy for keys, caching, quota controls and provider abstraction, if its actual contract supports this.
4. Direct app integration only when the provider explicitly permits public client use and no secret is involved.

Do not put private keys in the APK. Do not route third-party APIs through WAPCentral merely to bypass a provider's terms or rate limits.

## 2. Candidate providers to evaluate

### LRCLIB — lyrics candidate
- Documentation: https://lrclib.net/docs
- API key: documentation says no key is required for public read access; optional registration can increase limits.
- Client identification: send app name/version and project/contact URL in User-Agent or documented alternative.
- Rate limiting: stricter limits apply to unregistered clients; honour 429 and Retry-After.
- Candidate use: fetch plain/synced lyrics by track title, artist, album and duration.
- Risks: verify lyrics copyright/redistribution and app-store commercial use suitability; do not assume API availability grants all rights. Cache only according to current terms. Do not publish or modify records without a separate review.
- Fallback: no lyrics found, user-provided local LRC, or hide lyrics entry.

### MusicBrainz — metadata candidate
- Documentation: https://musicbrainz.org/doc/MusicBrainz_API
- No API key generally required for public lookup.
- Must use a meaningful User-Agent.
- Documented public API rate guidance: no more than one request per second per client; re-check current rules.
- MusicBrainz states non-commercial API use is free and directs commercial users to commercial plans/contact. Hangout is intended to be commercial, so obtain confirmation/plan before production use.
- Candidate use: identify artist/release metadata, not music streaming.
- Cache carefully and provide required attribution where applicable.

### Cover Art Archive — artwork candidate
- Documentation: https://musicbrainz.org/doc/Cover_Art_Archive/API
- Artwork lookup is tied to MusicBrainz release identifiers.
- Verify image rights, attribution, caching and commercial reuse before showing images in a commercial app.
- Prefer embedded artwork or artist-authorized assets when rights are unclear.

### ListenBrainz — optional research candidate
- Documentation: https://listenbrainz.org/
- Evaluate only if user-authorized account integration or opt-in listening history is a real product requirement.
- Do not upload listening history by default.
- Review API terms, privacy, OAuth and commercial suitability before use.

## 3. Not approved as a Hangout playback source

### YouTube / YouTube Music
- Do not extract or separate audio from videos.
- Do not download content for offline playback outside permitted YouTube experiences.
- Do not enable background playback via YouTube API.
- Do not modify or obscure official player functionality.
- Use official links or compliant embedded player experiences only where policy allows.
- Official policies: https://developers.google.com/youtube/terms/developer-policies and https://developers.google.com/youtube/terms/developer-policies-guide

### Spotify
- Do not build a commercial streaming integration or play Spotify audio inside Hangout.
- Spotify API is not a general free music-streaming API. Some Web API functions require Premium and are subject to restrictions.
- Review current developer policy and terms before any integration.
- Official policy: https://developer.spotify.com/policy
- API docs: https://developer.spotify.com/documentation/web-api

## 4. Provider adapter contract

Implement a provider interface only when a real approved use case exists:
- providerId
- capability declaration
- termsReviewedAt
- commercialUseApproved
- attributionRequirement
- rateLimitPolicy
- fetch/search method
- cachePolicy
- error mapping
- kill switch / remote disable

Never hardcode a provider as available if policy or credentials are not confirmed.

## 5. WAPCentral routing decision

Use WAPCentral when:
- a private API credential must remain server-side;
- shared caching reduces upstream calls and is allowed;
- a unified provider endpoint is already supported;
- centralized rate limiting and observability are useful.

Call provider directly from app only when:
- provider explicitly allows public client calls;
- no secret is required;
- usage and commercial terms permit it;
- privacy and quota risk are acceptable.

For lyrics or metadata, start with a provider abstraction and conservative caching. Keep local playback independent.
