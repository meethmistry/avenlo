# Avenlo Project Overview

**Repository:** `D:\AVENLO\App\avenlo`  
**Refactor branch:** `refactor/code-structure-tokens`  
**Current HEAD:** `13b1369` (`chore(tokens): remove unused tokens and fix stale tab comment`)  
**Document date:** 2026-12-28

Avenlo is a Flutter/Dart personal-finance app built around multiple wallets, income/expense transactions, wallet-to-wallet transfers, credit-card accounting, categories, and a design-token-driven UI. This refactor changed code structure and token usage only; it was intended to preserve every screen, calculation, stored value, key, and interaction exactly as it was before the refactor.

---

## 1. Product and feature scope

### Active, user-facing flows

| Area | What exists today |
|---|---|
| Splash / onboarding | Animated splash with a fixed hold and a three-page onboarding flow; completion is persisted. |
| Main shell | Four swipeable tabs inside `MainScreen`: Overview, Transactions, Wallets, and Insights; custom bottom navigation and exit confirmation. |
| Overview | Financial dashboard summaries, wallet overview, quick actions, and links into settings/transactions/transfers. |
| Wallets | Wallet list, search/filter/sort sheet, wallet details for cash/asset and credit-card wallets, add/edit form with icon/color pickers, wallet activity, credit limit/available credit, and wallet deletion/history dialogs. |
| Transactions | Transaction list, detail, add/edit form, delete dialog, categories, payment methods, optional credit-card purchase summary, and transaction-date filtering. |
| Transfers | Transfer detail, add/edit form, currency-mismatch handling, wallet selection, credit-card payment summary, and delete flow. |
| Settings | Appearance/theme selection, currency entry points, and app settings backed by the settings repository. |
| Currency | First-run mandatory currency selection dialog, currency picker, formatting/parsing helpers, and currency symbol chips. |

### Supporting, partial, or unwired modules

These remain in the tree as they were before the refactor; they were intentionally not removed or changed.

| Module | Current state |
|---|---|
| `categories` | Data/cubit support consumed by transactions. |
| `insights` | Placeholder tab page. |
| `notifications` | Repository + cubit/state + placeholder page; route exists, no active UI consumer beyond the placeholder. |
| `calculators` | Placeholder page + history repository; no active UI flow. |
| `budgets` | Model, repository, cubit/state; no page. |
| `savings` | Model, repository, cubit/state; no page. |
| `recurring` | Model, repository, cubit/state, and `RecurrenceCalculator` domain logic; no page. |
| `categories` data-only helpers | `attachments`, `audit`, `backup`, `reports`, and `tags` have model/repository code only. |

All 15 repositories and 12 cubits remain registered in `app.dart`, including unwired modules.

---

## 2. Repository layout

```text
lib/
  main.dart
  app/
    app.dart                  # Composition root: DB-backed repositories, cubits, MaterialApp.router
    bootstrap.dart            # Portrait lock, AppSize init, database init, HydratedBloc storage
    router/
      app_routes.dart         # Route path constants/helpers
      app_router.dart         # GoRouter table
      app_transitions.dart    # Fade/slide page transitions
  core/
    constants/                # AppStrings, AppDim, AppInsets, AppMotion, AppAssets
    database/
      app_database.dart       # Single SQLite connection; FFI on Windows/Linux
      database_migrations.dart
      schema/
        database_schema_v1.dart  # Tables, triggers, views
        database_schema_v2.dart  # Credit limit + updated balance view
      validation/iso_currency_codes.dart
    extensions/context_ext.dart
    finance/finance_math.dart # Integer-safe financial calculations
    theme/                    # AppColors, AppPalette, AppTextStyle, AppTheme
    utils/                    # Date formats, date bounds, focus, AppSize, ID generator
    widgets/                  # Shared widget kit (buttons, cards, dialogs, fields, pickers, ...)
  shared/
    appearance/cubit/theme_cubit.dart
    currency/                 # Currency model/cubit/amount utils/picker widgets
    finance/                  # Shared financial widgets/model helpers
      credit_utilization.dart
      currency_section_header.dart
      payment_method_label.dart
      wallet_activity.dart
      wallet_activity_filters.dart
      wallet_activity_list.dart
      wallet_option_tile.dart
      wallet_picker_sheet.dart
      wallet_visuals.dart
    refresh/financial_refresh.dart
  features/
    <feature>/
      data/models/, data/repositories/
      domain/                 # Used by recurring
      presentation/cubit/, pages/, widgets/
```

Current size: **163 Dart files / ~22,052 lines** under `lib/`, and **24 Dart test files / ~13,521 lines** under `test/`.

Feature folders by file count after the split:

```text
attachments 2   audit 2        backup 2      budgets 4       calculators 3
categories 4    insights 1     notifications 5 onboarding 5   overview 1
recurring 5     reports 2      savings 4     settings 9      shell 2
splash 2        tags 2         transactions 10 transfers 9    wallets 27
```

---

## 3. Architecture and startup

```mermaid
flowchart TD
    Main[main.dart] --> Bootstrap[bootstrap]
    Bootstrap --> Size[AppSize.init]
    Bootstrap --> DB[AppDatabase.init]
    Bootstrap --> Storage[HydratedBloc.storage]
    Bootstrap --> App[AvenloApp]
    App --> Repos[MultiRepositoryProvider]
    Repos --> Cubits[MultiBlocProvider]
    Cubits --> Router[MaterialApp.router]
    Router --> GoRouter[AppRouter]
    GoRouter --> Pages[Feature pages / dialogs / sheets]
    Pages --> Cubits
    Cubits --> Repos
    Repos --> Sqflite[(SQLite avenlo.db)]
    Pages --> CoreWidgets[core/widgets + shared widgets]
```

### Startup sequence

1. `main.dart` calls `bootstrap()`.
2. `bootstrap.dart` initializes bindings, `AppSize`, portrait-only orientation, `AppDatabase.instance`, and `HydratedBloc.storage` in the app documents directory.
3. `AvenloApp` updates `AppSize` from the view metrics, creates the database-backed repositories, and registers all cubits.
4. `MaterialApp.router` uses `AppRouter.router`, light/dark `AppTheme` definitions, and the persisted `ThemeCubit` mode. Text scaling is clamped to `AppDim.textScaleMin`/`AppDim.textScaleMax`.
5. `SplashPage` delays for `AppMotion.splashHold`, then routes to onboarding or home based on persisted `OnboardingCubit` state.

### State management

- **Blocs/Cubits:** `flutter_bloc`; hydrated persistence for theme, selected currency, and onboarding completion.
- **Repositories:** one SQLite-backed repository per feature, injected through `RepositoryProvider`.
- **Navigation:** `go_router` with route constants in `AppRoutes`; the four main tabs are a `PageView` inside `MainScreen`, not separate routes.
- **Errors:** cubits/states and pages currently carry string error messages; see the pre-existing risks below.

---

## 4. Data layer and financial rules

### SQLite schema (version 2)

- File: `avenlo.db`; `PRAGMA foreign_keys = ON`.
- 18 tables: `wallets`, `categories`, `recurring_transactions`, `transactions`, `transfers`, `budgets`, `budget_categories`, `savings_goals`, `savings_contributions`, `attachments`, `tags`, `transaction_tags`, `notifications`, `app_settings`, `audit_logs`, `backup_history`, `calculator_history`, `saved_reports`.
- Integrity triggers validate inserts/updates and protect wallet history/savings contribution deletes.
- Views: `v_wallet_balances`, `v_transaction_totals`, `v_budget_spending`, `v_savings_goal_progress`.
- Schema v2 adds `wallets.credit_limit` and replaces `v_wallet_balances` to expose `available_credit`.
- Migrations live in `DatabaseMigrations`; opening a database newer than the current schema throws `Unsupported database version`.

### Money and calculations

- Monetary values are stored as **integer minor units**; percentage/ratio calculations avoid floating-point drift where possible.
- `FinanceMath` defines:
  - asset balance = opening + income - expenses + incoming transfers - outgoing transfers;
  - credit-card liability balance = opening + expenses - income + outgoing transfers - incoming transfers;
  - available credit = limit - outstanding;
  - utilization/available ratios and percentages, over-limit detection, budget remaining/percentage, savings progress/rate, and basis-point rounding.
- `currency_amount.dart` handles decimal parsing to minor units, formatting via `Currency`, editable plain-decimal output, and code-based formatting.
- `AppDateBounds` centralizes picker and query boundaries:
  - earliest selectable date: `DateTime(2000)`;
  - fixed picker upper bound: `DateTime(2100)`;
  - rolling activity-range upper bound: December 31 of `now.year + 5` (kept intentionally separate from the fixed bound);
  - day boundaries: start `00:00:00.000`, end `23:59:59.999`.

### Refactor safety rule

The backup/restore anchor for the refactor was the originally supplied `lib/core/utils/app_date_formats.dart`, restored byte-for-byte before baseline. No other damaged/truncated Dart files were found in `lib/` or `test/`.

---

## 5. Key user flows

```mermaid
sequenceDiagram
    participant User
    participant Page
    participant Cubit
    participant Repo
    participant DB as SQLite

    User->>Page: Submit transaction/transfer/wallet form
    Page->>Page: Validate local fields
    Page->>Cubit: create/update action
    Cubit->>Repo: repository write
    Repo->>DB: insert/update/soft-delete
    DB-->>Repo: rows / derived balance view
    Repo-->>Cubit: result
    Cubit-->>Page: loaded/updated/error state
    Page->>Cubit: refresh related financial views as needed
    Page-->>User: navigate or show validation/error feedback
```

- **Wallet creation/edit:** amount wall checks, opening balance, inclusion in total, active toggle, asset vs credit-card type, credit limit; saves through `WalletCubit`, then refreshes dependent financial screens.
- **Transaction creation/edit:** wallet, type, amount, category, date, payment method, optional note/description; expense on a credit card may show available-credit summary. Uses `TransactionCubit`, `WalletCubit`, `CategoryCubit`.
- **Transfer creation/edit:** from/to wallets, currency compatibility, amount, date, note; credit-card destination shows payment summary. Uses `TransferCubit` and refreshes wallets/transactions.
- **Wallet details:** loads wallet, balances, activity list, and filters; credit-card wallet shows utilization/limit/available credit; filters and account actions are local presentation state.
- **Currency selection:** first-run mandatory picker if no persisted currency; selected currency drives formatting/symbols throughout the app.

---

## 6. Design system and tokens

All visual constants are intended to come from `lib/core/constants` and `lib/core/theme`:

| Family | Responsibility |
|---|---|
| `AppColors` | Raw brand/semantic/light/dark colors, wallet palettes, gradients, chart colors. |
| `AppPalette` (+ `Palette` theme extension) | Role-based light/dark palette fields plus shared alpha constants (`alphaOnGradientMuted = 0.82`, `alphaGradientShade = 0.28`, etc.). |
| `AppTextStyle` | Typography scale, named line-height constants (`lineHeightNone` through `lineHeightRelaxed`), named font-weight constants, and font-size getters (`fontSizeMicro`, `fontSizeXXS`, `fontSizeXS`, `fontSizeMeta`, `fontSizeS`). No font family is forced in the app; production leaves the platform/theme default, while golden tests set Roboto through `AppTextStyle.debugFontFamily`. |
| `AppDim` | Spacing, radii, icon/button/input/nav dimensions, responsive ratios, text-scale limits. |
| `AppInsets` / `AppGap` | Edge insets and spacing widgets, including semantic dialog/sheet/section insets, `bottomSafe(context)`, `bottomNavSafe(context)`, and `page(context)`. |
| `AppMotion` | Duration, curve, scale, and transition constants. |
| `AppStrings` | User-facing copy and helper string functions. |
| `AppAssets` | Declared asset paths. |
| `AppDateBounds` / `AppDateFormats` | Date picker limits, day boundaries, and date/time formatting. |

The refactor added semantic tokens and adopted them in the targeted UI areas; it deliberately did not restructure `app_theme.dart` or `app_palette.dart` beyond additive palette constants, and it preserved existing token scales.

---

## 7. Refactoring completed on this branch

Commit chain (oldest to newest):

```text
aa9f477 baseline: restore app date formats and capture current state
86553b0 test: add golden and safety lock tests
15913e4 refactor(tokens): name line heights, weights, alpha and spacing tokens
fb42abe refactor(dates): centralize picker bounds and day-boundary helpers
41c3480 refactor(tokens): use semantic inset tokens and safe-area page padding
5e1ab64 refactor(finance): extract shared payment method label helper
bf34e1d refactor(wallets): split wallet details widgets into dedicated files
6105927 refactor(wallets): split wallet form selectors and picker tiles into files
a8c1839 refactor(forms): split transaction and transfer form sections into widgets
d89bb63 refactor(structure): move shared finance code and onboarding cubit into shared layers
13b1369 chore(tokens): remove unused tokens and fix stale tab comment
```

### What changed

- **Guarded baseline:** restored the exact original `app_date_formats.dart`; added golden tests using real Roboto/MaterialIcons fonts (Roboto is enabled only in the golden test setup; the app keeps platform defaults), fixed in-memory seeded data, fixed sizes, light/dark themes, and `AppSize.update` per screen; added 27 behavior-lock tests for finance math, amount formatting/parsing, and date boundaries.
- **Typed style primitives:** named line heights, font weights, font sizes, and spacing additions; replaced inline numeric line heights/weights and raw font fallback values in targeted components.
- **Alpha and palette tokens:** added `alphaOnGradientMuted` and `alphaGradientShade`; reused `alphaTintDark` where identical.
- **Semantic insets:** added inset tokens and bottom safe-area/page helpers, then replaced repeated raw insets in core widgets/features while leaving deliberately different layouts untouched.
- **Date bounds:** added `AppDateBounds` and replaced duplicated hard-coded picker/query date math.
- **Shared payment label:** extracted exact duplicate payment-method label switches into `lib/shared/finance/payment_method_label.dart`.
- **File splits (same widget tree, keys, state, callbacks):**
  - wallet details widgets into `features/wallets/presentation/widgets/` (`wallet_info_card.dart`, `wallet_header.dart`, `wallet_quick_actions.dart`, `wallet_balance_details.dart`, `wallet_description.dart`, `financial_summary_card.dart`);
  - wallet form pickers into `wallet_icon_preview.dart`, `selectable_icon.dart`, `selectable_color.dart`;
  - currency picker tail into `currency_section_header.dart`, `wallet_option_tile.dart` (later moved to `shared/finance`);
  - transaction form sections into `transaction_credit_card_summary.dart`, `transaction_wallet_selector_field.dart`, `transaction_date_payment_fields.dart`;
  - transfer form sections into `transfer_currency_notice.dart`, `transfer_wallet_selector_field.dart`, `transfer_credit_card_summary.dart`.
- **Structural moves:**
  - `features/onboarding/cubit/onboarding_cubit.dart` → `features/onboarding/presentation/cubit/onboarding_cubit.dart`;
  - wallet activity model/list/filters, wallet picker/sheets/visuals, currency section header, and credit utilization → `lib/shared/finance/`;
  - `features/wallets/presentation/utils/financial_refresh.dart` → `lib/shared/refresh/financial_refresh.dart`.
  - Tests changed only import paths; golden files were never regenerated.
- **Token/string cleanup:** removed the nine unused `AppStrings` keys (`deleteWallet`, `payCreditCardBill`, `balance`, `totalIncome`, `totalExpenses`, `incomingTransfers`, `outgoingTransfers`, `availableAmount`, `openingBalanceAmount`), unused `AppDim.rAction`/`rTopCard`, `AppInsets.custom/symmetric/all`, and unused `AppMotion.expand/ambientLoop/ambientCurve/progressCurve`; corrected the stale “5 tabs” comment to 4.

### Deliberately not merged or changed

- Transaction and transfer credit-card summaries/wallet selectors remain separate because their data types, labels, and layout behavior differ.
- Transaction vs transfer delete-button settings remain as-is.
- The two amount formatters and credit-utilization layouts remain separate.
- `AppButton` destructive flag vs variant APIs remain as-is.
- Cubit `_mutate` wrappers, repositories, database files, `app_theme.dart` structure, `app_palette.dart` structure, unused spacing/text-size scale members, unwired modules/calculators, and empty/declared `assets/Icons/` remain untouched.
- Unused `AppInsets.screen/hS/hL/vS/vM/vL` and other scale members not requested for deletion were kept.

---

## 8. Verification and tests

### Commands and results at HEAD

| Check | Result |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test` | **364 tests passed** |
| `flutter test test/golden/screens_golden_test.dart` | **150 golden tests passed**, without `--update-goldens` |

### Test additions

- `test/safety/finance_math_lock_test.dart` (12): wallet asset/liability balance rules, dispatch, credit-card math/over-limit, basis-point rounding, wallet balance derived metrics, summary aggregation/currency behavior, financial summary netting, formatting boundaries.
- `test/safety/amount_format_lock_test.dart` (9): decimal parsing without float rounding, invalid/negative inputs, zero/three-decimal currencies, editable/display formatting, symbol grouping, code fallback, compact wallet-detail formatting and spacing.
- `test/safety/date_range_lock_test.dart` (6): date/time formatting, inclusive transaction/transfer query boundaries, same-day range, distinct `AppDateBounds` limits and day edges.
- `test/golden/`: in-memory `sqflite_common_ffi` database, deterministic seeded wallets/categories/transactions/transfer/timestamps, `CurrencyCubit` INR, `ThemeCubit`, `GoRouter`, real fonts from `test/golden/fonts/`, and 25 screens/states × 2 brightness values × 3 sizes (`360x690`, `375x812`, `430x932`) = **150 comparisons**.

Golden coverage includes: splash, onboarding, all four main-shell tabs, wallet details (cash and credit card), wallet form new/edit, wallet transactions, transaction detail, transaction edit form, transfer detail, transfer edit form, settings, currency picker dialog, wallet filters sheet, wallet picker sheet, wallet icon sheet, wallet color sheet, exit confirmation dialog, transaction delete dialog, wallet history delete dialog, and wallet actions popup menu.

### Baseline integrity notes

- Goldens were generated once before the refactor and then compared against after every change; they were not updated to make refactors pass.
- The `360x690` settings golden intentionally captures a pre-existing `RenderFlex overflowed by 1.2 pixels on the bottom` error from `theme_selector.dart` `_MiniTile`; the test asserts that exact known message and restores `FlutterError.onError` before image comparison.
- The two pre-existing working-tree deletions `CODE_AUDIT_REPORT.md` and `screenshot.png` were left untouched and unstaged.

---

## 9. Pre-existing bugs and risks intentionally not fixed

Per scope, section 6 audit bugs were recorded rather than fixed. Line numbers below refer to the current tree where verified; audit references may shift after refactoring.

### Correctness / data access

1. **Wallet activity filter bypass:** `WalletDetailsCubit` captures the selected filter but calls the repository with `WalletActivityFilter.all`; the loaded state re-filters in memory, hiding the query bypass and over-fetching rows.
2. **Raw exceptions exposed to users:** 27 `error.toString()` displays across cubits/pages/dialogs; SQLite/plugin details can reach the UI.
3. **Silent error swallowing:** empty `catch (_)` blocks in startup/load/refresh paths (including database/overview/transaction-detail/wallet-form/financial-refresh areas) hide partial failures.
4. **Unguarded bootstrap/startup:** database and hydrated-storage initialization failures have no user-visible recovery screen.
5. **Sequential independent loads:** wallet details, transaction detail, and transfer detail await related reads serially; transaction detail also swallows a category-fetch error.
6. **Brittle validation/error remapping:** transfer form/repository duplicate validation and match English error substrings; wallet/detail history and some repository messages are hardcoded English.
7. **Incomplete multi-write transactions:** several repositories (budgets, savings, categories, and others) do not wrap multi-write paths in SQLite transactions; validation is duplicated between forms and repositories.
8. **Repository-level history strings:** English labels/pluralization are built in `wallet_repository.dart` and translated back in list pages.
9. **Transfer/transaction validation duplication:** amount, balance, and credit-card rules remain implemented in both UI and repositories.

### State / UX / accessibility

10. **USD fallbacks:** transaction/transfer forms and wallet pages fall back to `Currency.usd` instead of showing a currency-selection state.
11. **Text scale clamps:** global `0.9–1.2` clamping and per-widget `0.85–1.1` clamps restrict accessibility scaling.
12. **Known layout risks:** fixed three-option `Row` in `theme_selector.dart` (the `360x690` settings overflow above), `resizeToAvoidBottomInset: false` in `MainScreen` while tabs contain text inputs, manual keyboard-height math in `wallet_picker_sheet.dart`, and manual `TextPainter` measurement in wallet details.
13. **Navigation/exit edge cases:** `MainScreen._moving` increments/decrements without `try/finally`, so a thrown page animation can permanently suppress swipe handling; duplicate `SystemNavigator.pop()` exit paths remain.
14. **Fixed splash delay:** splash always waits `AppMotion.splashHold` (3 seconds) regardless of readiness.
15. **Onboarding persistence is fire-and-forget:** `OnboardingCubit.complete()` is invoked without awaiting/error surfacing.
16. **Unwired features/providers:** placeholder/unwired modules and all their repositories/cubits remain registered; `attachments`, `audit`, `backup`, `reports`, `tags` have no UI.
17. **Router robustness:** no router `errorBuilder`; several paths/pushes use raw route strings instead of all `AppRoutes` helpers; invalid IDs/queries do not have a dedicated error page.
18. **Duplicate destructive API:** `AppButton` supports both a `destructive` flag and `AppButtonVariant.destructive`; transaction and transfer details use different combinations.
19. **Magic sentinel / picker complexity:** `wallet_picker_sheet.dart` uses `_addWalletSentinel` and duplicates search/filter/sort UI; icon/color picker sheets duplicate sheet scaffolding.
20. **Token/asset leftovers:** duplicate color/alpha declarations remain, `AppTheme` still has inline weights/elevation zero values, `AppAssets.logoLight`/`logoDark` point to deleted files, `assets/Icons/` is declared but empty, and some unused scale tokens/assets remain intentionally.

### Scope note

None of the above were fixed in this refactor (except that the earlier damaged `app_date_formats.dart` was restored and date boundaries were centralized without changing behavior). The golden and safety tests lock the current behavior so later fixes can be verified deliberately.

---

## 10. Manual verification list

These screens/states could not be fully covered by the automated golden baseline without changing app code or fixing pre-existing behavior:

1. **New empty transaction form** — default date is `DateTime.now()`, and the app has no injectable clock for this screen; cover manually after creating a transaction with today's default date. (Edit form is golden-covered.)
2. **New empty transfer form** — same today-date dependency; verify default date, wallet selectors, currency-mismatch notice, and credit-card destination states manually. (Edit form is golden-covered.)
3. **Settings page at `360x690`** — pre-existing 1.2 px bottom overflow in the fixed three-option theme selector; golden intentionally asserts the known overflow instead of passing as clean. Check on small devices and with larger text scales.
4. **Not in the golden matrix** — `NotificationsPage` placeholder, wallet deletion confirmation dialog, and any dialog/empty/error variants beyond the covered exit confirmation, transaction delete, wallet history delete, and wallet actions popup.
5. **Dynamic/responsive states** — large text scales, landscape, keyboard-open forms/sheets, first-run mandatory currency picker behavior on a fresh install, and real device safe-area/gesture insets should be checked manually because goldens use fixed portrait sizes/text scale 1.0.
6. **Unwired/placeholder modules** — calculators/insights/notifications and data-only modules remain outside active UI flows; verify only if they are intentionally enabled later.

---

## 11. Recommended next steps

1. Fix P0 data/error issues from the audit first: pass the activity filter into the repository, centralize error mapping, and remove raw/swallowed errors.
2. Add typed validation/domain errors and make multi-write repositories transactional.
3. Decide whether transaction/transfer detail/form duplication should become shared widgets/controllers now that structural splits are in place; preserve the intentionally different credit-card/delete/selector variants.
4. Remove or gate unwired modules/providers; resolve missing logo assets and empty asset directories.
5. Address accessibility/layout risks (text-scale clamps, theme selector overflow, keyboard-safe scaffolds) with new widget tests at narrow widths and larger text scales.
6. Keep the golden/safety suites as regression guards; add new golden cases only with deliberate review, never by regenerating the baseline to mask regressions.
