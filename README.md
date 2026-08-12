# pharmadeal

A Flutter client. **50 Dart files, ~2,850 lines** under `lib/` (52 files / ~2,862
lines including the two `l10n` ARB files). 6 commits, first 2024-09-07. Dormant
since.

> **Status: unfinished prototype.** Despite the name, this is not a pharmacy
> application. It has one working feature — a Firebase email/password auth screen
> — and it is branded **"GOVIND - MARKET"**, not pharmadeal.

## What it actually is

A Riverpod / auto_route / Dio / Hive starter template with a single real feature
on top. The scaffolding — flavours, `bootstrap.dart`, l10n, theming, the dio
client and its interceptor stack, `very_good_analysis` — is generated.

**The one real feature** is a set of three auth screens (`auth_page`,
`login_page`, `signup_page`) wired to Firebase email/password. They are branded
`GOVIND` / `- MARKET -` as two adjacent `Text` widgets at:

- `lib/features/splash/view/splash_page.dart:26,35`
- `lib/features/auth/view/auth_page.dart:31,40`
- `lib/features/auth/view/login_page.dart:31,40`
- `lib/features/auth/view/signup_page.dart:31,40`

### What does not exist

There is **no cart, no orders, no prescriptions, no addresses, no payment and no
catalogue.** A case-insensitive search across `lib/` for
`cart|order|prescription|address|payment|catalog|checkout|product|invoice`
returns zero domain hits — every match is a Flutter API name (`OutlineInputBorder`,
`borderRadius`, `RoundedRectangleBorder`) or the phrase "production only".

**No PHI or health data is collected anywhere.** A search for
`prescription|medical|health|patient|doctor|rx|pharmacy` across `lib/` returns
**zero matches**. The only fields the app captures are an email address and a
password. This bounds the exposure: whatever else is wrong here, no patient data
was ever involved.

### Routes

Four of the eight routes are `Placeholder()` stubs — the literal Flutter widget
that draws a crossed box.

| Route | Path | Real? |
|---|---|---|
| `SplashRoute` | `/` | yes — 2s delay, then `/auth` |
| `OnboardingRoute` | `/onboarding` | **`Placeholder()`** |
| `AuthRoute` | `/auth` | yes |
| `DashboardRoute` | `/dashboard` | **`Placeholder()`** |
| `LoginRoute` | `/login` | yes |
| `SignupRoute` | `/signup` | yes |
| `MainRoute` | `/mainpage` | **`Placeholder()`** |
| `NotFoundRoute` | `*` | **`Placeholder()`** |

Router: `lib/core/router/router.dart:9-43`, paths in `lib/const/routes.dart:4-10`.

## It has never contacted its own backend

`lib/shared/api_client/dio/dio_client_provider.dart:17` sets `baseUrl` to
`https://randomuser.me/api/` — a public demo API, the template default.

More conclusively: **`dioProvider` has no consumer that performs a request.** Its
only non-test reference is `lib/shared/widget/no_internet_widget.dart:73`, which
calls `ref.invalidate(dioProvider)` — that disposes the provider, it does not use
it. No call site anywhere issues `dio.get/post/put/delete`.

The app makes zero HTTP requests. It has never talked to `pharmadeal-backend`, and
the entire dio layer — client, interceptors, error handler, retry config — is
dead code that has never run against a real server.

## Security issues

### Fixed in this repository

**1. TLS validation was disabled in release builds.**
`lib/shared/api_client/dio/bad_certificate_fixer.dart:11` was gated on `!kIsWeb`,
and `dio_client_provider.dart:56` calls it *outside* that file's `if (kDebugMode)`
block (which ends at line 30). The adapter uses
`SecurityContext(withTrustedRoots: false)` with `badCertificateCallback` and
`validateCertificate` both hardcoded to `true` — any certificate from any host is
accepted. **Now gated on `kDebugMode`.**

**2. Every request failure was reported as success.**
`lib/shared/api_client/dio/default_api_error_handler.dart` called
`handler.resolve(Response(...))` for *every* `DioExceptionType`, and built those
`Response`s with no `statusCode`. Timeouts, connection errors, 4xx/5xx and —
critically — `badCertificate` were all delivered to callers as successes.

These two compound: fixing (1) alone would have surfaced nothing, because a
rejected certificate still came back looking like a 200. Errors now propagate via
`handler.next`; only the message is normalised.

### Not fixed — present in the code as found

- **Passwords are not obscured.** The password fields at `login_page.dart:97-129`
  and `signup_page.dart:96-128` pass no `obscureText`; a repo-wide search for
  `obscureText` returns **no matches at all**. The eye icon at
  `login_page.dart:127` / `signup_page.dart:126` is a static `Icon`, not an
  `IconButton` — it has no `onPressed` and does nothing. Passwords are typed and
  displayed in cleartext on screen.
- **Passwords sit in plaintext global state for the app's lifetime.**
  `lib/features/auth/providers/user_controller.dart:5,7` declare
  `emailProvider` and `passwordProvider` as global `StateProvider<String?>`.
  They are written on every keystroke and never cleared after submit, and they
  are visible to the Riverpod observer / Talker logging wired in
  `lib/shared/riverpod_ext/riverpod_observer.dart`.
- **There is no auth gate.** A successful login only calls
  `debugPrint("Logged In")` at `login_page.dart:172`; the returned `credential` is
  assigned and never used. Signup is the same. A search for `authStateChanges` or
  `currentUser` returns **zero hits** — there is no session persistence and
  nothing guards `/dashboard` or `/mainpage`. `splash_page.dart:12-17` pushes
  `/auth` unconditionally regardless of auth state.
- **Firebase config is committed with live API keys.**
  `lib/firebase_options.dart` (keys: `apiKey` ×5, `appId`, `messagingSenderId`,
  `projectId`, `authDomain`, `storageBucket`, `measurementId`, `iosBundleId`) and
  `android/app/google-services.json` (`api_key.current_key`, `mobilesdk_app_id`,
  `project_number`, `oauth_client`, …) are both tracked and neither is
  gitignored. Firebase client API keys are identifiers rather than secrets, but
  they are unrestricted by default — confirm API-key restrictions and Firebase
  security rules on that project before treating this as harmless.

## Builds are not reproducible

Three compounding problems:

- **No `.fvmrc`** — the Flutter SDK version is unpinned.
- **No `flutter:` SDK constraint** in `pubspec.yaml`. The `environment:` block is
  only:
  ```yaml
  environment:
    sdk: ">=3.0.0 <4.0.0"
  ```
- **`pubspec.lock` is gitignored** (`.gitignore:44`) and absent from disk, so
  there is no resolved-dependency record at all — with caret ranges on 25+
  dependencies.

This is not theoretical. `dio: ^5.5.0+1` resolves to **5.11.0** today, and dio
added a `transformTimeout` enum member in the interim, which turned two
exhaustive `switch` statements into **compile errors**. The repository did not
analyze cleanly on checkout. Catch-all arms were added to
`default_api_error_handler.dart` and `asynvalue_easy_when.dart:167` to fix it.

Pin the SDK and commit the lockfile before doing any further work here.

Also note `otpless_flutter: 2.1.6` is declared in `pubspec.yaml` and **never
imported** anywhere in `lib/`.

## flutter analyze

Run with FVM 3.24.5 (`fvm spawn 3.24.5 analyze`):

| | before | after |
|---|---|---|
| errors | 2 | **0** |
| warnings | 8 | 8 |
| info | 96 | 96 |
| **total** | **106** | **104** |

Both errors were the `non_exhaustive_switch_statement` failures described above.
The remaining 8 warnings and 96 infos are pre-existing and unrelated — mostly
`prefer_const_constructors`, three unused imports in `main.dart`, unused
`credential` locals, and `avoid_print`.

## Recommendation

Decide what this repository is for before writing more code. As it stands it is a
starter template plus three auth screens branded for a different product, with
four placeholder routes, a dead networking layer, and no domain model of any
kind. If "pharmadeal" is a real product, none of it has been built yet.

If work does continue, the order should be: pin the toolchain and commit the
lockfile, obscure the password fields and stop holding passwords in global
state, add a real auth gate, then design the domain.

## Running it

```sh
fvm spawn 3.24.5 pub get
fvm spawn 3.24.5 run --flavor development --target lib/main_development.dart
```
