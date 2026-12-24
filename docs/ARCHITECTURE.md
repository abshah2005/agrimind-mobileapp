# Architecture

The app follows [`STACK_BLUEPRINT.md`](STACK_BLUEPRINT.md) (feature-first MVVM, Riverpod 3 without
codegen, go_router, `Result<T>` repositories, token-based design system). This page records where
AgriMind differs from the blueprint's example app and why.

## Data source: the AgriMind backend, not Firestore

The blueprint's example uses Firebase Auth + Cloud Firestore. AgriMind already has a backend that
owns every rule (pump safety, quota checks that fail closed, audit log, roles), so the app talks to
it over HTTPS and holds no business logic of its own. See [ADR-0001](adr/0001-backend-is-the-only-data-source.md).

| Blueprint piece | AgriMind |
|---|---|
| `core/firebase/*`, `firestore_refs.dart`, `firestore.rules` | Not used. Paths live in each repository; the contract is the backend's `docs/api/openapi.json` |
| Firebase Auth, `authStateChanges()` stream | `POST /auth/login` (`client: mobile`) → 15-minute access token in memory, rotating refresh token in `flutter_secure_storage` (backend ADR-0019); `SessionController` restores the session on launch and ends it on `SESSION_EXPIRED` |
| `FirebaseTokenInterceptor` (refresh + retry) | `AuthTokenInterceptor` + `SessionRefresher`: renews the access token before it expires or after `ACCESS_TOKEN_EXPIRED`, one refresh at a time, through a separate Dio; retries the request once |
| `firebase_error_mapper.dart` | `ApiErrorMapper` reads the backend error shape `{detail, error: {code, message, message_ur}}` |
| Onboarding gate (profile missing) | Temporary-password gate: `mustChangePassword` forces `/change-password` |
| Firestore offline cache | Screens keep their last loaded data; the offline banner informs. A local cache is a later phase |
| Firebase Cloud Messaging | Still planned for push alerts (design: "Firebase notes"), added in the notifications phase |

## Layers

```
View (screen, widgets)       ref.watch(provider / viewModel), calls viewModel.action()
ViewModel (Notifier)         UI state; no BuildContext, no Dio, no DTOs
Repository                   Result<Model> futures; maps DTO → model; never throws
Dio                          AgriMind backend; JSON only
```

Dependency rule: `app → features → core`. `core` never imports `features`; a feature uses another
only through its barrel file (`features/auth/auth.dart`).

## Session and access

- `sessionProvider` (`AsyncNotifier<SessionState>`): `Authenticated(AppUser)` or
  `Unauthenticated(reason?)`. Restored from secure storage without a network call, so the app opens
  offline; confirmed with `GET /auth/me` in the background.
- Access tokens last 15 minutes; `SessionRefresher` renews them with `POST /auth/refresh` and
  stores the rotated refresh token. Refreshes are single-flight: presenting a replaced refresh
  token more than 30 s later revokes the session on the backend.
- `TokenStore.unauthorized` fires on `401 SESSION_EXPIRED` or a refused refresh (signed out
  elsewhere, password changed, account deactivated, idle 30 days). The session ends with a reason
  shown on sign-in. A refresh that gets no answer (offline) keeps the session.
- `redirectFor()` in `app/router/app_router.dart` is the only access rule, a pure function tested
  case by case in `test/app/router_redirect_test.dart`. Screens never check sign-in state.

## Design system

Tokens are the "AgriMind UI" design system from the design canvas (`project/ds/agrimind/tokens.json`):

- `core/design/palette.dart` is the only file with colour literals.
- `AppColors` (light + dark) uses the design's role names: `canvas`, `surface`, `subtle`, `muted`,
  `border*`, `text*`, `brand*`, `success/warning/danger/info` (each `fg`, `bg`, `border`, `solid`), `chart*`.
- `AppSpacing` `s1…s12` = `space-1…space-12`; `AppShape` radii `xs 4 · sm 6 · md 8 · lg 12 · xl 16`,
  controls 48 dp on phones; `AppTypography` is Geist (bundled, OFL) with tabular numbers.
- Widgets read everything via `context.colors / space / shape / type / motion`; no widget builds a
  colour, padding, radius or duration itself.
- Flutter notes from the canvas are applied in `AppTheme`: Material 3, `NavigationBar` with a
  `subtle` radius-8 indicator, 48 dp buttons and inputs with the label above, pickers and
  confirmations as bottom sheets (never dropdown menus or alert dialogs), outlined cards with no
  elevation, text scaling capped at 1.3×.

## Pump safety

The app never decides whether the pump may run. `POST /fields/{id}/pump/start` runs the same decision
as automation (soil moisture, weather, crop stage, quota) and may answer "not started" with the reason;
a quota that cannot be verified keeps the pump off (backend ADR-0010). The app confirms every start,
stop and switch to automatic mode in a sheet, allows one pump action at a time per field
(`PumpActionsViewModel`), and words the backend's answer for the farmer (`describeStart`, `describeStop`).

Feature dependencies stay one-way: `home → irrigation → pump → fertilizer → fields → auth`, and
`quota → pump`, `prices → fields`. The crop catalogue lives in fields (My field and Prices both use it). The
irrigation advice is passed into the pump's start flow as a `PumpPlan` rather than read by the pump.

## Assistant

Same behaviour as the web dashboard (backend ADR-0017): `POST /chat/stream` is read as server-sent
events (`features/assistant/data/sse.dart`, unit-tested); the LLM never moves hardware, it proposes
and the farmer confirms. `AssistantChatController` is app-wide (not auto-disposed), so a reply keeps
streaming when the screen closes; it resets when the signed-in user changes. The chat route sits
above the tab shell so the keyboard does not lift the navigation bar.

## Device permissions

Location is asked for only when the farmer taps "Use my location" (`core/location/location_service.dart`).
A refusal becomes `PermissionDeniedException`; a permanent one offers the phone settings. Nothing is
requested on launch.

## Times and units

The API sends UTC instants and `yyyy-MM-dd` dates; the app shows Pakistan time (UTC+5, no DST).
Only `core/time/day_key.dart` formats or parses dates. Units are in the API field names
(`_litres`, `_mm`, `_acre`, prices in Rs per 100 kg).
