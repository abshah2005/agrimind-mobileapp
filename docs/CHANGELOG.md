# Changelog

## 0.1.0 (unreleased)

- Project foundation: Flutter 3.47.5, Android-only, Kotlin DSL Gradle, release signing from CI secrets,
  backups disabled, cleartext HTTP in debug builds only.
- `local` and `prod` environments via `--dart-define-from-file`.
- CI: format, analyze, test, versioned prod + local APKs, a GitHub pre-release for every build,
  full releases for `v*` tags.
- Core: config, error model, Dio client with bearer token and backend error mapping, secure session
  storage, connectivity banner, Pakistan-time dates, validators.
- Design system from the AgriMind UI tokens (light and dark), Geist bundled, shared widget library.
- Auth: splash, sign in, forced and voluntary password change, session restore and expiry.
- Tab shell (Home, Irrigation, Pump, Prices, More) with the More screen; other tabs are placeholders.
- Fields: list, remembered selection, field pill and switcher sheet (M-Sheet).
- Home (M-Home): to-do list from irrigation advice, selling window and sensor state; soil moisture,
  rain, temperature and humidity tiles; 24 h soil moisture chart with the 25% trigger; crop price;
  season quota. Each card loads and fails on its own; pull to refresh; live data refreshes every 30 s.
- Data layers for irrigation advice and weather, price forecasts and the season quota.
- CI: the prod APK targets ARM phones only (smaller download).
- Irrigation (M-Irrigation): today's decision with litres for the field and the backend's reason;
  Skip today (this phone, until midnight, shared with Home) and Start irrigation; moisture and sensor
  tiles; soil moisture history for 1 h / 24 h / 7 days with the trigger line and pump-start marks;
  what-if slider (asks the backend on release); 7-day forecast; policy comparison.
- Shared segmented control; the moisture chart moved to the fields feature for reuse.
