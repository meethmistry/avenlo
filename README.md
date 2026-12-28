# Avenlo

A personal finance app built with Flutter. The repository uses a **feature-first** structure with **BLoC / Cubit** state management, a SQLite-backed data layer, `go_router` navigation, a shared design system, and hydrated local storage for user preferences.

See [`docs/PROJECT_OVERVIEW.md`](docs/PROJECT_OVERVIEW.md) for the detailed architecture, refactor history, verification baseline, and known pre-existing issues.

## Tech stack

| Package | Purpose |
| --- | --- |
| `flutter_bloc` | State management (Cubit / Bloc) |
| `hydrated_bloc` | Persistence for theme, currency, and onboarding |
| `go_router` | Navigation and page transitions |
| `sqflite` + `sqflite_common_ffi` | SQLite database (FFI on Windows/Linux) |
| `path` / `path_provider` | Database path and hydrated storage directory |
| `intl` | Currency/date formatting |
| `uuid` | ID generation |
| `flutter_launcher_icons` | Launcher icon generation (dev tool) |

## Folder structure

```text
lib/                                  # 163 Dart files
├── main.dart                         # Entry point: bootstrap() -> runApp(AvenloApp)
│
├── app/                              # App-level wiring only
│   ├── app.dart                      # AvenloApp: repositories, global cubits, MaterialApp.router
│   ├── bootstrap.dart                # AppSize, portrait lock, AppDatabase.init, HydratedStorage
│   └── router/
│       ├── app_routes.dart           # Route path constants/helpers
│       ├── app_router.dart           # GoRouter route table
│       └── app_transitions.dart      # Fade / slide transitions
│
├── core/                             # Shared across the app (no feature logic)
│   ├── constants/                    # AppStrings, AppDim, AppInsets, AppMotion, AppAssets
│   ├── database/
│   │   ├── app_database.dart         # Single SQLite connection (FFI on desktop, in-memory for tests)
│   │   ├── database_migrations.dart  # Schema create/upgrade handling
│   │   ├── schema/
│   │   │   ├── database_schema_v1.dart  # Tables, triggers, views
│   │   │   └── database_schema_v1.dart  # Complete v1 schema
│   │   └── validation/
│   │       └── iso_currency_codes.dart
│   ├── extensions/
│   │   └── context_ext.dart          # context.colors / context.text / context.isDark
│   ├── finance/
│   │   └── finance_math.dart         # Integer-safe financial calculations
│   ├── theme/                        # AppColors, AppPalette, AppTextStyle, AppTheme
│   ├── utils/                        # AppDateBounds, AppDateFormats, AppSize, focus, ID generator
│   └── widgets/                      # Reusable design-system widget kit
│
├── shared/                           # App-wide domain/state used by multiple features
│   ├── appearance/cubit/theme_cubit.dart
│   ├── currency/
│   │   ├── cubit/currency_cubit.dart
│   │   ├── model/currency_model.dart
│   │   ├── utils/currency_amount.dart
│   │   └── widgets/                  # Currency picker dialog, symbol chip
│   ├── finance/                      # Shared wallet/activity/payment widgets and helpers
│   └── refresh/                      # Cross-feature financial refresh helpers
│
└── features/                         # One folder per feature
    ├── splash/                       # Splash cubit + page
    ├── onboarding/                   # Onboarding cubit + page + slide widgets
    ├── shell/                        # MainScreen (4-tab PageView) + bottom nav
    ├── overview/                     # Overview dashboard tab
    ├── wallets/                      # List, details, form, activity, filters, credit-card UI
    ├── transactions/                 # List, details, form, credit-card summary widgets
    ├── transfers/                    # Details, form, currency notice, credit-card summary
    ├── categories/                   # Category model, repository, cubit/state
    ├── settings/                     # Settings page, theme selector, settings data/cubit
    ├── notifications/                # Model, repository, cubit/state, placeholder page
    ├── budgets/                      # Model, repository, cubit/state (no page yet)
    ├── savings/                      # Model, repository, cubit/state (no page yet)
    ├── recurring/                    # Model, repository, cubit/state, recurrence calculator
    ├── calculators/                  # Placeholder page + history repository
    ├── insights/                     # Placeholder tab page
    ├── attachments/                  # Model + repository only
    ├── audit/                        # Model + repository only
    ├── backup/                       # Model + repository only
    ├── reports/                      # Model + repository only
    └── tags/                         # Model + repository only
```

### Layer rules

- **`app/`** — only app-level composition: providers, router, startup/bootstrap.
- **`core/`** — design tokens, database, theme, helpers, and reusable widgets. It must not import any feature.
- **`shared/`** — cross-feature state/domain (appearance, currency, finance widgets, refresh). Features may depend on `shared/` and `core/`.
- **`features/<name>/`** — self-contained feature:
  - `data/models/` and `data/repositories/` — models and SQLite repositories.
  - `domain/` — pure domain logic when needed (currently `recurring`).
  - `presentation/cubit/` — Cubit + immutable state.
  - `presentation/pages/` — screen-level widgets.
  - `presentation/widgets/` — widgets used only by that feature.

## Active features

| Area | What exists today |
| --- | --- |
| Splash / onboarding | Animated splash with a fixed hold; three-page onboarding flow; completion persisted. |
| Main shell | Four swipeable tabs inside `MainScreen` (`PageView`): Overview, Transactions, Insights, Wallets. Custom bottom navigation and exit confirmation. |
| Overview | Financial dashboard summaries, wallet overview, quick actions, and links into settings/transactions/transfers. Handles the mandatory first-run currency picker. |
| Wallets | Wallet list, search/filter/sort sheet, wallet details for asset and credit-card wallets, add/edit form with icon/color pickers, activity/filter views, credit limit/available credit, deletion and history dialogs. |
| Transactions | List, detail, add/edit form, delete dialog, categories, payment methods, optional credit-card purchase summary, and date filtering. |
| Transfers | Detail, add/edit form, wallet selection, currency-mismatch notice, credit-card payment summary, and delete flow. |
| Settings | Appearance/theme selection and currency entry points. |
| Currency | First-run mandatory currency dialog, picker dialog, formatting/parsing helpers, and currency symbol chips. |

### Supporting / partial modules

- `budgets`, `savings`, `recurring` — model + repository + cubit/state exist; no UI pages yet.
- `calculators` — placeholder page + history repository.
- `insights` — placeholder tab page.
- `notifications` — repository + cubit/state + placeholder page; route exists.
- `attachments`, `audit`, `backup`, `reports`, `tags` — model + repository only.

All 15 repositories and 12 cubits are registered in `app/app.dart`, including the unwired modules.

## Startup and navigation

1. `main.dart` calls `bootstrap()`.
2. `bootstrap()` initializes bindings, `AppSize`, portrait-only orientation, `AppDatabase.instance`, and `HydratedBloc.storage` in the app documents directory.
3. `AvenloApp` registers all repositories and cubits, then builds `MaterialApp.router` with light/dark `AppTheme` and persisted `ThemeCubit` mode.
4. `SplashPage` waits for its splash hold, then routes to onboarding or home based on persisted onboarding state.
5. The four main tabs live inside `MainScreen`'s `PageView`, not in the router. Pushed screens use routes from `AppRoutes`: settings, notifications, wallets (`/wallets`, `/wallets/new`, details, edit, transactions), transactions (new, detail, edit), and transfers (new, detail, edit).

## State management

### Global state (`app/app.dart`)

| Cubit | State | Persistence |
| --- | --- | --- |
| `ThemeCubit` | `ThemeMode` (default `ThemeMode.system`) | `HydratedCubit` |
| `CurrencyCubit` | `Currency?` (default `null` until selected) | `HydratedCubit` |
| `OnboardingCubit` | Onboarding completion flag | `HydratedCubit` |
| `WalletCubit`, `CategoryCubit`, `TransactionCubit`, `TransferCubit`, `BudgetCubit`, `SavingsCubit`, `RecurringCubit`, `NotificationCubit`, `AppSettingsCubit` | Feature states | SQLite-backed repositories |

Feature-local cubits also exist for wallet details and splash. Pages generally use `BlocProvider`, `BlocBuilder`, `BlocListener`, or `context.read<T>()` / `context.watch<T>()`.

### Data flow

```text
SQLite (avenlo.db)
        │
        ▼
   Repository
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

## Database and financial rules

- Database file: `avenlo.db`; schema version **2**; `PRAGMA foreign_keys = ON`.
- Schema v1 creates 18 tables: `wallets`, `categories`, `recurring_transactions`, `transactions`, `transfers`, `budgets`, `budget_categories`, `savings_goals`, `savings_contributions`, `attachments`, `tags`, `transaction_tags`, `notifications`, `app_settings`, `audit_logs`, `backup_history`, `calculator_history`, `saved_reports`.
- Integrity triggers validate writes and protect wallet history/savings contribution deletes.
- Views: `v_wallet_balances`, `v_transaction_totals`, `v_budget_spending`, `v_savings_goal_progress`.
- Schema v2 adds `wallets.credit_limit` and updates `v_wallet_balances` to expose `available_credit`.
- `DatabaseMigrations` handles create/upgrade; opening a database newer than the current schema throws `Unsupported database version`.
- Monetary values are stored as **integer minor units**. `FinanceMath` implements asset/credit-card balance rules, available credit, utilization, budget/savings metrics, and basis-point rounding.
- `CurrencyAmount` / `currency_amount.dart` handles decimal parsing to minor units, display formatting, editable output, and formatting by currency code.
- `AppDateBounds` centralizes picker/query limits and day boundaries.

## Currency selection flow

`CurrencyCubit` is a `HydratedCubit<Currency?>` and starts as `null` when nothing is stored.

1. When **Overview** opens, it checks `CurrencyCubit.state` after the first frame.
2. If `null`, it opens `showCurrencyDialog(context, mandatory: true)`: non-dismissible barrier, blocked back navigation, no close button, only **Apply**.
3. Applying calls `CurrencyCubit.setCurrency(...)`, persisted through `HydratedBloc`.
4. If the currency becomes `null` again, the Overview `BlocListener` reopens the mandatory dialog.
5. **Settings → Currency** opens the same dialog in optional mode (close/barrier dismissal allowed); if the currency is still `null`, it falls back to mandatory mode.

## Design tokens (do not hardcode)

| Family | Responsibility |
| --- | --- |
| Colors | `context.colors.*` (`AppPalette`); raw values live in `AppColors` only. |
| Typography | `context.text.*` (`TextTheme` built from `AppTextStyle`). |
| Spacing / radius / sizes | `AppDim`, `AppInsets`, `AppGap`. |
| Responsive scaling | `AppSize.w/h/sp/wp/hp`. |
| Motion | `AppMotion` durations, curves, scales. |
| Strings / assets | `AppStrings`, `AppAssets`. |
| Dates | `AppDateBounds`, `AppDateFormats`. |

Feature widgets should not introduce new raw colors, font sizes, paddings, or asset paths.

## Reusable widgets (prefer over raw Flutter widgets)

| Widget | Usage |
| --- | --- |
| `AppButton.filled / outlined / text` | Buttons with `isLoading`, `icon`, `destructive`, `fullWidth`, `height`. |
| `AppTextField` | Customizable input: icons, prefix/suffix, padding, fills, borders, radius, validation, formatters, decoration override. |
| `AppDropdownField` / `AppSelectField` | Dropdown/select inputs. |
| `AppCard`, `AppDialog`, `AppOverlay`, `AppSnackBar` | Shared surfaces and overlays. |
| `AppIconBadge`, `AppSectionLabel`, `AppLabelValueRow` | Small UI building blocks. |
| `AppPickers` / `AppFilterPills` / `AppStateView` | Picker, filter, and empty/loading/error states. |
| `AppPageAppBar` | Consistent app bar. |
| `PlaceholderPage` | Standard "coming soon" body for unfinished modules. |
| `CurrencySymbolChip` | Circular currency symbol badge. |
| `shared/finance/*` | Shared wallet activity list/filters, wallet picker sheet, option tiles, payment method labels, credit utilization, wallet visuals. |

## Adding a new feature

```text
features/<feature>/
├── data/
│   ├── models/
│   └── repositories/
├── domain/                       # optional pure logic
└── presentation/
    ├── cubit/
    │   ├── <feature>_cubit.dart
    │   └── <feature>_state.dart
    ├── pages/
    └── widgets/
```

1. Add models and a SQLite-backed repository under `data/`. Until release, put schema changes directly in `database_schema_v1.dart` (see `AGENTS.md`). After release, add a new versioned schema + migration and update `DatabaseMigrations` / `databaseSchemaVersion`, then add migration tests.
2. Add `<Feature>Cubit` and immutable state under `presentation/cubit/`.
3. Build pages/widgets under `presentation/`, reusing `core/widgets`, `shared/` widgets, and design tokens.
4. Register the repository and (if global) the cubit in `app/app.dart`.
5. Add routes to `app_routes.dart` + `app_router.dart` for pushed screens, or wire the page into `MainScreen` for a tab.
6. Add tests under `test/features/<feature>/`; keep existing golden and safety-lock tests passing.

## Testing

```text
test/                                # 24 Dart test files
├── helpers/in_memory_storage.dart
├── core/
│   ├── database/                    # schema + migration tests
│   └── widgets/                     # form focus tests
├── features/
│   ├── insights/                    # placeholder page tests
│   ├── notifications/               # placeholder page tests
│   ├── overview/                    # page + app bar tests
│   ├── recurring/                   # recurrence calculator tests
│   └── wallets/                     # cubit, repository, widget, summary card tests
├── shared/currency/                 # cubit, amount, picker dialog tests
├── safety/                          # finance math, amount format, date range locks
├── golden/                          # golden harness + screen golden tests
├── features/credit_card_repository_test.dart
├── features/finance_repositories_test.dart
└── features/transfer_flow_test.dart
```

Commands:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Golden tests cover key screens/states across light/dark themes and multiple screen sizes. Safety-lock tests protect finance math, amount formatting/parsing, and date boundaries. The documented baseline at the refactor HEAD was `No issues found!` from `flutter analyze` and 364 passing tests (including 150 golden comparisons); re-run the commands to verify the current working tree. Preserve existing goldens/golden assertions when making structural changes rather than regenerating baselines to mask regressions.
