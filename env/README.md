# Environments

The app has two environments. Each is a JSON file of compile-time values passed with
`--dart-define-from-file`. There are no Android flavors: one applicationId, one codebase.
Only `lib/core/config/app_config.dart` reads these values.

`SERVER_MAY_SLEEP` (prod: `true`) says the backend sleeps when idle (Render free plan, 15 minutes):
timeouts allow for a cold start of up to a minute, the sign-in screen sends a `GET /health` as it
opens to start the server early, and sign-in explains the wait if it takes more than a few seconds.
Remove it once the API is on an always-on plan.

| File | `APP_ENV` | `API_BASE_URL` | Build |
|---|---|---|---|
| `local.json` | `local` | `http://10.0.2.2:8000` (the host machine as seen from the Android emulator) | debug |
| `prod.json` | `prod` | `https://agrimind-abdullah-api.onrender.com` (Render, backend `DEPLOY.md`), HTTPS only | release |

## Running

```bash
flutter run --dart-define-from-file=env/local.json
```

```bash
flutter build apk --release --dart-define-from-file=env/prod.json
```

On a **physical phone** on the same Wi-Fi as your laptop, the emulator address does not work.
Copy `local.json` to `local.local.json` (git-ignored), set your laptop's LAN IP, and start the backend
listening on all interfaces (`uvicorn main:app --host 0.0.0.0 --port 8000`):

```json
{ "APP_ENV": "local", "API_BASE_URL": "http://192.168.1.20:8000" }
```

```bash
flutter run --dart-define-from-file=env/local.local.json
```

## Rules

- Plain HTTP is allowed only in debug builds (`android/app/src/debug/AndroidManifest.xml`).
  A `prod` build refuses a non-HTTPS `API_BASE_URL` at startup.
- These files hold **no secrets**: anything compiled into an APK can be read by anyone who has it.
- The production URL in `prod.json` is a placeholder until the backend is deployed. CI replaces it
  with the repository variable `PROD_API_BASE_URL` when that is set (see `docs/RELEASES.md`).
- A new value goes into both files, into `AppConfig`, and into this table.
