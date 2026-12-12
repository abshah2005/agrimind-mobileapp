# Flutter App Blueprint (from FitStreak)

This file describes the architecture, tech stack, tooling and conventions of
**FitStreak**, an Android Flutter app (daily habit + step tracker on Firebase).
Use it as the **template for a new app**: copy the structure, layering, core
plumbing, design-system approach and conventions exactly. Replace only the
domain (features, Firestore collections, palette, copy).

Anything marked **[FitStreak-specific]** is an example of the pattern, not
something to copy literally.

---

## 1. Versions and toolchain (pin these exactly)

| Thing | Version |
|---|---|
| Flutter | **3.47.5** (stable channel, revision `6a19cca564`) |
| Dart | **3.13.4** |
| DevTools | 2.60.0 |
| Dart SDK constraint (pubspec) | `'>=3.5.0 <4.0.0'` |
| Gradle wrapper | **9.3.1** (`gradle-9.3.1-all.zip`) |
| Android Gradle Plugin | **9.1.0** |
| Kotlin Gradle plugin | **2.4.0** |
| Google Services plugin | **4.4.2** |
| Java / JVM target | **17** (Temurin in CI) |
| compileSdk | **37** (override: `permission_handler` needs 37+, Flutter default is 36) |
| minSdk | `maxOf(flutter.minSdkVersion, 24)` (24 = `flutter_local_notifications` floor) |
| targetSdk | `flutter.targetSdkVersion` |
| NDK | `30.0.16248370` |
| Core library desugaring | `com.android.tools:desugar_jdk_libs:2.1.4` (required by `flutter_local_notifications`) |
| Platform | **Android only** (no iOS/web folders) |

Android Gradle files use **Kotlin DSL** (`build.gradle.kts`, `settings.gradle.kts`).

---

## 2. Dependencies (pubspec.yaml)

```yaml
environment:
  sdk: '>=3.5.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  # State + navigation
  flutter_riverpod: ^3.4.3        # Riverpod 3, hand-written providers (NO codegen)
  go_router: ^18.1.1              # declarative routing, StatefulShellRoute for tabs
  # Firebase
  firebase_core: ^5.1.0
  firebase_auth: ^7.0.1           # email/password + Google
  cloud_firestore: ^7.1.0         # primary database, offline cache on
  google_sign_in: ^7.2.0
  # Networking (only for an optional custom REST backend)
  dio: ^5.11.1
  connectivity_plus: ^7.3.2       # online/offline stream
  # Device / platform
  shared_preferences: ^2.5.6      # device-local prefs only (theme etc.)
  permission_handler: ^13.0.2
  flutter_local_notifications: ^22.3.2
  timezone: ^0.11.2
  flutter_timezone: ^5.1.1
  # UI
  google_fonts: ^6.2.1            # Space Grotesk (numbers) + Inter (body)
  fl_chart: ^1.3.0                # charts
  # [FitStreak-specific]
  pedometer: ^4.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
  mocktail: ^1.0.5                # mocks for repository tests

flutter:
  uses-material-design: true
```

**Deliberately NOT used:** `freezed`, `json_serializable`, `riverpod_generator`,
`build_runner`, `get_it`, `bloc`, `equatable`. Models, DTOs and providers are
hand-written. There is no code generation step.

---

## 3. Architecture in one paragraph

**Feature-first MVVM** with **Riverpod 3** for state/DI and **go_router** for
navigation, on **Firebase Auth + Cloud Firestore**. Three top-level layers —
`app/` (composition), `core/` (shared plumbing, knows nothing about features)
and `features/` (one folder per feature). Inside each feature:
**View → ViewModel (Notifier) → Repository (returns `Result<T>`, never throws)
→ data source (Firestore / Dio)**. The session is a *derived stream* of
Firebase's `authStateChanges()`; nobody "tells" the app that sign-in happened.
A single pure `redirectFor()` function in the router decides who can see
which screen. A token-based design system (ThemeExtensions read via
`context.colors / context.space / context.type / context.motion`) means no
widget ever hardcodes a colour, padding, radius or duration.

---

## 4. Folder structure

```
<project root>/
├── .github/workflows/build-apk.yml   CI: analyze + test + build APK on every push
├── android/                          hand-configured, tracked in git (Kotlin DSL)
│   └── app/
│       ├── build.gradle.kts
│       ├── google-services.json      from Firebase console (not generated)
│       └── src/debug/AndroidManifest.xml   cleartext HTTP allowed in debug ONLY
├── docs/                             setup guides, phase plan, this blueprint
├── lib/
│   ├── main.dart                     async init (tz, Firebase, prefs, notifications) → runApp
│   │
│   ├── app/                          COMPOSITION: wires features together
│   │   ├── app.dart                  MaterialApp.router, light/dark theme, app-wide chrome
│   │   ├── router/
│   │   │   ├── app_router.dart       every route + THE redirect rule (pure fn)
│   │   │   └── app_pages.dart        CustomTransitionPage builders (fadeThrough / sharedAxis)
│   │   └── shell/
│   │       └── home_shell.dart       bottom-nav shell for StatefulShellRoute
│   │
│   ├── core/                         SHARED PLUMBING — never imports features/
│   │   ├── config/app_config.dart    URLs (--dart-define), timeouts, tunable defaults
│   │   ├── connectivity/connectivity_provider.dart   StreamProvider<bool> online
│   │   ├── design/                   DESIGN TOKENS
│   │   │   ├── palette.dart          the ONLY file with Color(0xFF...) literals
│   │   │   ├── app_colors.dart       semantic colours (ThemeExtension), dark + light
│   │   │   ├── app_metrics.dart      AppSpacing, AppShape, AppElevation (ThemeExtensions)
│   │   │   ├── app_typography.dart   type scale (ThemeExtension), google_fonts
│   │   │   ├── app_motion.dart       durations + curves, reduced-motion collapse
│   │   │   ├── app_page_transitions.dart  fadeThrough / sharedAxis transitions
│   │   │   ├── app_theme.dart        builds ThemeData light/dark from the tokens
│   │   │   └── tokens.dart           `extension AppTokens on BuildContext` (context.colors etc.)
│   │   ├── error/
│   │   │   ├── app_exception.dart    sealed error hierarchy the UI understands
│   │   │   ├── result.dart           sealed Result<T> = Success | Failure
│   │   │   └── request_guard.dart    guardRequest(): maps every error → Failure
│   │   ├── firebase/
│   │   │   ├── firebase_bootstrap.dart    one-time init, reports readiness flags
│   │   │   ├── firebase_providers.dart    FirebaseAuth / Firestore singletons as providers
│   │   │   ├── firestore_refs.dart        EVERY Firestore path, typed, in one file
│   │   │   └── firebase_error_mapper.dart Firebase codes → AppException
│   │   ├── network/                  Dio — ONLY for a custom REST backend
│   │   │   ├── dio_provider.dart
│   │   │   ├── firebase_token_interceptor.dart   attaches ID token, refresh+retry once
│   │   │   ├── api_error_mapper.dart             DioException → AppException
│   │   │   └── debug_log_interceptor.dart        one-line logs, debug only, no secrets
│   │   ├── notifications/notification_service.dart   local scheduled notifications
│   │   ├── prefs/local_prefs.dart    SharedPreferences wrapper + ThemeModeController
│   │   ├── time/day_key.dart         THE date rule: only this formats/parses dates
│   │   ├── validation/validators.dart     pure form validators
│   │   ├── ui/                       SHARED WIDGET LIBRARY (barrel: ui.dart)
│   │   │   ├── ui.dart               exports everything below
│   │   │   ├── app_button.dart       AppButton (variants: primary/ghost/danger...), AppIconButton
│   │   │   ├── app_card.dart         AppCard
│   │   │   ├── app_chip.dart         AppChip, SegmentedChips<T>
│   │   │   ├── app_field.dart        AppField, AppPasswordField, FieldError
│   │   │   ├── app_nav_bar.dart      AppNavBar, AppNavItem
│   │   │   ├── layout.dart           AppScreen, ScreenHeader, BackChevron, SectionLabel, TextAction
│   │   │   ├── pressable.dart        press-scale feedback, enforces 48dp tap target
│   │   │   ├── progress_ring.dart    animated ring (CustomPainter)
│   │   │   ├── skeleton.dart         ShimmerScope, SkeletonBox/Row/List
│   │   │   ├── stagger.dart          StaggeredEntrance list animation
│   │   │   ├── stat_tile.dart        StatTile, RingStatTile
│   │   │   ├── animated_number.dart  AnimatedNumber, AnimatedDecimal
│   │   │   └── state_views.dart      AsyncStateSwitcher, EmptyState, ErrorState, OfflineState, MessageState
│   │   └── widgets/                  app-wide chrome
│   │       ├── offline_banner.dart   informs, never blocks the UI
│   │       └── app_network_image.dart
│   │
│   └── features/
│       └── <feature>/                e.g. auth, profile, habits, dashboard, ...
│           ├── <feature>.dart        BARREL = the feature's public API
│           ├── <feature>_routes.dart route path constants for this feature
│           ├── application/          providers, controllers, app-wide state for this feature
│           ├── data/
│           │   ├── <x>_repository.dart     returns Result<T> / Stream<T>, never throws
│           │   ├── <x>_api.dart            (optional) raw data source calls, no logic
│           │   ├── dto/<x>_dto.dart        wire format, fromJson/toFirestore
│           │   └── mappers/<x>_mapper.dart DTO ↔ model extension methods
│           ├── models/               clean immutable domain classes (no JSON, no Timestamp)
│           └── presentation/
│               ├── <screen>/<screen>_screen.dart
│               ├── <screen>/<screen>_view_model.dart
│               └── widgets/          small widgets with plain params, no `ref`
│
├── test/                             mirrors lib/ (test/core, test/app, test/features/...)
├── analysis_options.yaml
├── firebase.json / .firebaserc
├── firestore.rules                   mirrors firestore_refs.dart
└── pubspec.yaml
```

**[FitStreak-specific] features:** `auth`, `profile`, `dashboard`, `habits`,
`steps`, `water`, `stats`. Bottom tabs: Today | Habits | Progress | Profile.

---

## 5. Dependency rules (most important)

```
app  ──>  features  ──>  core

- core NEVER imports features.
- features NEVER import app.
- A feature uses another feature ONLY through its barrel file
  (profile imports features/auth/auth.dart, never anything deeper).
- Dependencies between features are one-way (profile → auth, never auth → profile).
```

Barrel example (`features/auth/auth.dart`):

```dart
/// Public API of the auth feature. Other features and app/ import ONLY this file.
library;

export 'application/session_providers.dart' show currentUserProvider, sessionProvider;
export 'application/session_state.dart';
export 'auth_routes.dart';
export 'data/auth_repository.dart' show authRepositoryProvider;
export 'models/app_user.dart';
export 'presentation/login/login_screen.dart' show LoginScreen;
// ...screens the router needs
```

---

## 6. Layer responsibilities

```
View (screen, widgets)      ref.watch(viewModel / provider), calls viewModel.action()
   │
ViewModel (Notifier / AsyncNotifier)
   │                        holds UI state, no BuildContext, no Firestore, no DTOs
Repository                  returns Result<Model> (futures) or Stream<Model>. Maps DTO → model. Never throws.
   │
Data source                 Firestore queries / Dio calls. No logic.
```

| File | Contains | Never contains |
|---|---|---|
| `*_screen.dart` | layout, `ref.watch`, switch on `AsyncValue` | queries, business rules |
| `widgets/*.dart` | small widgets taking plain params | `ref` (keeps them reusable/testable) |
| `*_view_model.dart` | state + action methods | `BuildContext`, Firestore, DTOs |
| `*_repository.dart` | data source + mapping + `guardRequest` | widgets, UI state |
| `dto/*.dart` | `fromJson`, `toFirestore`, mirrors the wire format | app naming, logic, enums |
| `models/*.dart` | clean immutable classes, derived getters | JSON, `Timestamp` |

If you import `cloud_firestore` in a ViewModel or use `ref` in a small widget,
something is in the wrong layer.

---

## 7. Core patterns (copy these)

### 7.1 `main.dart` — async init, then inject via overrides

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initialiseTimeZones();                // tz db + local zone
  final bootstrap = await bootstrapFirebase();  // Firebase.initializeApp + readiness flags
  final prefs = await SharedPreferences.getInstance();
  await NotificationService(FlutterLocalNotificationsPlugin()).init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseBootstrapProvider.overrideWithValue(bootstrap),
      ],
      // Riverpod 3 auto-retries failed providers by default. Disable it:
      // the UI shows explicit "Try again" buttons instead.
      retry: (retryCount, error) => null,
      child: const MyApp(),
    ),
  );
}
```

Providers that must be initialised in `main()` throw if not overridden:

```dart
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('sharedPreferencesProvider must be overridden in main().'),
);
```

### 7.2 `app.dart` — composition only

```dart
class MyApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ref.watch(themeModeProvider),
        themeAnimationDuration: AppMotion.standardSet.large,
        themeAnimationCurve: AppMotion.standardSet.inPlace,
        routerConfig: ref.watch(appRouterProvider),
        builder: (context, child) => _AppChrome(child: child ?? const SizedBox.shrink()),
      );
}
// _AppChrome = AnnotatedRegion<SystemUiOverlayStyle> + OfflineBanner, below MaterialApp
```

### 7.3 Errors: sealed `AppException` + `Result<T>` + `guardRequest`

```dart
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message; // safe, human-readable; never stack traces / server internals
}
final class NetworkException extends AppException { ... }
final class RequestTimeoutException extends AppException { ... }
final class UnauthorizedException extends AppException { ... }
final class BadRequestException extends AppException { ... }
final class NotFoundException extends AppException { ... }
final class ServerException extends AppException { final int? statusCode; ... }
final class InsecureConnectionException extends AppException { ... }
final class OperationCancelledException extends AppException { ... } // user backed out — NOT shown as error
final class PermissionDeniedException extends AppException { permissionLabel, isPermanent }
final class UnknownException extends AppException { final Object? cause; }

sealed class Result<T> { const Result(); }
final class Success<T> extends Result<T> { const Success(this.data); final T data; }
final class Failure<T> extends Result<T> { const Failure(this.error); final AppException error; }

extension ResultX<T> on Result<T> {
  T getOrThrow() => switch (this) { Success(:final data) => data, Failure(:final error) => throw error };
  bool get isSuccess => this is Success<T>;
}

/// Every repository future goes through this. Order matters:
/// FirebaseAuthException is a subtype of FirebaseException, so catch it first.
Future<Result<T>> guardRequest<T>(Future<T> Function() request) async {
  try {
    return Success(await request());
  } on FirebaseAuthException catch (e) { return Failure(FirebaseErrorMapper.fromAuth(e)); }
    on FirebaseException catch (e)     { return Failure(FirebaseErrorMapper.fromFirebase(e)); }
    on GoogleSignInException catch (e) { return Failure(FirebaseErrorMapper.fromGoogleSignIn(e)); }
    on DioException catch (e)          { return Failure(ApiErrorMapper.fromDio(e)); }
    on AppException catch (e)          { return Failure(e); }
    catch (e, stack) {
      debugPrint('guardRequest caught: $e\n$stack');
      return Failure(UnknownException('We received an unexpected response.', e));
    }
}
```

Login errors must never reveal whether an email is registered (handled in the mapper).

### 7.4 Firestore: all paths in one file, user-scoped subcollections

```dart
typedef Json = Map<String, dynamic>;

class FirestoreRefs {
  const FirestoreRefs(this._db);
  final FirebaseFirestore _db;

  static const String users = 'users';
  static const String habits = 'habits';           // [FitStreak-specific]
  // ...every collection name is a literal exactly once, here

  DocumentReference<Json> user(String uid) => _db.collection(users).doc(uid);
  CollectionReference<Json> habitCollection(String uid) => user(uid).collection(habits);
  DocumentReference<Json> dailyLog(String uid, DayKey day) =>
      user(uid).collection(dailyLogs).doc(day.value); // day string as doc id → idempotent writes
}

final firestoreRefsProvider = Provider<FirestoreRefs>(
  (ref) => FirestoreRefs(ref.watch(firebaseFirestoreProvider)),
);
```

Layout: everything under `users/{uid}/...` (no `where('uid', ...)` queries,
security rules stay tiny). Anything the user could cheat on (streaks,
achievements) is **server-written only** (`allow write: if false;` — the Admin
SDK bypasses rules). `firestore.rules` and `firestore_refs.dart` always change
together.

### 7.5 DTO → Model → Repository

```dart
// DTO: mirrors the wire format. Defensive parsing; numbers via `as num?`.
class UserProfileDto {
  factory UserProfileDto.fromJson(Json? body, {required String uid}) {
    final data = body ?? const <String, dynamic>{};
    return UserProfileDto(
      uid: uid,
      name: data['name'] as String? ?? '',
      weightKg: (data['weightKg'] as num?)?.toDouble(), // Firestore returns int for 70.0!
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      onboardingComplete: data['onboardingComplete'] as bool? ?? false,
    );
  }
  Json toFirestore() => {
        'name': name,
        if (weightKg != null) 'weightKg': weightKg,
        if (createdAt == null) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }; // uid NOT stored — it is the doc id
}

// Mapper: extension methods dto.toModel() / model.toDto() in data/mappers/.

// Repository
class ProfileRepository {
  ProfileRepository(this._refs);
  final FirestoreRefs _refs;

  /// Streams for live data (offline cache serves them). Map errors manually
  /// because streams bypass guardRequest.
  Stream<UserProfile?> watch(String uid) => _refs.user(uid).snapshots()
      .map((doc) => doc.exists ? UserProfileDto.fromJson(doc.data(), uid: doc.id).toModel() : null)
      .handleError((Object error, StackTrace stack) {
        Error.throwWithStackTrace(
          error is FirebaseException ? FirebaseErrorMapper.fromFirebase(error) : error, stack);
      });

  /// Writes: merge, so fields added by later versions are never wiped.
  Future<Result<void>> save(UserProfile p) => guardRequest(
        () => _refs.user(p.uid).set(p.toDto().toFirestore(), SetOptions(merge: true)),
      );
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(firestoreRefsProvider)),
);
```

### 7.6 Session = derived stream (no session controller)

```dart
final sessionProvider = StreamProvider<SessionState>(
  (ref) => ref.watch(firebaseAuthProvider).authStateChanges().map(
        (user) => user == null ? const Unauthenticated() : Authenticated(AppUser.fromFirebase(user)),
      ),
);

final currentUserProvider = Provider<AppUser?>((ref) {
  final session = ref.watch(sessionProvider).value;
  return session is Authenticated ? session.user : null;
});
```

`SessionState` is sealed: `Authenticated(AppUser)` | `Unauthenticated()`.
A ViewModel signs in → Firebase emits → `sessionProvider` updates → router
redirects. ViewModels never navigate after auth.

Data providers key off the user:

```dart
final habitsProvider = StreamProvider<List<Habit>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(const <Habit>[]);
  return ref.watch(habitRepositoryProvider).watchActive(uid);
});
```

### 7.7 ViewModels (Riverpod 3 `Notifier`, no codegen)

```dart
abstract class AuthFormViewModel extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => const AuthFormState();

  @protected
  Future<void> run<T>(Future<Result<T>> Function() action) async {
    if (state.isBusy) return;                    // guard double submit
    state = const AuthFormState(status: AuthFormStatus.submitting);
    final result = await action();
    if (!ref.mounted) return;                    // ALWAYS check after await (Riverpod 3)
    switch (result) {
      case Success():
        state = const AuthFormState(status: AuthFormStatus.success);
      case Failure(error: OperationCancelledException()):
        state = const AuthFormState();           // user cancelled → back to idle, no error
      case Failure(:final error):
        state = AuthFormState(error: error);
    }
  }
}

class LoginViewModel extends AuthFormViewModel {
  Future<void> signIn({required String email, required String password}) =>
      run(() => ref.read(authRepositoryProvider).signIn(email: email, password: password));
}

// Screen-scoped state → autoDispose. App-wide state (session) → not.
final loginViewModelProvider = NotifierProvider<LoginViewModel, AuthFormState>(
  LoginViewModel.new,
  isAutoDispose: true,
);
```

State classes are hand-written `@immutable` with `==`/`hashCode` overrides.
For actions with no local state, use a plain class behind a `Provider`
(e.g. `HabitProgressController(this.ref)` + `Provider(HabitProgressController.new)`).

### 7.8 Screens: switch on `AsyncValue` with shared state views

```dart
class HabitsScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(habitsProvider);
    return AppScreen(
      title: 'Habits',
      trailing: TextAction(label: 'Add', icon: Icons.add_rounded, onTap: () => context.push(HabitsRoutes.edit)),
      body: AsyncStateSwitcher(
        stateKey: switch (async) {
          AsyncError() => 'error',
          AsyncLoading(hasValue: false) => 'loading',
          AsyncValue(value: final v) => (v == null || v.isEmpty) ? 'empty' : 'data',
        },
        child: switch (async) {
          AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(habitsProvider)),
          AsyncLoading(hasValue: false) => const SkeletonList(),
          AsyncValue(value: final v) => (v == null || v.isEmpty)
              ? EmptyState(icon: ..., title: ..., message: ..., actionLabel: ..., onAction: ...)
              : _List(items: v),
        },
      ),
    );
  }
}
```

- List rows that watch per-item state are their own `ConsumerWidget` and use
  `ref.watch(provider.select(...))` so one tick rebuilds one row.
- Confirmations use `showAppSheet` (bottom sheet), not `AlertDialog`.
- UI never shows raw errors or Firebase codes — only `AppException.message`.

### 7.9 Routing (go_router)

- `appRouterProvider` is a `Provider<GoRouter>`. A `ValueNotifier<int>` bumped
  by `ref.listen(sessionProvider)` and `ref.listen(userProfileProvider)` is the
  `refreshListenable`.
- **One pure function** decides access:
  `String? redirectFor({required AsyncValue<SessionState> session, required AsyncValue<UserProfile?> profile, required String location})`,
  annotated `@visibleForTesting` and unit-tested exhaustively (~30 cases).
  Rules: session unknown → splash; signed out → only public auth routes;
  signed in + profile loading → splash; profile missing/not onboarded →
  onboarding; fully set up → keep out of auth/onboarding screens. A profile
  read *error* falls through to the app (screens show retry) rather than
  forcing onboarding.
- No screen ever checks "am I signed in?".
- Route paths live in each feature's `<feature>_routes.dart`
  (`abstract final class AuthRoutes { static const login = '/login'; static const Set<String> publicRoutes = {...}; }`).
  Child routes use `...Segment` constants (e.g. `detailSegment`).
- Tabs: `StatefulShellRoute.indexedStack` + `HomeShell(navigationShell)`; each
  branch keeps its own stack. Detail/edit screens are children of the tab's
  root route so they keep the nav bar.
- Every route uses `pageBuilder` with `AppPages.fadeThroughPage` (unrelated
  screens, tab roots, auth) or `AppPages.sharedAxisPage` (child pushed from
  parent). No `MaterialPageRoute` slide anywhere.
- Objects passed between screens via `state.extra`.
- `errorBuilder` → a "Nothing here" `MessageState` screen.

### 7.10 Networking (Dio) — only for a custom backend

Firestore/Auth use their own SDK transport. Dio is for a REST backend
(e.g. Node/Express) for aggregates, reports, cron-like work.

- `dioProvider`: `BaseOptions(baseUrl: AppConfig.apiBaseUrl, timeouts, JSON)`.
- `FirebaseTokenInterceptor`: attaches Firebase ID token as Bearer; on 401
  force-refreshes the token and retries **once** via a separate bare
  `retryClient` (no interceptors → no recursion).
- `DebugLogInterceptor`: only added in `kDebugMode`; logs one line, never
  headers/bodies/tokens.
- `ApiErrorMapper.fromDio` → `AppException`.
- Emulator reaches host at `10.0.2.2`; devices via
  `--dart-define=API_BASE_URL=http://<LAN-IP>:3000`.

### 7.11 Config

`abstract final class AppConfig` holds every URL, timeout and tunable default.
Environment values come from `String.fromEnvironment(...)` / `--dart-define`
with sensible defaults (no flavors). Nothing else hardcodes a URL, timeout or
magic number.

### 7.12 Local prefs

`LocalPrefs` wraps `SharedPreferences` for **device-local, non-sensitive**
values only (theme mode, device-bound sensor baselines). Real user data lives
in Firestore. `ThemeModeController extends Notifier<ThemeMode>` persists
light/dark/system.

### 7.13 Dates

One class (`DayKey`, `yyyy-MM-dd`) is the only thing allowed to format/parse
calendar dates. It doubles as the Firestore doc ID for per-day documents
(idempotent writes). `todayProvider` (a `Notifier<DayKey>`) rolls over at
midnight. Timezone DB loaded in `main()` so scheduled notifications survive DST.

### 7.14 Offline

Offline is normal, not an error. Firestore offline cache absorbs writes.
`connectivityStatusProvider` (StreamProvider<bool>) drives an
`OfflineBanner` that informs but never blocks the UI.

### 7.15 Notifications & permissions

`NotificationService` (behind `notificationServiceProvider`) wraps
`flutter_local_notifications`, initialised in `main()` so the Android channel
exists. Permissions are requested **at first use** (right after the user asks
for a reminder), never on launch. Permanent denial →
`PermissionDeniedException(isPermanent: true)` → UI offers system settings.

---

## 8. Design system

**Rule: no widget constructs a `Color`, padding number, radius or `Duration`.**
Everything comes from `BuildContext` extensions:

```dart
context.colors.accent      // AppColors (semantic roles)
context.space.lg           // AppSpacing: xs4 sm8 md12 lg16 xl24 xxl32 xxxl48 (nothing off-scale)
context.shape.radiusCard   // AppShape: small8 card16 sheet24 pill999, minTapTarget48, icon sizes, maxContentWidth420
context.elevation.raised   // AppElevation: resting/raised/modal (per brightness)
context.type.title         // AppTypography
context.motion.standard    // AppMotion (already collapsed if reduced motion is on)
context.prefersReducedMotion
```

- `palette.dart` is the **only** file with `Color(0xFF...)` literals.
- `AppColors` names colours by role: `primary, primaryPressed, primaryMuted,
  onPrimary, accent, amber, success, error, *Text variants (text-safe),
  onAccent, background, surface, surfaceElevated, surfaceAlt, border,
  textPrimary, textSecondary, textTertiary (disabled only), shadow,
  ringGradient, chartSeries`. Two instances: `AppColors.dark` and `.light`.
- Contrast is measured: `textPrimary` ≥14:1, `textSecondary` ≥4.9:1 on every
  surface; bright brand colours are *fill* colours, text uses the `*Text`
  variants (≥4.5:1).
- Dark mode: depth from surface tiers, near-zero shadows. Light mode: depth
  from shadows, surface = surfaceElevated = white.
- Every token class is a `ThemeExtension` with a real `lerp`, so theme
  switching cross-fades smoothly (`themeAnimationDuration`).
- Token getters `assert` if the extension is missing (theme bypassed).
- **Typography:** two Google Fonts — **Space Grotesk** for numbers (tabular
  figures, so animated counters don't jitter) and **Inter** for body/UI.
  Scale: 48/52, 36/40, 24/30, 18/24, 15/22, 13/18, 11/16. Styles:
  `numericXl/Large/Medium/Small, display, headline, title, body, bodyStrong,
  label, caption, button, overline`. Built once per brightness.
- **Motion:** `micro 120ms, standard 250ms, large 400ms, celebratory 650ms`,
  `stagger 40ms (cap 300ms)`, curves `enter easeOutCubic, exit easeInCubic,
  inPlace easeInOutCubic, spring (damped elastic)`, `pressScale 0.97`.
  Reduced motion collapses all durations to zero (shimmer stops entirely).
  `CelebrationGate` lets a celebration fire once per session per event.
- **Shared widgets** (`core/ui/`, imported via `ui.dart`): screens compose
  from these and never redefine them. A variant becomes a parameter, not a
  copy. `Pressable` gives press-scale feedback and enforces a 48dp tap target.
- **[FitStreak-specific] palette "Indigo Pulse":** primary `#5B5BFF`, accent
  `#FF6B81`, amber `#FFB84F`, success `#2ED598`, error `#FF4D6D`; dark bg
  `#0E0E1A`, light bg `#F7F7FB`.

---

## 9. Code style & lints

`analysis_options.yaml`:

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  exclude:
    - build/**
    - android/**
  language:
    strict-casts: true       # no silent dynamic → typed; forces explicit JSON parsing
    strict-raw-types: true

linter:
  rules:
    - prefer_final_locals
    - prefer_const_constructors
    - prefer_single_quotes
    - always_declare_return_types
    - avoid_print
    - sort_constructors_first
```

Conventions:
- Dart 3 features everywhere: `sealed` / `final class`, pattern-matching
  `switch` expressions, destructuring (`Success(:final data)`),
  `abstract final class` for static-only holders.
- Relative imports inside `lib/`; package imports (`package:<app>/...`) in tests.
- Doc comments explain **why**, not what. Non-obvious decisions are
  documented at the point of use.
- Constructors first in classes; `const` wherever possible.
- `debugPrint` only, never `print`.

---

## 10. Testing

`flutter test` runs with **no Firebase** required (~120+ tests).

| Kind | How |
|---|---|
| Pure logic (dates, validators, maths, reconcilers) | heaviest coverage — that's where real bugs live |
| Models / DTOs | round trips, missing fields, int/double coercion |
| Repositories | unit tests with `mocktail`; error mapping (e.g. login errors don't leak account existence) |
| Router | `redirectFor` tested exhaustively as a pure function |
| Widget / app boot | pump the **real app** with `ProviderScope(overrides: [...])`, overriding `sessionProvider`, `userProfileProvider`, `sharedPreferencesProvider`, `firebaseBootstrapProvider` and fake Notifier subclasses — never mock Firebase itself |

Widget test setup tips: set `tester.view.physicalSize = Size(1000, 1800)`,
`devicePixelRatio = 1.0`, `addTearDown(tester.view.reset)`;
`SharedPreferences.setMockInitialValues({})`.

`test/` mirrors `lib/`: `test/app/`, `test/core/<area>/`, `test/features/<feature>/`.

---

## 11. Security & privacy defaults

| What | Where |
|---|---|
| Rules scope every read/write to `request.auth.uid == uid` | `firestore.rules` |
| Cheatable data (streaks, badges) is server-written only | `firestore.rules` (`allow write: if false`) |
| Input bounds enforced server-side too (e.g. `validGoals()`) | `firestore.rules` mirrors `Validators` |
| Client account deletion denied (backend cleans subcollections) | `firestore.rules` |
| Login errors never reveal if an email exists | `firebase_error_mapper.dart` |
| Logs: no headers/bodies/tokens; off in release | `debug_log_interceptor.dart` |
| UI shows only safe `AppException.message` | `ErrorState` |
| Cleartext HTTP in debug manifest only | `android/app/src/debug/AndroidManifest.xml` |
| `allowBackup="false"` (device-bound local state) | main `AndroidManifest.xml` |
| Admin service-account keys gitignored | `.gitignore` |
| Token storage/refresh = Firebase SDK's job (no custom token storage) | — |

Release build: `flutter build apk --release --obfuscate --split-debug-info=build/symbols`

---

## 12. Android config (`android/app/build.gradle.kts`)

```kotlin
plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")   // after Android + Kotlin plugins
    id("com.google.gms.google-services")      // after com.android.application
}

android {
    namespace = "<your.package>"
    compileSdk = 37
    ndkVersion = "30.0.16248370"
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true   // flutter_local_notifications needs java.time
    }
    defaultConfig {
        applicationId = "<your.package>"         // must match Firebase registration exactly
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    buildTypes { release { signingConfig = signingConfigs.getByName("debug") } } // TODO real signing
}

kotlin { compilerOptions { jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17 } }
flutter { source = "../.." }
dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }
```

`settings.gradle.kts` plugins: `dev.flutter.flutter-plugin-loader 1.0.0`,
`com.android.application 9.1.0`, `org.jetbrains.kotlin.android 2.4.0`,
`com.google.gms.google-services 4.4.2`.

The `android/` folder is hand-configured and tracked. **Never run
`flutter create .`** on the project — it overwrites the manifest and gradle files.

Google Sign-In on Android needs a **SHA-1 fingerprint** registered in Firebase
(`cd android && ./gradlew signingReport`); until then hide the Google button
(`FirebaseBootstrap.googleSignInReady`). Optional override:
`--dart-define=GOOGLE_SERVER_CLIENT_ID=...`.

---

## 13. CI (`.github/workflows/build-apk.yml`)

```yaml
name: Build APK
on:
  push:
  workflow_dispatch:
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: "17" }
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: "3.47.5"   # PINNED — floating on stable broke CI before
          channel: stable
          cache: true
      - run: flutter pub get
      - run: flutter analyze
      - run: flutter test
      - run: flutter build apk --release
      - uses: actions/upload-artifact@v4
        with:
          name: app-${{ github.sha }}
          path: build/app/outputs/flutter-apk/app-release.apk
          retention-days: 30
```

---

## 14. Working rules for the AI building the new app

1. Set up `core/` (config, error, firebase, design tokens, ui library, prefs,
   time, validation) **before** any feature.
2. Each feature gets: barrel file, routes file, `application/`, `data/`
   (repository + dto + mappers), `models/`, `presentation/`.
3. Repositories never throw — futures via `guardRequest`, streams via
   `.handleError` mapping.
4. All access control lives in `redirectFor()`; screens never check auth.
5. No hardcoded colours/sizes/durations in widgets — tokens only.
6. Check `ref.mounted` after every `await` in a Notifier.
7. Screen ViewModels are `isAutoDispose: true`; app-wide providers are not.
8. Firestore: user-scoped subcollections, all paths in `firestore_refs.dart`,
   merge writes, server timestamps, rules updated in the same change.
9. Verify with `flutter analyze` and `flutter test`; the developer runs
   `flutter run` / `flutter build` themselves.
10. Keep README + `docs/` (setup guide, phase plan) current; plan the app in
    numbered phases and ship one at a time.
