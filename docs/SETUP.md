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

## Rules

- Never run `flutter create .` here: the `android/` folder is hand-configured (signing, desugaring,
  backup rules, debug-only cleartext) and would be overwritten.
- No code generation step: models, DTOs and providers are hand-written.
- Verify with `flutter analyze` and `flutter test`; CI does the APK builds.
