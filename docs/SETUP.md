# Setup

## Toolchain (pinned)

| Tool | Version |
|---|---|
| Flutter | 3.47.5 stable (Dart 3.13.4) |
| Java | 17 (Temurin) |
| Android | compileSdk 37, minSdk 24, NDK 30.0.16248370 (Android Studio installs them on the first build) |

`flutter doctor` must be clean for Android. iOS, web and desktop are not targets.

## Backend

The app has no data of its own; everything comes from the AgriMind backend. Follow the backend
repo's `SETUP.md` / `RUN.md`. In short (Windows PowerShell, from the backend repo):

```powershell
docker compose up -d db
cd backend; .\.venv\Scripts\python.exe -m alembic upgrade head
.\.venv\Scripts\python.exe -m app.cli seed-demo
.\.venv\Scripts\python.exe -m uvicorn main:app --reload --reload-dir app --host 0.0.0.0 --port 8000
```

`--host 0.0.0.0` lets a phone on the same Wi-Fi reach it (the emulator works either way).
Demo farmers: `ali.raza`, `fatima.bibi`, `ahmed.khan`, `bilal.hussain`, password `demo1234`.

## Run the app

Emulator (reaches your laptop at `10.0.2.2`):

```bash
flutter run --dart-define-from-file=env/local.json
```

Physical phone: create `env/local.local.json` with your laptop's LAN IP (see `env/README.md`), then:

```bash
flutter run --dart-define-from-file=env/local.local.json
```

VS Code: the launch configurations in `.vscode/launch.json` pass the env file for you.

## Emulator checklist

1. Backend running on port 8000 on the same machine (`--host 127.0.0.1` is enough for the emulator;
   `0.0.0.0` is only needed for a phone). Open http://127.0.0.1:8000/docs on the laptop to confirm.
2. Demo data loaded (`python -m app.cli seed-demo`), otherwise sign-in works but there are no fields.
3. Android Studio SDK Manager: Android SDK Platform 37 and NDK 30.0.16248370 (Gradle downloads them on
   the first build if the licences are accepted: `flutter doctor --android-licenses`).
4. Run a **debug** build with the local env: `flutter run --dart-define-from-file=env/local.json`.
   The app reaches the laptop at `http://10.0.2.2:8000`. A `--release` build blocks plain HTTP.
5. Sign in as `ali.raza` / `demo1234`. A "LOCAL" ribbon in the corner confirms the local env.

No toolchain? Install the `…-local-debug.apk` from the latest GitHub release by dragging it onto the
emulator window; it is the same build.

What to expect locally:
- The "Season quota" card says the ledger cannot be reached unless the local chain runs
  (`docker compose --profile chain up -d chain` + `seed-demo`). That is expected and only affects that card.
- Readings show "Simulated" unless a real or fake ESP32 is posting (`scripts/fake_esp32.py`).
- "Cannot reach AgriMind" on sign-in means the backend is not on port 8000 or the env file was not passed.

## Rules

- Never run `flutter create .` here: the `android/` folder is hand-configured (signing, desugaring,
  backup rules, debug-only cleartext) and would be overwritten.
- No code generation step: models, DTOs and providers are hand-written.
- Verify with `flutter analyze` and `flutter test`; CI does the APK builds.

## Push notifications

Push needs three things:

1. **An emulator image with Google Play** (a "Google Play" or "Google APIs" system image in the
   Android Studio device manager). Plain AOSP images have no Play services: the app then runs with
   push off and the inbox still works.
2. **The backend's FCM key.** On the machine that runs the backend, keep the Firebase Admin
   service-account JSON *outside* both repositories and point the backend at it in `backend/.env`:

   ```
   FCM_SERVICE_ACCOUNT_FILE=C:/Users/<you>/.agrimind/firebase-service-account.json
   ```

   Restart the backend and its worker. The key never goes into the app or this repository.
3. **Permission on the phone.** Sign in, choose "Turn on notifications", then More → Notifications →
   "Send test notification". It arrives within seconds. If the server has no key, the app says so.

The app's own Firebase config is `android/app/google-services.json` (project `my-first-app-ff04c`,
package `com.agrimind.mobile`). It is client config and is committed.
