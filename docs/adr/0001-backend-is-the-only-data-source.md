# ADR-0001: The AgriMind backend is the only data source

**Status:** accepted · 2026-12-12

## Context

The stack blueprint this app copies was written for an app on Firebase Auth + Cloud Firestore.
AgriMind already has a FastAPI backend (repo `agrimind-abdullah`, branch
`refactor/backend-architecture`) with its own accounts (created by the agriculture department,
temporary passwords, login lockout), per-field data, a pump state machine with safety guards, and a
blockchain quota check that fails closed. The web dashboard already uses that API.

## Decision

- The app reads and writes everything through the backend's HTTP API with a bearer token from
  `POST /auth/login`. No Firestore, no Firebase Auth.
- The token is stored with `flutter_secure_storage` (Android Keystore). There is no refresh endpoint
  (8-hour tokens), so a 401 ends the session.
- The blueprint's architecture is otherwise unchanged: Dio becomes the primary data source instead
  of the optional one; repositories still return `Result<T>` through `guardRequest`.
- Firebase is used only for push notifications (FCM), added in the notifications phase, as the
  design canvas specifies.

## Consequences

- One source of truth: rules live on the server and cannot drift between web and mobile.
- No offline writes. Reads show the last loaded data while offline; a read cache can come later.
- The API contract (`docs/api/openapi.json` in the backend repo) is the reference for DTOs.
