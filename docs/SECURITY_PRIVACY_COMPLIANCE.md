# Hangout — Security, Privacy, Copyright and Play Compliance

## 1. Old app enforcement is a launch blocker

Before republishing, recover the original 2022 Google Play notice and determine:
- app removed vs app suspended vs developer account enforcement;
- policy category and exact issue;
- whether developer account is currently in good standing;
- whether appeal/reinstatement is possible;
- whether old app package and signing identity must be retained.

Never create a new developer account or package as a way to evade an enforcement action. Do not guess the removal reason.

## 2. Permissions

Request only permissions required by implemented user-facing functionality. Prefer Android MediaStore and scoped media access. Explain why access is needed before prompting. Handle denied, partial, revoked and no-media states.

Do not request broad storage access unless a documented feature genuinely requires it and Play policy permits it.

## 3. Data safety

Default data handling:
- No audio uploads.
- No cloud backup by default.
- No mandatory account.
- No raw file paths or song names in analytics.
- Local listening history remains local by default.
- Provide a clear privacy policy and accurate Play Data safety declarations.
- Document SDK data collection, ads, analytics and crash reporting.

## 4. Secrets

Never commit or package:
- Firebase service-account JSON;
- private API keys;
- OAuth client secrets;
- signing keystore;
- signing passwords;
- production tokens.

Use `.env` only for local development where appropriate, and keep it ignored. Mobile app values are not secret merely because they are in an env file compiled into an APK.

## 5. Copyright and catalogue rights

For every online track, maintain evidence for:
- sound recording owner/master rights;
- composition/publishing rights as applicable;
- artist/performer permissions;
- territories;
- streaming/download permissions;
- monetization/ad permissions;
- attribution;
- license start/end;
- takedown contact and process.

A public-domain composition does not automatically make a particular recording public domain. A free API does not grant rights to reproduce content returned by it.

## 6. Third-party platform policies

YouTube API:
- no audio extraction/separation;
- no unauthorized offline downloads;
- no background playback;
- preserve official player and functionality.

Spotify:
- no Spotify audio playback through Hangout;
- no commercial streaming integration without explicit authorization;
- use API only for permitted use cases after policy review.

## 7. Advertising and purchases

- No ad overlays on playback controls.
- No forced ads on app launch that block access to local music.
- Clearly distinguish ads from app content.
- Use Google Play Billing for digital purchases.
- Lifetime purchase must be non-consumable/one-time and restorable.
- Handle pending, cancelled, refunded and revoked purchases.
- Do not rely solely on a local boolean to grant premium.
- Ensure ads are removed after entitlement is verified.

## 8. Incident response

Document how to:
- disable a provider or ad placement remotely;
- rotate exposed keys;
- remove disputed catalogue content;
- respond to rights-holder complaints;
- correct Data safety and privacy disclosures;
- roll back a faulty release.
