# Phase plan

One phase at a time; each ends with `flutter analyze` and `flutter test` clean and a CI build.
Screens come from the design canvas (mobile artboards M-*, light and dark).

| # | Phase | Screens (design) | Backend | Status |
|---|---|---|---|---|
| 0 | Foundation: project, Android config, envs, CI with versioned APK releases, docs | none | none | ✅ |
| 1 | Core + auth: config, errors, Dio, secure session, design tokens, UI library, router, tab shell | Splash, Sign in, change password, More (profile, theme, sign out) | `/auth/login`, `/auth/me`, `/auth/password` | ✅ |
| 2 | Fields + Home: field list and switcher sheet, selected field, "Your farm today" | M-Home, M-Sheet | `/fields`, `/fields/{id}/sensor-data`, `/sensor-history`, `/weather`, `/irrigation-advice`, `/predict-price`, `/quota/{address}` | ✅ |
| 3 | Irrigation: advice, soil moisture chart, rain, what-if | M-Irrigation | `/fields/{id}/irrigation-advice`, `/sensor-history`, `/weather` | next |
| 4 | Pump + fertilizer: status, start/stop with confirmation, auto mode, fertilizer advice | M-Pump, M-Fert | `/fields/{id}/pump/*`, `/fertilizer-advice` | |
| 5 | Prices: crop prices, 7-day forecast, best day to sell | M-Prices | `/crops`, `/price-history`, `/predict-price` | |
| 6 | My field + My quota | M-Field, M-Quota | `/fields/{id}` (PATCH), `/quota/{address}`, `/seasons/current`, `/activity` | |
| 7 | Notifications: permission rationale, FCM, in-app banner, inbox, settings | M-Perm, M-Push, M-InApp, M-Notifs, M-NSettings | FCM + alerts API (backend backlog A5) | |
| 8 | Assistant chat | (More → Assistant) | `/chat`, `/chat/stream`, `/assistant/actions/*` | |
| 9 | Hardening: offline read cache, Urdu strings, accessibility pass, release signing | all | | |
