# Agent app (CIBIL Broget AI): architecture

Flutter app for agents: customers, CIBIL checks, wallet (Razorpay) and KYC.

## Folders

```
lib/
  main.dart                  ProviderScope + BerogetAgentApp
  app/                       app.dart (theme, splash or login or desk), shell/ (tabs), menu/, splash/
  core/
    config/app_info.dart     appVersion (keep in step with pubspec)
    network/                 Dio client, ApiException, interceptors/, api.dart (barrel)
    state/                   AgentStore, desk models, Riverpod providers
    theme/colors.dart        brand colours, deskShadow, deskHeaderGradient
    utils/                   formatters (inr, dates, masking), payment launcher
    widgets/                 ui.dart (barrel), cibil_gauge, desk_widgets, desk_nav, toast
  features/<feature>/
    data/                    <feature>_api.dart: models + calls (auth, cibil, customers, kyc, wallet)
    presentation/pages/      one screen per file
    presentation/widgets/    pieces used by that feature's screens
```

Features: account, alerts, auth, cibil, customers, home, kyc, loans, support, wallet.

## State (Riverpod)

- `agentStoreProvider` (`core/state/providers.dart`) holds the desk: profile, customers, checks, wallet, notices.
- In `build` use `ref.watch(agentStoreProvider)`; in callbacks use `ref.read(agentStoreProvider)`.
- Small slices (`signedInProvider`, `unreadNoticesProvider`, `walletBalanceProvider`, `lowBalanceProvider`, `checkChargeProvider`) rebuild only when their value changes. Use `ref.watch(agentStoreProvider.select(...))` for others.
- Tests override the store: `ProviderScope(overrides: [agentStoreProvider.overrideWith((ref) => store)])`.

## Network (Dio)

- `AgentApi.instance` is the one client (`core/network/api_client.dart`). Feature APIs call `getList`, `getMap`, `post`, `patch`, `delete`, `getBytes`.
- `AuthInterceptor`: the access token lives 15 minutes. On 401 it calls `POST /auth/refresh` once, saves the new pair in `AgentStore` and replays the call. If the server refuses the refresh, the agent is signed out with "Session ended".
- `RetryInterceptor`: retries GET only (dropped connection, 502/503/504). POSTs are never repeated, so a CIBIL pull or a top-up can not charge twice.
- `AgentLogInterceptor`: debug builds only, method + path + status. No headers, bodies, tokens, PAN or mobile.
- Every failure is an `ApiException` with a safe `message` and a `kind` (offline, timeout, unauthorized, server, badRequest).
- CIBIL request timeout is 100 s (the bureau can be slow). Base URL can be overridden with `--dart-define=API_BASE=...`.

## Look

- Cards: white, light border, `deskShadow`. Hero cards: `deskHeaderGradient` + `deskShadowLift`.
- Every AppBar uses `flexibleSpace: const DeskAppBarBackground()` with white title and light status bar.
- No em or en dashes in UI text.

## Tests

- `flutter test` runs widget tests and `test/network/` (refresh, no POST retry, GET retry, messages, PDF download).
- Screenshots: `flutter test test/_shots --dart-define=SHOTS=<dir> [--dart-define=ONLY=home,cibil]`.
