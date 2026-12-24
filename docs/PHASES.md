# Phase plan

One phase at a time; each ends with `flutter analyze` and `flutter test` clean and a CI build.
Screens come from the design canvas (mobile artboards M-*, light and dark).

| # | Phase | Screens (design) | Backend | Status |
|---|---|---|---|---|
| 0 | Foundation: project, Android config, envs, CI with versioned APK releases, docs | none | none | ✅ |
| 1 | Core + auth: config, errors, Dio, secure session, design tokens, UI library, router, tab shell | Splash, Sign in, change password, More (profile, theme, sign out) | `/auth/login`, `/auth/me`, `/auth/password` | ✅ |
| 2 | Fields + Home: field list and switcher sheet, selected field, "Your farm today" | M-Home, M-Sheet | `/fields`, `/fields/{id}/sensor-data`, `/sensor-history`, `/weather`, `/irrigation-advice`, `/predict-price`, `/quota/{address}` | ✅ |
| 3 | Irrigation: today's decision, skip today, moisture + sensor tiles, 1H/24H/7D history with watered marks, what-if, 7-day forecast, policy comparison | M-Irrigation | `/fields/{id}/irrigation-advice` (+ `soil_moisture` what-if), `/sensor-history`, `/events`, `/weather`, `/model-results` | ✅ |
| 4 | Pump + fertilizer: status, start/stop with confirmation, auto mode, fertilizer advice | M-Pump, M-Fert | `/fields/{id}/pump`, `/pump/start`, `/pump/stop`, `/pump/mode`, `/pump/evaluate`, `/fields/{id}/events`, `/fertilizer-advice` | ✅ |
| 5 | Prices: crop prices, 7-day forecast, best day to sell | M-Prices | `/crops`, `/predict-price`, `/price-history`, `/model-results`, `/price-data/status` | ✅ |
| 6 | My field + My quota | M-Field, M-Quota | `GET/PATCH/DELETE /fields/{id}`, `/crops`, `/quota/{address}`, `/activity`, `/fields/{id}/events` | ✅ |
| 7 | Assistant chat | (More → Assistant; no artboard, built from the design system and the web dashboard's assistant) | `/chat/stream` (SSE), `/chat/conversations`, `/chat/replies/{id}/feedback`, `/assistant/actions/*` | ✅ |
| 8 | Hardening: offline read cache, Urdu strings, accessibility pass, release signing | all | | next |
| 9 | Notifications (last: the backend notification engine is not built yet; the design is ready) | M-Perm, M-Push, M-InApp, M-Notifs, M-NSettings | `/notifications/*`, `/push-devices`, FCM (backend ADR-0021, ADR-0022) | done (mobile notes 0003, 0004) |
