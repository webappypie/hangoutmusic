# Location Privacy Design

## Principles (all implemented)
1. **Optional.** Radio works with no location: first run uses the phone's region setting (no permission), and the user can pick any country.
2. **Asked only on explicit action.** `ACCESS_COARSE_LOCATION` is requested only when the user taps **Use my approximate area**. Fine and background location are never declared.
3. **One shot.** A single `getCurrentLocation` (API 30+) or a ≤6 h-old last-known fix. No listeners, no polling, no background work.
4. **On-device resolution.** Android `Geocoder` converts the fix to country / admin area / locality inside `CoarseAreaResolver.kt`. **Coordinates never cross the Flutter channel**, are never logged, stored or sent anywhere.
5. **Stored:** `{source, countryCode, countryName, region, locality, updatedAt}` in on-device preferences. Tested: no latitude/longitude keys.
6. **Visible and reversible.** Area chip on Home/Radio shows label + source ("Chosen by you", "Approximate, from this phone", "From phone region settings"); **Reset/Forget** in the sheet and in *You → Privacy*.
7. **Honest scope.** Radio Browser has no reliable city data. Sections say "On air in *Region*" only when ≥4 stations list exactly that region; otherwise "On air in *Country*" plus "Few stations list *Region*, so showing the whole country." Locality is never used to claim "nearby" stations.
8. **Denied / permanently denied / services off / no Geocoder** each produce a clear message and the manual picker; nothing breaks.

## Data flows
| Data | Leaves device? | To whom |
|---|---|---|
| Coordinates | No | — |
| Country code / region name | Yes, as search parameters | Radio Browser API (and WAPCentral when enabled) |
| Station play | Yes (click count, stream request) | Radio Browser; the station's stream host |
| Listening history, favourites, songs | No | — |

## Verified on device (Redmi 2201116SI, Android 13)
Grant path produced "Delhi, IN · Approximate, from this phone"; regional fallback text rendered on live data.
