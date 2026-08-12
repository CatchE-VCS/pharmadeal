# CLAUDE.md — pharmadeal

## Read this first

Unfinished prototype. Read `README.md` before changing anything.

**Despite the name, this is not a pharmacy application.** It is a Riverpod /
auto_route / Dio / Hive starter template with one real feature: three Firebase
email/password auth screens, branded **"GOVIND - MARKET"**. There is no cart, no
orders, no prescriptions, no addresses, no payment and no catalogue, and **no PHI
or health data is collected anywhere** — a search for
`prescription|medical|health|patient|doctor|rx|pharmacy` across `lib/` returns
zero matches. Say so explicitly if asked about exposure; it is a meaningful bound.

## Facts that are easy to get wrong

- **The app makes zero HTTP requests.** `dio_client_provider.dart:17` points at
  `https://randomuser.me/api/` (template default), and `dioProvider` has no
  consumer that performs a request — its only non-test reference is
  `ref.invalidate(dioProvider)` at `no_internet_widget.dart:73`. The whole dio
  layer is dead code. It has never contacted `pharmadeal-backend`.
- **Four of eight routes are `Placeholder()`** — `/onboarding`, `/dashboard`,
  `/mainpage` and the `*` not-found route. Router at `lib/core/router/router.dart:9-43`.
- **There is no auth gate.** Login only `debugPrint`s (`login_page.dart:172`).
  No `authStateChanges`, no `currentUser`, no session persistence, nothing
  guarding `/dashboard` or `/mainpage`. Do not assume a logged-in state exists.
- **The branding is "GOVIND - MARKET"**, at `splash_page.dart:26,35`,
  `auth_page.dart:31,40`, `login_page.dart:31,40`, `signup_page.dart:31,40`.

## Do not undo these

`lib/shared/api_client/dio/bad_certificate_fixer.dart` is gated on
`kDebugMode && !kIsWeb`. Previously `!kIsWeb` alone, with the call site at
`dio_client_provider.dart:56` sitting outside that file's `if (kDebugMode)` block
— so release builds accepted any certificate from any host. Never widen this gate;
pin a specific certificate instead if staging needs one.

`lib/shared/api_client/dio/default_api_error_handler.dart` now calls
`handler.next(err)`. It previously called `handler.resolve(Response(...))` for
every `DioExceptionType` with no `statusCode`, so every failure — including
`badCertificate` — reached callers as a success. Do not restore `resolve`; it
would re-mask the certificate errors the gate above is meant to surface.

## Known-unfixed issues

Documented in `README.md`, deliberately left in place. Do not fix these
opportunistically as part of unrelated work — raise them:

- Password fields are not obscured (`login_page.dart:97-129`,
  `signup_page.dart:96-128`); no `obscureText` anywhere in the repo, and the eye
  icon is a static `Icon` with no `onPressed`.
- Passwords live in plaintext global `StateProvider`s for the app's lifetime
  (`features/auth/providers/user_controller.dart:5,7`), written per keystroke,
  never cleared, and visible to the Riverpod/Talker observer.
- `lib/firebase_options.dart` and `android/app/google-services.json` are
  committed with live API keys. Never print those values.

## Toolchain — builds are not reproducible

No `.fvmrc`, no `flutter:` SDK constraint in `pubspec.yaml` (only
`sdk: ">=3.0.0 <4.0.0"`), and `pubspec.lock` is gitignored (`.gitignore:44`) and
absent from disk.

This already caused breakage: `dio: ^5.5.0+1` now resolves to 5.11.0, which added
a `transformTimeout` enum member and turned two exhaustive switches into compile
errors. Catch-all arms were added to `default_api_error_handler.dart` and
`asynvalue_easy_when.dart:167`. **Keep those catch-alls** — removing them
reintroduces the breakage on the next dio minor.

Use `fvm spawn 3.24.5` (there is no local pin, so the version must be given
explicitly):

```sh
fvm spawn 3.24.5 pub get
fvm spawn 3.24.5 analyze
```

Baseline: **0 errors, 8 warnings, 96 infos (104 issues).** If you see 2 errors,
you are on a checkout without the catch-all arms.
