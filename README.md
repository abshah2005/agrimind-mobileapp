# AgriMind mobile app

Android app for Punjab farmers: irrigation advice, pump control, mandi prices and the water
quota for their fields. Flutter, talking to the AgriMind FastAPI backend
([`abshah2005/agrimind-abdullah`](https://github.com/abshah2005/agrimind-abdullah), branch
`refactor/backend-architecture`). The screens follow the Claude Design canvas "AgriMind irrigation
screen redesign" (mobile artboards, light and dark).

| | |
|---|---|
| Stack | Flutter 3.47.5 · Dart 3.13.4 · Riverpod 3 · go_router · Dio · Android only |
| Architecture | Feature-first MVVM, see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) and [`docs/STACK_BLUEPRINT.md`](docs/STACK_BLUEPRINT.md) |
| Environments | `local` and `prod`, see [`env/README.md`](env/README.md) |
| Builds | Every push builds versioned APKs and publishes them as a GitHub release, see [`docs/RELEASES.md`](docs/RELEASES.md) |
| Plan | [`docs/PHASES.md`](docs/PHASES.md) |

## Quick start

1. Start the backend locally (in the backend repo: Docker Postgres, migrations, `uvicorn`, then
   `python -m app.cli seed-demo` for demo accounts such as `ali.raza` / `demo1234`).
2. Run the app on an Android emulator:

```bash
flutter pub get
```

```bash
flutter run --dart-define-from-file=env/local.json
```

Full setup, including a physical phone on your Wi-Fi: [`docs/SETUP.md`](docs/SETUP.md).

## Checks

```bash
flutter analyze
```

```bash
flutter test
```

```bash
dart format lib test
```

CI runs all three (format must be clean) before it builds.

## Repository layout

```
lib/
  main.dart        async init → ProviderScope → AgriMindApp
  app/             composition: MaterialApp, router (THE redirect rule), tab shell
  core/            shared plumbing, never imports features/
    config/        AppConfig: env values, timeouts
    design/        tokens from the design system (colors, spacing, type, motion, theme)
    error/         AppException, Result<T>, guardRequest
    network/       Dio, auth header, error mapping, JSON helpers
    session/       TokenStore (secure storage)
    ui/            shared widget library (ui.dart barrel)
  features/<f>/    auth, home, irrigation, pump, prices, more (barrel = public API)
test/              mirrors lib/
env/               local.json, prod.json
docs/              architecture, phases, releases, setup, ADRs
```
