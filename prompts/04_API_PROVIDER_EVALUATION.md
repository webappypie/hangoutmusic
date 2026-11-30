# Prompt 04 — Evaluate a Free API or External Data Provider

Evaluate the requested API as a commercial Android app integration.

Verify from official sources:
- API purpose and permitted use;
- commercial-use terms;
- copyright and content rights;
- attribution;
- rate limits and quotas;
- authentication and secret handling;
- caching/storage restrictions;
- user data/privacy;
- SLA, reliability and deprecation risk;
- whether app-direct or WAPCentral proxy is appropriate.

Score product value, legal risk, technical risk, operating cost and maintenance burden. Recommend APPROVE, APPROVE WITH CONDITIONS, or REJECT.

If approved, define a provider adapter, typed models, timeouts, retry/backoff, cache expiry, offline behavior, observability and kill switch. Never embed private keys in the APK. Never use a proxy to bypass provider restrictions.
