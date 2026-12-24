# Changelog

## 0.2.1: the deployed backend

- Prod builds call the Render API, `https://agrimind-abdullah-api.onrender.com` (backend branch
  `test-deployment`, `render.yaml`). The local debug APK still calls `http://10.0.2.2:8000`.
- The free Render API sleeps after 15 idle minutes (`SERVER_MAY_SLEEP`): prod timeouts allow a
  one-minute cold start, the sign-in screen wakes the server as it opens, and a slow sign-in says
  "Waking the server up …".

## 0.2.0: backend catch-up, mobile notes 0001 to 0006

Backend `refactor/backend-architecture` at e5d61e8. Notes from the backend's `mobile-changes/`.

- **Note 0001, sessions with refresh tokens (breaking on the backend):** sign-in asks for a
  `mobile` session and names the phone (`device_info_plus`). The rotating refresh token is in
  secure storage; the 15-minute access token is in memory and renewed one refresh at a time,
  before it expires or after `401 ACCESS_TOKEN_EXPIRED` (the request is retried once).
  `SESSION_EXPIRED` or a refused refresh signs out; no answer while refreshing does not.
  Sign-out calls `POST /auth/logout`. A password change stores the new session. Builds from
  before refresh tokens sign in once more. New: More → Signed-in devices (sign out one or all
  others).
- **Note 0002, background worker:** `503 WORKER_UNAVAILABLE` on a pump start is shown calmly
  ("Pump abhi start nahi ho sakta" with the backend's Roman Urdu message), not as a server
  outage. The Pump screen polls `GET /system/status`; while the worker is stopped it shows
  "Automatic irrigation is paused" and disables Start (Stop keeps working). Home shows the
  reading's own time as "Updated 5 min ago".
- **Note 0003, notifications inbox and language:** `UserOut.preferred_language` (default Roman
  Urdu) is parsed and stored with the user. New `features/notifications/`: a bell with the unread
  count on Home (polled every 30 s and on app resume), the inbox (design M-Notifs: All / Unread,
  Today / Earlier, older pages by cursor, mark all read; Urdu script right to left), and
  notification settings (M-NSettings: language via `PATCH /auth/me`, which refetches the inbox,
  and per-kind switches with locked kinds shown on). A tap marks the notice read and opens its
  screen (field, pump, quota, prices or account), selecting the field or crop first.
- **Note 0004, phone push (FCM):** Firebase project `my-first-app-ff04c` via
  `android/app/google-services.json` and the Google services Gradle plugin 4.4.2. Channels
  `agrimind_alerts` (high) and `agrimind_updates`; monochrome status-bar icon. After the first
  sign-in, "Know when your field needs you" (M-Perm) comes before Android's own prompt. The FCM token
  is registered with `POST /push-devices` (with the app version) after sign-in, on refresh and on
  every launch, and deleted on sign-out. Taps open the right screen and mark the notice read;
  notices while the app is open show as an in-app banner (M-InApp). Settings gain "On this phone"
  switches, quiet hours (Off, 10 pm to 6 am, 9 pm to 7 am, 11 pm to 5 am) and "Send test
  notification". Without Google Play services push is off and the inbox still works.
- **Note 0005, data ownership:** fields carry `owner_username` / `owner_name`. The wallet is not the
  user's identity: the app identifies the farmer by username and reads the current
  `farmer_address` from `GET /auth/me` on every launch, so quota follows a wallet change.
  `Wallet.same` compares addresses case-insensitively (EIP-55 from the server).
- **Note 0006, API conventions:** every request (both clients) sends `X-App-Platform: android`
  and `X-App-Version` (`version+build` from `package_info_plus`). `426 APP_UPDATE_REQUIRED` becomes
  `UpdateRequiredException` and replaces the whole app with "Update AgriMind" (Urdu message, link
  from `details.update_url`). Pump start and stop send an `Idempotency-Key` (`uuid` v4, one per
  press) and retry once with the same key after a timeout or a dropped connection, so a start that
  happened is not repeated. `429 RATE_LIMITED` reads "Please wait …" from `Retry-After`; sign-in
  lockouts keep the backend message; `413` is a generic message. The inbox already pages by
  `next_cursor`; the other lists fit in one page within the new limits.
- **Note 0002 follow-up:** an assistant proposal that fails with `WORKER_UNAVAILABLE` reads "Pump
  abhi start nahi ho sakta …" as a warning, not an error.
- Version 0.2.0: the build the backend's `APP_MIN_VERSION_ANDROID` can require.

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
- Pump (M-Pump): pump, sensor and mode card; Manual / Automatic (turning automation on is confirmed);
  the active run with progress and time left; ledger records still pending; latest check with
  Check now; pump history in plain words (start, stop with duration and litres, ledger state, mode
  changes, blocks). Sticky Stop / Start pump bar; both actions are confirmed in a sheet. The backend
  decides every start (soil, weather, quota) and the app explains a refusal instead of hiding it.
- "Start irrigation" on Home and Irrigation opens the same start confirmation, then the Pump tab.
- Fertilizer (M-Fert, a tab of the Pump screen): nutrients per acre, next dose, fertilizer quota
  left, dose schedule for the whole field with dates from the sowing day, season total and source.
- Field events are shared: pump history and the irrigation chart's watered marks use one request.
- Screens with a sticky action bar show snackbars above the bar instead of over it.
- Prices (M-Prices): crop picker sheet (defaults to the selected field's crop, marks crops on your
  fields); when to sell with today's price, the advice, a withheld reason and the storage-loss
  assumption; forecast and likely-range tiles; price history for 3M / 1Y / 3Y with the forecast as a
  dashed line and its 80% range as a band; "How reliable is this?" backtest of every method against
  "price stays the same"; "Updated today, 15:16" from the backend's last market sync.
- Home's price links open Prices on the field's crop.
- Shared PickerPill for the field and crop selectors.
- My field (M-Field, More → My field): name, crop (sheet), sowing date (date picker, with the crop
  day), size; village or town, "Use my location" (location permission asked only on tap) and
  latitude/longitude checked to be inside Pakistan; sensor id, online state, last reading and
  reconnect help; remove field with confirmation. Only changed values are sent; a sticky bar offers
  Discard / Save, and leaving with unsaved changes asks first. Advice, forecast and fertilizer follow
  the new details.
- My quota (M-Quota, More → My quota and Home's quota card): water and fertilizer left, "about N more
  waterings at your average", check an amount (fits or over, what is left, mm on the field and
  pumping time), chain records with filter, show all and a link to the block explorer.
- More: a Farm section with My field and My quota.
- New plugins: geolocator (location), url_launcher (block explorer links).
- Assistant (More → Assistant, full screen): ask in Roman Urdu, Urdu or English; the reply streams in
  as it is written (server-sent events), with "Checking weather forecast…" while a tool runs; starter
  questions; sources, "Based on …" footnote, AI or built-in rules, helpful / not helpful feedback;
  pump proposals with Confirm / Cancel, expiry and the outcome (the backend re-checks on confirm);
  conversation history; retry after a failure. A reply keeps streaming if you leave the screen; signing
  out cancels it. Government accounts get the read-only department assistant.
