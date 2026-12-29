# Book by Broget AI app: code structure

The app follows **feature-first clean architecture** with **MVVM** in the presentation layer.
State management is **Riverpod 3** (`flutter_riverpod`). The ViewModel of a screen is a Riverpod
`Notifier` / `AsyncNotifier`; pages are `ConsumerWidget`s that `ref.watch` it.

```
lib/
  main.dart                 Entry point only: system bars, load saved data, runApp
  app/                      App level screens and wiring
    app.dart                MaterialApp, theme, toast layer
    shell/                  Bottom navigation shell (Home, Bus, Hotels, Trips, Profile)
    splash/  onboarding/  menu/
  core/                     Shared by every feature, knows nothing about any one feature
    network/dio_client.dart        the one Dio (base URL, timeouts, interceptors)
    network/interceptors/          auth (token + refresh), retry (GET only), debug log
    network/api_exception.dart     BookApiException with a kind (offline, timeout, unauthorized...)
    network/book_api.dart          typed calls on top of Dio (auth, flights, tickets, getJson/postJson)
    theme/                  Colours, text styles, page transitions, motion widgets
    layout/                 Responsive sizes
    navigation/             Global navigator key
    utils/                  Pure helpers: safe JSON readers, friendlyError()
    state/                  Riverpod helpers: cacheFor(), noAutoRetry, isFirstLoad, signedInProvider
    widgets/                Reusable UI: EmptyState, cards, buttons, toasts, travel_ui
  features/
    <feature>/
      data/
        models/             Plain data classes + fromJson
        repositories/       The only place that calls the API. Exposed as a Provider (e.g. busRepositoryProvider)
      domain/               Business rules, pure Dart (prices, limits, formatting)
      presentation/
        pages/              Screens. Draw state, forward taps. No API calls.
        viewmodels/         Riverpod providers + Notifiers: screen state and actions
        widgets/            Pieces of this feature's screens (cards, rows, sheets, skeletons)
```

Features: `auth`, `profile`, `home`, `flights`, `bus`, `hotels`, `bookings`.

## Rules

1. **Page → Provider (ViewModel) → Repository → API.** A page with a provider never calls the API itself.
2. Search results use `AsyncNotifierProvider.autoDispose.family` keyed by the search (a record or a class with `==`),
   and call `ref.cacheFor(searchCacheTime)`. Opening the same search again within 5 minutes shows it instantly.
3. Session-wide data (bus routes, the bus search form, liked hotels) uses a provider without `autoDispose`,
   so it survives tab switches and never reloads by itself. Pull to refresh calls `ref.refresh(provider.future)`.
4. Loading: draw skeletons only on the first load (`value.isFirstLoad`). A refresh keeps the old data on screen.
5. Errors: `retry: noAutoRetry`, then `EmptyState.error(error, onRetry: ...)`. Never show raw exception text;
   use `friendlyError(e)` for toasts too.
6. Empty: always say why it is empty and offer the next step (clear filters, next day, change search).
7. State classes are immutable (`copyWith`). Filters live in their own provider and are applied in a derived
   `visible...Provider`, so the list and the filters stay separate.
8. Short lived UI state (an open sheet, a text controller, the selected day in a strip) can stay in the page.
9. Widgets used by one screen go in that feature's `presentation/widgets/`. Widgets used by several features go in `core/widgets/`.
10. `domain/` has no Flutter imports. Import with `package:broget_book/...` paths, never relative `../`.

## Screens and their state

| Screen | Provider(s) |
| --- | --- |
| Flight results | `flightResultsProvider(query)`, `flightNonStopProvider`, `visibleFlightsProvider` |
| Buses tab | `busSearchFormProvider`, `busRoutesProvider` |
| Bus results | `busResultsProvider(query)`, `busFiltersProvider(route)`, `visibleBusesProvider` |
| My bus trips | `busTripsProvider` (reloads on login through `signedInProvider`) |
| Hotel results and detail | `hotelResultsProvider(search)`, `hotelFiltersProvider`, `visibleHotelsProvider`, `likedHotelsProvider` |

Booking and payment screens (bus seats, bus checkout and ticket, flight review and payment, login, profile)
still keep their state in the page. Move them to providers the same way when they are next changed.

## Adding a screen

1. Model in `data/models`, fetch in `data/repositories` and expose a repository Provider.
2. A Notifier and its provider in `presentation/viewmodels`.
3. A `ConsumerWidget` page in `presentation/pages`, pieces in `presentation/widgets`.
4. Test the provider with `ProviderContainer(overrides: [...])` in `test/viewmodels/`.

## Tests

`flutter test` runs widget flows (`test/travel_flows_test.dart`) and provider tests with fake repositories (`test/viewmodels/`).

## Booking screens design kit

`lib/core/widgets/booking_ui.dart` holds the pieces every booking step uses, so spacing and look stay equal:

- `Space`: one spacing scale (4, 8, 12, 16, 24). Page and card padding is 16, gap between sections is 16.
- `BookingSteps`: step bar under the app bar (bus: Seats, Details, Ticket; flights: `flightSteps`).
- `BookSection`, `FareLine`, `SectionDivider`, `BookNotice`, `BookBottomBar`, `RouteLabel`, `InitialsAvatar`, `SecondaryButton`, `StaggeredColumn`.
- `bookInputDecoration` / `bookInputText`: the one text field style.

Toasts: use `BookToasts.success/error/info` (or `showBookToast`). Never use `SnackBar`. The toast layer sits above the Navigator, so it must not contain widgets that need an Overlay (such as `Tooltip`).

Screenshots without a device: `flutter test test/_shots --dart-define=SHOTS=<out dir> --dart-define=FONTS=<dir with Poppins-*.ttf>`. It is skipped in a normal `flutter test`.

## Network (Dio)

- All calls go through `BookApi` (`bookApiProvider`), which wraps the Dio from `buildBookDio()`.
- Pass `auth: true` for traveller calls. `AuthInterceptor` adds the bearer token. When the 15 minute access token
  expires (401) it calls `/book/auth/refresh` once (a `QueuedInterceptor`, so parallel calls share one refresh),
  saves the new pair in `ProfileStore` and replays the call. If the server refuses the refresh token the session
  ends (`ProfileStore.endSession`), the profile stays, and the screen shows a sign in prompt.
- `RetryInterceptor` retries GET twice after a dropped connection, timeout or 502/503/504. POST is never repeated
  (checkout, hold and payment must not run twice).
- Debug builds print one line per call (`[api] GET /path -> 200 120ms`). Headers, bodies and tokens are never logged.
- Errors: every failure becomes `BookApiException` with a readable message and a `kind`. Use `friendlyError(e)` in UI.
- Cancel: providers get a token from `ref.cancelOnDispose()` so a replaced or abandoned search stops downloading.
- Tests: `test/network/book_api_test.dart` drives the real interceptors through a fake `HttpClientAdapter`.
  `flutter test test/_live --dart-define=LIVE=true` runs a read-only check against the live API.

## App flow and extra screens

- `app/splash/` brand splash (about 2s), then `app/onboarding/` on first launch only (`FirstRun` in `core/config/app_info.dart`), then `BookShell`.
- `features/support/` Help and support: email, quick links, FAQs.
- `features/notifications/` Trip updates: upcoming saved bookings with a countdown. The home bell shows a dot only when a trip is coming up.
- `features/auth/.../change_password_page.dart` calls `BookApi.changePassword` (`/book/auth/change-password`).
- App version and support email live in `core/config/app_info.dart`. Keep `appVersion` in step with `pubspec.yaml`.
