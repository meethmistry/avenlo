# Avenlo

A personal finance app built with Flutter. This repository uses a **feature-first** folder structure with **BLoC / Cubit** state management, a shared design system, and hydrated local storage for user preferences.

## Tech stack

| Package | Purpose |
| --- | --- |
| `flutter_bloc` | State management (Cubit / Bloc) |
| `hydrated_bloc` | Automatic persistence for theme and currency |
| `go_router` | Navigation |
| `intl` | Currency formatting |
| `path_provider` | Storage directory for `HydratedStorage` |

## Folder structure

```text
lib/
├── main.dart                         # Entry point: bootstrap() -> runApp(AvenloApp)
│
├── app/                              # App-level wiring only
│   ├── app.dart                      # AvenloApp + global BlocProviders + MaterialApp
│   ├── bootstrap.dart                # AppSize, orientation, HydratedBloc storage setup
│   └── router/
│       ├── app_router.dart           # GoRouter routes
│       ├── app_routes.dart           # Route path constants
│       └── app_transitions.dart      # Reusable page transitions
│
├── core/                             # Shared across the whole app (no feature logic)
│   ├── constants/
│   │   ├── app_assets.dart           # Asset paths
│   │   ├── app_dimensions.dart       # AppDim: spacing, radius, icon/component sizes
│   │   ├── app_insets.dart           # AppInsets + AppGap
│   │   └── app_strings.dart          # AppStrings
│   ├── extensions/
│   │   └── context_ext.dart          # context.colors / context.text / context.isDark
│   ├── theme/
│   │   ├── app_colors.dart           # Raw color values
│   │   ├── app_palette.dart          # Theme-aware AppPalette extension
│   │   ├── app_text_style.dart       # Text styles
│   │   └── app_theme.dart            # Light / dark ThemeData
│   ├── utils/
│   │   └── app_size.dart             # Responsive scaling (AppSize.w/h/sp/wp/hp)
│   └── widgets/                      # Reusable design-system widgets
│       ├── app_button.dart           # AppButton.filled / outlined / text
│       ├── app_icon_badge.dart       # AppIconBadge (square or circle)
│       ├── app_text_field.dart       # Fully customizable AppTextField
│       ├── keep_alive_page.dart      # KeepAlivePage for bottom-nav tabs
│       └── placeholder_page.dart     # PlaceholderPage for unfinished tabs
│
├── shared/                           # App-wide domain/state used by multiple features
│   ├── appearance/
│   │   └── cubit/
│   │       └── theme_cubit.dart      # Hydrated ThemeMode (system / light / dark)
│   └── currency/
│       ├── cubit/
│       │   └── currency_cubit.dart   # Hydrated Currency? (null until selected)
│       ├── model/
│       │   └── currency_model.dart   # Currency model + currency list + formatting
│       └── widgets/
│           ├── currency_picker_dialog.dart # Mandatory / optional picker dialog
│           └── currency_symbol_chip.dart   # Reusable symbol badge
│
└── features/                         # One folder per feature
    ├── splash/
    │   └── presentation/
    │       ├── cubit/splash_cubit.dart
    │       └── pages/splash_page.dart
    │
    ├── shell/                        # Bottom navigation + 4-tab PageView shell
    │   └── presentation/
    │       ├── pages/main_screen.dart
    │       └── widgets/app_bottom_nav.dart
    │
    ├── overview/                     # Overview (Home) tab
    │   └── presentation/pages/overview_page.dart
    │                                 # Currency guard + placeholder (Settings button in AppBar)
    │
    ├── settings/
    │   └── presentation/
    │       ├── pages/settings_page.dart
    │       └── widgets/
    │           ├── settings_group.dart
    │           ├── settings_section.dart
    │           ├── settings_tile.dart
    │           └── theme_selector.dart
    │
    ├── transactions/
    │   └── presentation/pages/transactions_page.dart
    ├── insights/
    │   └── presentation/pages/insights_page.dart
    └── calculators/
        └── presentation/pages/calculators_page.dart
```

### Layer rules

- **`app/`** — only app-level composition: providers, router, startup/bootstrap.
- **`core/`** — design tokens, theme, helpers, and reusable widgets. It must not import any feature.
- **`shared/`** — cross-feature state/domain (theme, currency). Features may depend on `shared/` and `core/`.
- **`features/<name>/`** — self-contained feature:
  - `data/` — models and repositories (add when real data exists).
  - `presentation/cubit/` — Cubit + immutable state.
  - `presentation/pages/` — screen-level widgets.
  - `presentation/widgets/` — widgets used only by that feature.

Only working features are kept in the app right now:

- **Tabs** — Overview, Transactions, Insights and Calculators show `PlaceholderPage` until real features are built. Overview additionally handles the mandatory currency selection and keeps the Settings entry point.
- **Settings** — only the two working sections are present: **Appearance** (theme selector) and **General → Currency** (currency picker).

## State management (BLoC / Cubit)

### Global state (provided in `app/app.dart`)

| Cubit | State | Persistence |
| --- | --- | --- |
| `ThemeCubit` | `ThemeMode` (default `ThemeMode.system`) | `HydratedCubit` |
| `CurrencyCubit` | `Currency?` (default `null` until the user selects one) | `HydratedCubit` |

Both are hydrated automatically, so the selected theme and currency survive app restarts.

### Feature state

- `SplashCubit` — controls the splash loading duration and emits `ready`.
- `MainScreen` keeps only ephemeral UI state (current tab index / page animation) locally.
- Settings uses `ThemeCubit` for appearance and `CurrencyCubit` for the selected currency.

### Data flow

```text
Repository (mock/database)
        │
        ▼
   Cubit / Bloc  ──emits──▶  Immutable State
        │
        ▼
 BlocBuilder / BlocListener
        │
        ▼
 Page -> feature widgets (props in, callbacks out)
```

Keep business logic in cubits/repositories, not in widgets. Use `context.read<T>()` for actions and `BlocBuilder` / `BlocListener` / `context.watch<T>()` for UI updates.

## Currency selection flow

`CurrencyCubit` is a `HydratedCubit<Currency?>` and starts as `null` when nothing is stored.

1. When the app opens the **Overview** tab, `OverviewPage` checks `CurrencyCubit.state` after the first frame.
2. If the state is `null`, it opens `showCurrencyDialog(context, mandatory: true)`:
   - `barrierDismissible: false`
   - `PopScope(canPop: false)` (back button is blocked)
   - no close button — only **Apply** is shown
   - the user must confirm a currency before the rest of the app is usable
3. Applying calls `CurrencyCubit.setCurrency(...)`, which persists `{"code": "<ISO code>"}` through `HydratedBloc` (same mechanism as the theme).
4. If the currency somehow becomes `null` again, the `BlocListener` on `OverviewPage` reopens the mandatory dialog.
5. From **Settings → Currency**, the same dialog opens in optional mode (close icon / barrier dismissal allowed; the footer only has the Apply button). If the currency is somehow still `null` there, it falls back to mandatory mode.

To test the first-run flow again, clear the app's local storage / reinstall the app.

## Reusable widgets

Prefer these over raw Flutter widgets so spacing, radius, colors, and behavior stay consistent:

| Widget | Usage |
| --- | --- |
| `AppButton.filled / outlined / text` | Buttons with `isLoading`, `icon`, `destructive`, `fullWidth`, `height` |
| `AppTextField` | Fully customizable input: icons, prefix/suffix, padding, fills, borders, radius, validation, formatters, decoration override |
| `AppIconBadge` | Icon inside a rounded square or circle |
| `KeepAlivePage` | Keeps a tab alive inside `PageView` |
| `PlaceholderPage` | Consistent "coming soon" body for unfinished tabs |
| `CurrencySymbolChip` | Circular currency symbol badge |

## Design tokens (do not hardcode)

- Colors: `context.colors.*` (`AppPalette`), raw values in `AppColors` only.
- Typography: `context.text.*` (`TextTheme` built from `AppTextStyle`).
- Spacing / radius / sizes: `AppDim`, `AppInsets`, `AppGap`.
- Responsive scaling: `AppSize.w/h/sp/wp/hp`.
- Strings / assets: `AppStrings`, `AppAssets`.

Feature widgets should never introduce new raw colors, font sizes, paddings, or asset paths.

## Adding a new feature

```text
features/<feature>/
├── data/
│   ├── models/
│   └── repositories/
└── presentation/
    ├── cubit/
    │   ├── <feature>_cubit.dart
    │   └── <feature>_state.dart
    ├── pages/
    └── widgets/
```

1. Add models + repository under `data/`.
2. Add `<Feature>Cubit` and immutable state under `presentation/cubit/`.
3. Build the page under `presentation/pages/` and provide the cubit with `BlocProvider`.
4. Add the route in `app/router/` if it is a pushed screen, or a tab in `features/shell/`.
5. Reuse `core/widgets/` and design tokens.

## Testing

```text
test/
├── helpers/in_memory_storage.dart
├── shared/currency/
│   ├── currency_cubit_test.dart
│   └── currency_picker_dialog_test.dart
└── features/overview/
    └── overview_page_test.dart
```

Commands:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

The tests cover hydrated currency persistence, the mandatory first-run currency dialog on Overview, and the optional settings dialog.
