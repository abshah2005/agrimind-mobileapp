# Builds, versions and releases

## Version numbers

`pubspec.yaml` holds `version: <major>.<minor>.<patch>+<build>`.

| Part | Becomes | Who sets it |
|---|---|---|
| `major.minor.patch` | Android `versionName`, shown to people | You, by hand, when a release is planned (semantic versioning: patch for fixes, minor for a phase/feature, major for breaking changes) |
| `build` | Android `versionCode`, must only go up | CI: the GitHub Actions run number (`--build-number`) |

So every CI build has a unique, increasing `versionCode` and installs over the previous one
(as long as all builds are signed with the same key, see below).

## What every push produces

The workflow `.github/workflows/build-apk.yml` runs on every push to any branch (docs-only
changes are skipped) and on manual dispatch:

1. `flutter pub get`, `dart format` check, `flutter analyze`, `flutter test`
2. builds two APKs:
   - `agrimind-<version>+<run>-prod.apk`: release build, obfuscated, ARM phones only (small download), against `env/prod.json`
   - `agrimind-<version>+<run>-local-debug.apk`: debug build against `env/local.json`
     (emulator → `http://10.0.2.2:8000`)
3. uploads them (plus `SHA256SUMS.txt` and the obfuscation symbols) as a workflow artifact (90 days)
4. **publishes a GitHub pre-release tagged `build-<run>`** with the same files and the list of
   commits since the previous build. Releases never expire, so the repository's Releases page is the
   permanent history of every APK.

## Cutting a version release

1. Bump `version:` in `pubspec.yaml` (e.g. `0.2.0+1`; the `+1` is ignored by CI) and update
   `docs/CHANGELOG.md`. Commit and push.
2. Tag the commit and push the tag:

```bash
git tag v0.2.0
```

```bash
git push origin v0.2.0
```

CI checks the tag matches the pubspec version and publishes a full release `v0.2.0` marked as latest.

## Signing (one-time setup, required before sharing builds)

Without a release key, CI signs the prod APK with a throwaway debug key that is different on every
runner, so phones cannot update from one build to the next. Create one key and keep it forever:

```bash
keytool -genkey -v -keystore agrimind-release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias agrimind
```

Then add these repository secrets (Settings → Secrets and variables → Actions):

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 agrimind-release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | `agrimind` |
| `ANDROID_KEY_PASSWORD` | key password |

Back the `.jks` file and passwords up somewhere safe. Losing them means existing installs can never
be updated. Never commit them (`.gitignore` blocks `*.jks` and `key.properties`).

Locally, the same file can be used by creating `android/key.properties`:

```properties
storeFile=/absolute/path/agrimind-release.jks
storePassword=...
keyAlias=agrimind
keyPassword=...
```

## Production backend URL

`env/prod.json` holds a placeholder until the backend is deployed. Set the repository **variable**
`PROD_API_BASE_URL` (Settings → Secrets and variables → Actions → Variables) to the real HTTPS URL
and every following prod APK uses it. A prod build refuses to start with a non-HTTPS URL.
