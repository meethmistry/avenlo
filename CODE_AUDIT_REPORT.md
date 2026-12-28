# Avenlo Flutter Code Audit Report

**Date:** 2026-12-28  
**Project:** `D:\AVENLO\App\avenlo` (Flutter / Dart; sqflite, flutter_bloc, go_router, hydrated_bloc)  
**Audit scope:** Entire `lib/` Dart tree: 143 files, 23,332 lines (line counts from Node `split(/\r?\n/)` over all files; see Appendix A). Supporting review of `pubspec.yaml`, `analysis_options.yaml`, `assets/`, and a test inventory of `test/` (19 Dart files, 11,153 lines; tests are outside the requested 143-file `lib/` scan but are counted in coverage and token-usage notes).  
**Mode:** Read-only audit. No source, test, asset, configuration, or generated file was edited, moved, or deleted. The only file created inside the repository is `CODE_AUDIT_REPORT.md`. Pre-existing working-tree changes and untracked files (`lib/core/utils/app_focus.dart`, `lib/core/widgets/app_page_app_bar.dart`, `test/core/widgets/`, and many staged/unstaged modifications) were left untouched and are included as part of the current codebase under audit.  
**Method:** Every `.dart` file under `lib/` was read in full, plus exhaustive automated scans over all 143 files (results in Appendices A-N and in the audit scratch directory `C:\Users\meetm\AppData\Local\Temp\opencode\audit\`). Token unused/count figures come from `tokens_usage.mjs` (counts references in non-definition `lib/` files with word-boundary matching), cross-checked with `rg` for internal-only references inside token definition files. Stale `usage_*.json` scratch files were not used. No generated Dart files exist in `lib/` (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`: zero matches), so nothing in `lib/` was skipped as generated. All `lib/` files are valid UTF-8; PowerShell-displayed mojibake was display-only and is not reproduced here.

**`flutter analyze` result:** `No issues found! (ran in 6.4s)` using the existing `analysis_options.yaml` (`include: package:flutter_lints/flutter.yaml`, no custom rules or excludes).

---

## 1. Summary & Score

### Overall score: **6.0 / 10**

Avenlo has a solid visual and structural foundation: centralized color, typography, motion, spacing, string, and asset constants; a substantial reusable widget kit; a feature-first folder layout; consistent Cubit/Bloc state management; and a clean analyzer result. The score is held back by four systemic problems: raw exception text is exposed to users at 27 sites while several errors are swallowed silently; the wallet-details filter is bypassed in the repository query; large blocks of financial UI, formatting, validation, and credit-utilization logic are duplicated across transaction, transfer, and wallet features; and the token system is only partially adopted while containing duplicated values and dead tokens. Several pages and build methods are very large (up to 1,261 lines and a 318-line `build`), and accessibility/responsiveness safeguards are inconsistent (text-scale clamps, a fixed 3-option row, and a non-resizing scaffold with text inputs).

A notable scope observation: 11 of 20 feature folders (`attachments`, `audit`, `backup`, `budgets`, `calculators`, `insights`, `notifications`, `recurring`, `reports`, `savings`, `tags`) have no functional UI (attachments/audit/backup/reports/tags are data-only; budgets/recurring/savings are cubit/state-only; calculators/insights/notifications are placeholder pages); 11 of 15 repositories and 5 of 12 cubits are registered in `app.dart` without a UI consumer. `categories` is a data-support module consumed by transaction forms/details without its own page.

### Category scores

| Category | Score | Rationale |
|---|---:|---|
| Architecture & folder structure | 6/10 | Feature-first folders and clear data/presentation split; but 10+ feature modules have no UI surface, cross-feature imports form cycles (`transactions` -> `transfers`/`wallets`/`categories`, `wallets` -> `transactions`/`transfers` via `financial_refresh.dart`), shared financial widgets live inside `features/wallets`, and routes are duplicated as raw strings. |
| Token system & adoption | 6/10 | Rich token definitions (`AppColors` 140, `AppPalette` 23 alpha constants + palette fields, `AppDim` 95, `AppTextStyle` 27, `AppStrings` 270, `AppMotion` 19), but many are unused, duplicate values exist across tokens, and 96 raw inset/spacing lines (plus 24 resolved multiline continuations), 63 inline style blocks, 3 raw alpha literals, and raw radius/motion arithmetic bypass the system. |
| Reusability & duplication | 5/10 | Strong shared kit (`AppButton` used in 15 files, `AppCard` 17, `AppStateView` 13, `AppTextField` 7); however transaction/transfer forms and detail pages duplicate each other almost line-for-line, credit-utilization UI and currency formatting are reimplemented, and card-payment summary/wallet-selector UI is copied. |
| State management & data layer | 5/10 | Consistent Cubit/Bloc usage, but `WalletDetailsCubit` passes the wrong filter to the repository, refreshes are sequential, 5 of 15 repositories use SQL transactions while 10 have none, validation is duplicated between forms and repositories, and several repository/domain strings are English UI copy. |
| Naming & consistency | 6/10 | Consistent `App*` naming and file naming; but `AppDim` mixes roles and raw arithmetic, comments are stale (5 tabs vs 4), route strings bypass `AppRoutes` helpers, and two destructive-button APIs are mixed. |
| Responsiveness & layout | 5/10 | Many `MediaQuery`/`LayoutBuilder`/responsive-ratio safeguards, but several 600-1,261-line pages carry 110-318-line builds, `theme_selector.dart` uses a fixed 3-option `Row`, `wallet_picker_sheet.dart` hand-computes keyboard/height constraints, and text scaling is clamped at 0.9-1.2 globally and 0.85-1.1 locally. |
| Error handling & resilience | 4/10 | 27 raw `error.toString()` leaks to UI/snackbars/error states, multiple silent `catch (_)` blocks, unguarded database/storage bootstrap before `runApp`, string-matching error remapping, and no `errorBuilder` on the router. |
| Theming, dark mode & accessibility | 6/10 | Systematic light/dark palette and semantic roles with `ThemeExtension`; but duplicated colors/aliases, raw hex/alpha handling, 11 raw `elevation: 0` values in `app_theme.dart`, global text-scale clamping (0.9-1.2), per-widget clamps (0.85-1.1), and a fixed 3-card row that can overflow with large text. |
| Testing & maintainability | 5/10 | Clean `flutter analyze`; 19 test files / 11,153 lines, but only 5 of 20 feature folders have dedicated test folders (plus 3 flat repository/flow test files under `test/features/` and 3 core test files), wallet UI tests are concentrated in `wallet_management_widget_test.dart` (5,345 lines) and `wallet_summary_card_test.dart` (1,649 lines), and there are no test files under `test/features/{transactions,transfers,settings,onboarding,shell}/`; no UI tests for transactions/transfers/settings/onboarding/shell. |

### Top 5 problems

1. **Raw exception text leaked to users and swallowed errors (High, 27 leak sites + 5 silent-swallow sites).** Cubits emit `error.toString()` and pages store/show it directly, exposing SQLite/SQL/plugin/stack details. Verified examples: `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:116`, `lib/features/wallets/presentation/pages/wallet_form_page.dart:111`, `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:113`, `lib/features/transactions/presentation/pages/transaction_form_page.dart:110`, `lib/features/transfers/presentation/pages/transfer_form_page.dart:129` (all 27 in Appendix J.1). Silent swallows include `lib/app/bootstrap.dart` (no error handling around DB/storage init), `lib/core/database/app_database.dart:45`, `lib/features/overview/presentation/pages/overview_page.dart:52`, `lib/features/wallets/presentation/utils/financial_refresh.dart:13`, `lib/features/wallets/presentation/pages/wallet_form_page.dart:128`, and `lib/features/transactions/presentation/pages/transaction_detail_page.dart:76`.

2. **Wallet-details activity filter is ignored by the repository query (High).** `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:78` captures `filter = _filter`, but the repository call at `:96-101` always passes `filter: WalletActivityFilter.all`; `WalletDetailsLoaded` stores the real `filter` (`:109`) and `wallet_details_state.dart:38-39` re-filters in memory, so the UI hides the bug while the database over-fetches every activity and the filter-specific query path is never used. The same cubit also awaits four independent reads sequentially (`:82,:88,:94,:96`), and has a raw error leak at `:116`.

3. **Financial UI, formatting, validation and domain logic are duplicated (High).** `transaction_form_page.dart:366-429` and `transfer_form_page.dart:781-843` both implement `_creditCardSummary`; wallet selectors at `transaction_form_page.dart:517-567` and `transfer_form_page.dart:683-779` duplicate each other; payment-method label switches appear at `transaction_form_page.dart:357-365` and `transaction_detail_page.dart:136-144`; `transaction_detail_page.dart` (330 lines) and `transfer_detail_page.dart` (293 lines) are near-duplicate pages; credit-utilization logic is repeated in `credit_utilization.dart`, `wallet_summary_card.dart:177-319`, `wallet_list_tile.dart:201-275`, and `wallet_details_page.dart`; currency formatting is reimplemented in `wallet_visuals.dart:159-187`; transfer balance validation is duplicated in `transfer_form_page.dart:507-533` and `transfer_repository.dart:21,38`, then remapped by string matching at `transfer_form_page.dart:590-598`; wallet/detail activity titles are built as English strings in `wallet_repository.dart:484-495` and map back to `AppStrings` in `transactions_page.dart:179-180`.

4. **Token system is bypassed, duplicated, and partly dead (High).** Unused tokens: `AppInsets` 9 of 17 (`screen`, `hS`, `hL`, `vS`, `vM`, `vL`, `custom`, `symmetric`, `all`), `AppGap` 4 of 12 (`vXS15`, `vXL`, `hXXS`, `hL`), `AppMotion` 4 of 19 (`expand`, `ambientLoop`, `ambientCurve`, `progressCurve`), `AppDim.rTopCard`, `AppTextStyle.xxl`, 2 of 6 `AppAssets` (`logoLight`, `logoDark` point to deleted files), and 10 of 270 `AppStrings` (3 of them used only in tests, 7 wholly unused). Duplicate values include `#6254E8` in 6 declarations (`app_colors.dart:13,15,29,106,119,214`), `0xFFFFFFFF` in 6 (`:10,14,21,22,34,78`), `darkBorder`/`darkProgressTrack` (`:41,75`), `lightSurfaceVariant`/`lightProgressTrack`/`lightWalletInactiveTile` (`:23,74,91`), and duplicate alpha values in `app_palette.dart` (`0.16`, `0.55`, `0.45`, `0.18`). Meanwhile 72 raw `EdgeInsets` starts + 24 core-widget inset lines + 24 resolved multiline insets, 63 inline typography overrides, raw alphas (`wallet_details_page.dart:425` = `0.82`, `wallet_picker_sheet.dart:536` = `0.16`, `wallet_visuals.dart:147` = `0.28`), and raw font fallbacks (`wallet_visuals.dart:209-211`) bypass the tokens.

5. **Oversized pages/build methods and responsive/accessibility risks (Medium-High).** Largest files: `wallet_details_page.dart` 1,261 lines, `database_schema_v1.dart` 1,152, `transfer_form_page.dart` 993, `wallet_form_page.dart` 844, `transaction_form_page.dart` 751, `app_theme.dart` 648, `wallet_picker_sheet.dart` 644, `app_palette.dart` 587, `wallet_repository.dart` 579, `app_button.dart` 518. Largest build methods: `transaction_form_page.dart:432-749` (318 lines), `wallet_picker_sheet.dart:176-441` (266), `wallet_form_page.dart:431-667` (237), `wallet_filters_sheet.dart:76-272` (197), `overview_page.dart:110-287` (178). Resilience risks: text scaling clamped globally at 0.9-1.2 (`app.dart:129-133`) and again in `overview_page.dart:159-161`, `app_bottom_nav.dart:88-90`, `wallets_page.dart:348-350`; fixed 3-option `Row` inside `IntrinsicHeight` in `theme_selector.dart:27-28`; `resizeToAvoidBottomInset: false` in `main_screen.dart:130` while tabs contain text inputs; manual keyboard height math in `wallet_picker_sheet.dart:179-194`; manual `TextPainter` height measurement in `wallet_details_page.dart:787-827`.

---

## 2. Folder Structure

### 2.1 Current structure

All 143 files and their line counts are listed in Appendix A. Directory summary (file counts in parentheses):

```text
lib/                                                  (143 files, 23,332 lines)
  main.dart                                           (1)
  app/                                                (5)
    app.dart, bootstrap.dart
    router/                                           (3: app_router.dart, app_routes.dart, app_transitions.dart)
  core/                                               (39)
    constants/                                        (5: app_assets, app_dimensions, app_insets, app_motion, app_strings)
    database/                                         (5: app_database, database_migrations, schema/database_schema_v1, schema/database_schema_v2, validation/iso_currency_codes)
    extensions/                                       (1: context_ext.dart)
    finance/                                          (1: finance_math.dart)
    theme/                                            (4: app_colors, app_palette, app_text_style, app_theme)
    utils/                                            (4: app_date_formats, app_focus, app_size, id_generator)
    widgets/                                          (19: app_button, app_card, app_dialog, app_dropdown_field, app_field_action_button, app_field_error, app_field_shell, app_filter_pills, app_icon_badge, app_label_value_row, app_overlay, app_page_app_bar, app_pickers, app_section_label, app_select_field, app_snack_bar, app_state_view, app_text_field, placeholder_page)
  shared/                                             (6)
    appearance/cubit/                                 (1: theme_cubit.dart)
    currency/                                         (cubit 1, model 1, utils 1, widgets 2)
  features/                                           (92 files across 20 features)
    attachments/ audit/ backup/ reports/ tags/       (data-only: model + repository)
    budgets/ savings/                                 (data model + repository + cubit/state; no UI)
    calculators/                                      (model + repository + PlaceholderPage)
    insights/                                         (PlaceholderPage only)
    notifications/                                    (model + repository + cubit/state + PlaceholderPage)
    recurring/                                        (domain/recurrence_calculator.dart + model + repository + cubit/state; no UI)
    categories/                                       (model + repository + cubit/state; supporting data for transactions)
    onboarding/                                       (cubit/ + presentation/pages + presentation/widgets)
    overview/                                         (presentation/pages/overview_page.dart)
    settings/                                         (data + cubit/state + page + 4 widgets; includes appearance UI)
    shell/                                            (main_screen.dart + app_bottom_nav.dart)
    splash/                                           (cubit/ + page)
    transactions/                                     (data + cubit/state + 3 pages)
    transfers/                                        (data + cubit/state + 2 pages)
    wallets/                                          (5 models + repository + 4 cubit/state files + 4 pages + utils/financial_refresh.dart + 9 widgets)
  (test/ is outside lib/: 19 Dart files, 11,153 lines; see Section 7 and Appendix B)
```

### 2.2 Structure problems (verified)

1. **Shared financial code is trapped inside the wallets feature.** `lib/features/wallets/presentation/utils/financial_refresh.dart` imports transactions and transfers cubits/states (`:4-7`), while `wallet_activity.dart`, `wallet_activity_list.dart`, `wallet_activity_filters.dart`, `wallet_picker_sheet.dart`, `wallet_visuals.dart`, `credit_utilization.dart`, and `financial_refresh.dart` are imported by transactions/transfers pages (cross-feature imports in Appendix K.1: 47 cross-feature + 13 same-feature false positives out of 60 hits). This creates cycles: `transactions -> wallets -> transactions/transfers` and `transfers -> wallets -> transactions/transfers`.
2. **Shared cross-feature modules are under-scaled.** `lib/shared/` contains only `appearance` and `currency`; shared finance widgets, validators, formatters, and refresh coordination have no shared home.
3. **Inconsistent feature layering.** Most features use `data/{models,repositories}` + `presentation/{cubit,pages,widgets}`; `onboarding` puts its cubit at `features/onboarding/cubit/onboarding_cubit.dart` instead of `presentation/cubit/`; only `recurring` has a `domain/` folder; `calculators` and `insights` have a page folder with no data/business code; 5 features are data-only (`attachments`, `audit`, `backup`, `reports`, `tags`).
4. **Inactive/unwired modules inflate the tree.** Only 5 of 20 feature folders have dedicated test folders (`insights` 1, `notifications` 1, `overview` 2, `recurring` 1, `wallets` 4 = 9 test files); 3 flat repository/flow tests (`test/features/credit_card_repository_test.dart`, `finance_repositories_test.dart`, `transfer_flow_test.dart`), 3 core tests (`test/core/database/` 2, `test/core/widgets/` 1), 3 currency tests (`test/shared/currency/`), and 1 helper (`test/helpers/in_memory_storage.dart`) make up the remaining 10 of 19 test files; see Appendix B. There are no test files under `test/features/{transactions,transfers,settings,onboarding,shell}/`. `AttachmentRepository`, `TagRepository`, `AuditLogRepository`, `BackupRepository`, `CalculatorHistoryRepository`, `SavedReportRepository`, `BudgetCubit`, `SavingsCubit`, `RecurringCubit`, `NotificationCubit`, and `AppSettingsCubit` have no consumer outside `lib/app/app.dart` provider registrations (`:50-66`, `:70-106`); placeholder pages exist for `insights`, `notifications`, and `calculators` (Appendix K.3 lists all 94 dynamic provider reads).
5. **Feature activation matrix:**

| Feature | Files | Presentation surface | Tests (featureInventory) | Verified notes |
|---|---:|---|---:|---|
| `attachments` | 2 | data only | 0 | Repository registered in `app.dart:57`; no UI consumer. |
| `audit` | 2 | data only | 0 | Repository registered in `app.dart:61`; no UI consumer. |
| `backup` | 2 | data only | 0 | Repository registered in `app.dart:62`; no UI consumer. |
| `budgets` | 4 | cubit/state only | 0 | `BudgetCubit` registered in `app.dart:89`; no page/UI consumer. |
| `calculators` | 3 | `CalculatorsPage` placeholder | 0 | Uses `PlaceholderPage`; `CalculatorHistoryRepository` registered in `app.dart:64`; no data UI. |
| `categories` | 4 | cubit/state only | 0 | Supporting data for transaction form/detail (`transaction_form_page.dart:21-23`, `transaction_detail_page.dart:18-19`). |
| `insights` | 1 | `InsightsPage` placeholder | 1 | Tab in `main_screen.dart`; 16-line page backed by `PlaceholderPage`; `AppStrings.comingSoon(AppStrings.analytics)` text. |
| `notifications` | 5 | cubit/state + placeholder page | 1 | `NotificationsPage` placeholder; `NotificationCubit` registered in `app.dart:101`; no UI consumer. |
| `onboarding` | 5 | page + 3 widgets + cubit | 0 | Used from splash/`app_router.dart`. |
| `overview` | 1 | page | 2 | Tab in `main_screen.dart`; navigates to `/settings` (`overview_page.dart:212`). |
| `recurring` | 5 | cubit/state + domain only | 1 | `RecurringCubit` registered in `app.dart:97`; no page; repository imports `TransactionRecord` (`recurring_repository.dart:3`). |
| `reports` | 2 | data only | 0 | `SavedReportRepository` registered in `app.dart:66`; no UI consumer. |
| `savings` | 4 | cubit/state only | 0 | `SavingsCubit` registered in `app.dart:93`; no UI consumer. |
| `settings` | 9 | page + 4 widgets + cubit | 0 | `SettingsPage` reachable from overview gear (`overview_page.dart:212`, route `app_router.dart:48`); `AppSettingsCubit` registered in `app.dart:105`. |
| `shell` | 2 | `MainScreen` + `AppBottomNav` | 0 | 4 swipeable tabs (insights, overview, transactions, wallets); `main_screen.dart:7-10`. |
| `splash` | 2 | cubit + page | 0 | Splash flow before onboarding/home. |
| `tags` | 2 | data only | 0 | `TagRepository` registered in `app.dart:58`; no UI consumer and not called by the transaction flow. |
| `transactions` | 7 | 3 pages + cubit/state | 0 | Tab, detail and form; imports categories, wallets, transfers, and `financial_refresh`. |
| `transfers` | 6 | 2 pages + cubit/state | 0 | Create/detail flows launched from overview/transactions/wallet details; imports wallets. |
| `wallets` | 24 | 4 pages + 9 widgets + 4 cubit/state + utils | 4 | Tab, details, form, wallet transactions; hosts shared finance widgets. |

### 2.3 Suggested structure

```text
lib/
  app/                          # composition root only
    app.dart, bootstrap.dart
    router/                     # route names + builders + redirect + errorBuilder
    providers/                  # scoped DependencyInjector / provider registration
  core/                         # framework-agnostic primitives
    constants/                  # tokens (AppColors/Palette, AppDim, AppInsets, AppGap, AppMotion, AppStrings, AppAssets)
    database/                   # connection, migrations, schemas, validators
    extensions/, finance/, theme/, utils/, widgets/
  shared/
    appearance/
    currency/                   # formatters, cubits, widgets (single formatter source)
    finance/                    # credit-utilization widget/logic, wallet selector field, credit-card summary, payment-method label, activity list/filters/date-range picker
    validation/                 # shared amount/name/transfer validators used by UI + repositories
    refresh/                    # financial_refresh.dart without feature-to-feature imports
  features/
    <feature>/
      data/{models,repositories,services}/
      domain/                   # only where real rules exist (transactions, transfers, recurring, wallets)
      presentation/{cubit,state,pages,widgets}/
  l10n/ or strings/             # if localization is planned; otherwise keep AppStrings as single source
```

Recommended moves:

- Move `lib/features/wallets/presentation/utils/financial_refresh.dart` to `lib/shared/refresh/financial_refresh.dart` (or `lib/app/refresh/`) and make it depend on cubit interfaces/state abstractions rather than four feature cubits directly.
- Move reusable financial widgets out of `features/wallets/presentation/widgets/` (`wallet_picker_sheet.dart`, `wallet_visuals.dart` formatters/parsers, `wallet_activity_list.dart`, `wallet_activity_filters.dart`, `credit_utilization.dart`) to `lib/shared/finance/`; keep only wallet-specific pages/tiles in the wallets feature.
- Move `lib/core/widgets/placeholder_page.dart` to a clearly named shared/placeholder location or fold placeholder pages into the features they serve; keep `app_page_app_bar.dart` in `core/widgets/` (already there as untracked pre-existing work).
- Normalize onboarding to `features/onboarding/presentation/cubit/onboarding_cubit.dart` (or document the exception); keep `features/recurring/domain/` as the pattern for other domain logic extracted from repositories/cubits.
- Group unwired modules (`attachments`, `audit`, `backup`, `budgets`, `calculators`, `insights`, `notifications`, `reports`, `savings`) behind a feature-activation plan: either wire UI or remove them from `app.dart` provider registration and the main tree until ready. See the provider list in `app.dart:50-66` and `:70-106`.
- Keep router helpers in `app_routes.dart` (the file already defines `walletDetails`, `transactionEdit`, `transferEdit` at `:11-23`) and use them in every `path:`/`context.push` instead of raw strings (`app_router.dart:78,91,98,123,136,159,172`; `overview_page.dart:100`).
- Put feature tests under `test/features/<feature>/` for every active feature; split the 5,345-line `wallet_management_widget_test.dart` and 1,649-line `wallet_summary_card_test.dart` into focused files.

---

## 3. Findings Table

No Critical (data-loss or security-critical) findings were verified. The tables below list every verified key finding; exhaustive occurrence lists for raw values, literals, imports, catches, build methods, and declarations are in Appendices D-N. Severity scale: High = user-visible bug/security/UX risk or major systemic duplication; Medium = maintainability/consistency risk with functional or scaling impact; Low = polish, naming, dead code, or small duplication.

### 3.1 High severity

| Severity | File:line | Current code | Problem | Suggested token/fix |
|---|---|---|---|---|
| High | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:78,96-101,109`; `lib/features/wallets/presentation/cubit/wallet_details_state.dart:38-39` | `final filter = _filter;` ... `filter: WalletActivityFilter.all,`; state stores `filter: filter`; `visibleActivities => activities.where((activity) => activity.matches(filter)).toList();` | Selected activity filter is not passed to the repository query; the cubit always requests all activity and relies on in-memory filtering, so the database over-fetches and the repository filter path is bypassed. UI appears correct because `visibleActivities` filters again. | Pass `filter: filter` to `getWalletActivities`; keep in-memory filter only if needed for paged cache; add cubit/repository test asserting the filter argument and query. |
| High | `lib/features/budgets/presentation/cubit/budget_cubit.dart:33,57`; `lib/features/categories/presentation/cubit/category_cubit.dart:32,59`; `lib/features/notifications/presentation/cubit/notification_cubit.dart:20,40`; `lib/features/recurring/presentation/cubit/recurring_cubit.dart:22,46,57`; `lib/features/savings/presentation/cubit/savings_cubit.dart:31,59`; `lib/features/settings/presentation/cubit/app_settings_cubit.dart:21,39`; `lib/features/transactions/presentation/cubit/transaction_cubit.dart:103,115`; `lib/features/transfers/presentation/cubit/transfer_cubit.dart:61,73`; `lib/features/wallets/presentation/cubit/wallet_cubit.dart:56,85,170`; `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:116` | `emit(BudgetError(error.toString()));` (representative; every cubit emits `XError(error.toString())`, with `if (!isClosed)` on `transaction_cubit.dart:115`, `transfer_cubit.dart:73`, `wallet_cubit.dart:56,170`) | Raw exception text (SQLite/plugin/runtime details) is emitted as the user-facing error state at 21 cubit sites; also defeats typed error mapping and leaks implementation details. | Map raw errors once in a shared `AppErrorMapper.userMessage(Object error)` returning `AppStrings` values (or typed error codes); log raw error; emit typed error states with safe message. |
| High | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:90`; `lib/features/transactions/presentation/pages/transaction_form_page.dart:110`; `lib/features/transfers/presentation/pages/transfer_detail_page.dart:83`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:129`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:111`; `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:113` | `_error = error.toString();` (detail pages); `if (mounted) setState(() => _generalError = error.toString());` (forms); `AppSnackBar.show(context, error.toString(), isError: true);` (dialog) | Six page/dialog sites display raw exception text directly; together with the 21 cubit sites there are 27 verified `error.toString()` leaks (Appendix J.1). | Use the shared error mapper and localized `AppStrings` fallbacks (existing keys include `couldNotSaveWallet`, `couldNotSaveTransaction`, `couldNotSaveTransfer`, `couldNotDeleteWallet`, `couldNotDeleteTransaction`, `couldNotDeleteTransfer`, `walletNotFound`, `transactionNotFound`, `transferNotFound`); show raw detail only in debug logs. |
| High | `lib/app/bootstrap.dart:18-24`; `lib/main.dart:1-8` | `await AppDatabase.instance.init();` and storage initialization before `runApp(...)` with no try/catch or fallback | Any database/storage initialization failure prevents the app from rendering at all; no recovery UI or error boundary. | Wrap bootstrap init in try/catch; run app with a recoverable error state/retry screen; log failure; add a bootstrap test for init failure. |
| High | `lib/features/transactions/presentation/pages/transaction_form_page.dart:366-429,517-567`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:683-779,781-843`; `lib/features/transactions/presentation/pages/transaction_detail_page.dart:136-144,147-330`; `lib/features/transfers/presentation/pages/transfer_detail_page.dart:130-293` | Two `_creditCardSummary` implementations, two wallet selector builders, and two near-identical detail pages (each with its own action buttons, payment labels, layout, delete/edit flow) | Duplicated financial UI drifts independently (e.g., transaction detail passes both `destructive: true` and `variant: AppButtonVariant.destructive` at `transaction_detail_page.dart:304-305`, while transfer detail passes only `destructive: true` at `transfer_detail_page.dart:268`). Duplication multiplies bug-fix cost across 1,500+ lines. | Extract shared `CreditCardSummary`, `WalletSelectorField`, `PaymentMethodLabel`, `TransactionDetailScaffold`/action bar, and detail-page responsive layout into `lib/shared/finance/`; keep only record-specific fields in each page. |
| High | `lib/features/wallets/presentation/pages/wallet_details_page.dart:54-1261`; `lib/features/transactions/presentation/pages/transaction_form_page.dart:432-749`; `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:176-441,515-642`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:431-667` | 1,261-line page with 10+ private widgets; 318-line `build`; 266-line and 128-line `build` methods; 237-line `build` | Build methods and page files are too large to review, test, or safely modify; state, layout, data loading, and business rules are mixed in single widgets. | Split into feature widgets/files (one public widget per file), extract form/picker controllers or view models, and decompose `build` under ~80-100 lines per method (see Appendix M for all 90 builds). |

### 3.2 Medium severity: state, data, architecture, error handling

| Severity | File:line | Current code | Problem | Suggested token/fix |
|---|---|---|---|---|
| Medium | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:82,88,94,96` | `await _repository.getById(id); await _repository.getBalance(id); await _repository.getFinancialSummary(id); await _repository.getWalletActivities(...);` | Four independent reads are awaited sequentially, increasing wallet-details latency. | Start independent futures together and await with `Future.wait` (or records), then emit one loaded state; keep failures mapped safely. |
| Medium | `lib/core/database/app_database.dart:41-45` | `try { ... } catch (_) { ... }` | Silent catch swallows database open/retry failure with no log or surfaced state. | Catch specific `DatabaseException`; log/rethrow or record a diagnostic; avoid `catch (_)`. |
| Medium | `lib/features/overview/presentation/pages/overview_page.dart:47-56,274-278` | `try { cubit = context.read<WalletCubit>(); } catch (_) { cubit = null; }`; `if (_walletCubit == null) ... AppStrings.comingSoon(AppStrings.overview)` | Optional lookup by exception hides provider misconfiguration; UI then renders a "coming soon" fallback for the root overview despite `WalletCubit` being globally registered in `app.dart`. | Use `Provider.of<WalletCubit>(context)` (required) or nullable lookup API; remove dead `comingSoon` branch or render a real error/retry. |
| Medium | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:74-78`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:128`; `lib/features/wallets/presentation/utils/financial_refresh.dart:10-16` | `} catch (_) {` (category load; currency load; provider lookup returning null) | Three additional silent catches hide failed category/currency loads or missing providers; category fetch failure on detail page is invisible. | Log and show non-blocking error state; catch only expected exception types; in `financial_refresh.dart` use `context.readOrNull` if available or explicit provider lookup without broad catch. |
| Medium | `lib/features/wallets/presentation/utils/financial_refresh.dart:33-47`; `lib/features/transactions/presentation/pages/transactions_page.dart:79` | sequential `await walletCubit.refresh(); await transactionCubit.refresh(); await transferCubit.refresh();`; `refreshFinancialState(context, skipUnloaded: false)` | Three refreshes run sequentially; `transactions_page.dart` forces refresh of unloaded cubits (`skipUnloaded: false`), adding work and latency. | Run independent refreshes with `Future.wait`; default `skipUnloaded: true` for screen refresh unless explicit reload is required. |
| Medium | `lib/app/app.dart:46`; `lib/core/utils/app_size.dart` | `AppSize.update(view.physicalSize / view.devicePixelRatio);` inside `build` | Mutates global static sizing state during build; rebuilds can change global tokens mid-frame and make tests order-dependent. | Compute layout scaling once in bootstrap after `WidgetsFlutterBinding.ensureInitialized()`, or drive sizes through `MediaQuery`/`LayoutBuilder` instead of static mutable state. |
| Medium | `lib/app/app.dart:129-133`; `lib/features/overview/presentation/pages/overview_page.dart:159-161`; `lib/features/shell/presentation/widgets/app_bottom_nav.dart:88-90`; `lib/features/wallets/presentation/pages/wallets_page.dart:348-350` | `MediaQuery.withClampedTextScaling(minScaleFactor: 0.9, maxScaleFactor: 1.2)` globally; per-widget clamps `AppDim.textScaleMin/Max` and `AppDim.textScaleCompactMin/Max` (0.85-1.1) | Text scaling is capped globally and again inside three widgets, overriding user accessibility settings and making text-size behavior inconsistent. | Remove per-widget clamps; choose one global policy (ideally no clamp, or a much higher cap) using existing tokens only in one place; test at 1.3-2.0 scale. |
| Medium | `lib/app/app.dart:50-66,70-106` | 15 `RepositoryProvider` entries and 12 `BlocProvider` entries at app root, including attachment/audit/backup/calculator/budget/savings/recurring/notification/saved-report providers | Global eager provider list includes unused features, hides feature ownership, complicates tests, and keeps dead modules alive. | Scope providers to routes/features that consume them; remove providers for unwired modules until UI exists; keep only app-level state (appearance, currency, settings) at root. |
| Medium | `lib/features/shell/presentation/pages/main_screen.dart:130` | `resizeToAvoidBottomInset: false,` | Main shell disables keyboard inset resizing while tabs contain text inputs (wallets search, transactions filters, forms reached from tabs); keyboard can cover inputs. | Allow resize (`true` default) or explicitly pad by `MediaQuery.viewInsetsOf(context).bottom` per tab; test on small phones with keyboard open. |
| Medium | `lib/app/router/app_router.dart:65-67,78,91,98,109-117,123,136,150-153,159,172`; `lib/app/router/app_routes.dart:11-23`; `lib/features/overview/presentation/pages/overview_page.dart:100`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:68-71` | `path: '/wallets/:id/edit'`, `final params = s.uri.queryParameters;`, `'${AppRoutes.transactionNew}?type=$query'` | Route paths and query strings are hand-written in router/pages instead of using the existing `AppRoutes` helper functions; no `redirect`/`errorBuilder` configured for invalid IDs/queries. | Use `AppRoutes.walletEdit(id)`-style helpers for every `path`, push, and query parameter; parse query with typed helper; add router `errorBuilder`/redirect handling. |
| Medium | `lib/app/router/app_routes.dart:4`; `lib/features/shell/presentation/pages/main_screen.dart:7-10`; `lib/core/constants/app_strings.dart` (`analytics` reference in placeholder) | `static const home = '/home'; // MainScreen: holds the 5 swipeable tabs`; shell imports 4 pages | Stale comment claims 5 tabs while `MainScreen` has 4; naming (`analytics` vs `insights`) also diverges in placeholder text. | Update comment to 4 tabs; align tab names (`insights` vs `analytics`) in routes, strings, and page titles. |
| Medium | `lib/features/onboarding/presentation/pages/onboarding_page.dart:59-62` | `void _complete() { context.read<OnboardingCubit>().complete(); context.go(AppRoutes.home); }` | Completion persistence is fire-and-forget and navigation happens immediately; a persistence failure silently skips onboarding on next launch and unawaited future errors are unhandled. | Make `complete()` return `Future<void>` (or `Future<bool>`), await it with error handling, then navigate; show retry/snackbar on failure. |
| Medium | `lib/features/insights/presentation/pages/insights_page.dart:1-16`; `lib/features/notifications/presentation/pages/notifications_page.dart:1-15`; `lib/features/calculators/presentation/pages/calculators_page.dart:1-15`; `lib/app/app.dart:57,58,61,62,64,66,89,93,97,101,105` | Placeholder pages and provider registrations for attachment, tag, audit, backup, calculator-history, saved-report, budget, savings, recurring, notification, and app-settings modules | Unwired features ship as dead code and placeholders (3 placeholder pages; 11 of 15 repositories and 5 of 12 cubits have no UI consumer); the Insights tab shows a `comingSoon` placeholder; maintenance surface grows without value. | Decide activation: build UI for planned modules or remove providers/pages/models until needed; remove the unused `TagRepository` wiring or wire tagging into transactions; document roadmap status; add tests for any kept module. |
| Medium | `lib/features/budgets/data/repositories/budget_repository.dart`; `lib/features/savings/data/repositories/savings_repository.dart`; `lib/features/categories/data/repositories/category_repository.dart`; plus `attachment`, `audit`, `backup`, `calculator_history`, `notification`, `saved_report`, `wallet` repositories (10 total with zero `.transaction(` calls) | `.transaction(` appears 11 times across only 5 repositories (`transaction_repository.dart:69,77,93,105`; `transfer_repository.dart:134,148,174,188`; `recurring_repository.dart:83`; `settings_repository.dart:43`; `tag_repository.dart:65`) plus facade `app_database.dart:88` | Atomicity is inconsistent: multi-step budget/savings/category/wallet mutations are not wrapped in transactions; validation is absent in several repositories (budget 93 lines, savings 117, category 87). | Audit every multi-write repository method and wrap in `database.transaction`; add repository validation/domain invariants; add failure-atomicity tests. |
| Medium | `lib/features/budgets/presentation/cubit/budget_cubit.dart:16-28`; `lib/features/recurring/data/repositories/recurring_repository.dart:91,108`; `lib/features/recurring/presentation/cubit/recurring_cubit.dart:34-46` | Three sequential repository calls in budget load; `throw StateError('Recurring transaction $recurringId not found')`; `throw StateError('Wallet ${recurring.walletId} not found')` | Sequential loads and internal-ID `StateError` messages cross the data boundary as raw errors (then leaked by `error.toString()`); special-case catch in `generateNext`. | Parallelize budget reads; replace `StateError` with typed domain exceptions carrying safe codes; centralize mapping to `AppStrings` in presentation. |
| Medium | `lib/features/transfers/presentation/pages/transfer_form_page.dart:507-533,590-598`; `lib/features/transfers/data/repositories/transfer_repository.dart:21,38,57,151,191,234,268,281,293,301` | Client balance check duplicates repository; `rawMessage.contains(AppStrings.insufficientBalanceFragment)` remaps errors by English substring; repository throws 10 English `InvalidTransferException` messages | Validation rules exist in two layers and can drift; error remapping depends on English text and breaks for localization or message changes; repository messages are user-facing raw text. | Use typed domain error codes (`TransferErrorCode.insufficientBalance`, `paymentExceedsOutstanding`, `sameWallet`, `currencyMismatch`, etc.) and map codes to `AppStrings` in UI; single validation source in domain/service. |
| Medium | `lib/features/wallets/data/repositories/wallet_repository.dart:484-495`; `lib/features/transactions/presentation/pages/transactions_page.dart:179-180`; `lib/core/constants/app_strings.dart:267-270` | Repository builds `'Credit card payment: $fromName -> $toName'`, `'Transfer: $fromName -> $toName'`, `'Transfer from $fromName'`, `'Transfer to $toName'`; UI separately maps to `AppStrings.creditCardPaymentActivityTitle`/`transferActivityTitle` | Display copy is duplicated between repository English literals and presentation strings; other callers reading repository titles would get unlocalized English; repository returns presentation-ready text instead of structured data. | Return a structured activity type/counterparty (transfer direction, credit-card payment flag, wallet names/ids) and build titles only from `AppStrings` in presentation. |
| Medium | `lib/features/transactions/presentation/pages/transaction_form_page.dart:247,261,453`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:165`; `lib/features/wallets/presentation/pages/wallets_page.dart:341`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:61,120` | `context.read<CategoryCubit>().load(...)` not awaited; `?? Currency.usd`; `Currency _currency = Currency.usd;` | Category load can race with user input/submit; silent USD fallback can display/validate in the wrong currency whenever currency state is temporarily null or load fails. | Await category load or drive UI from `CategoryState`; represent currency state as loading/error/loaded and never substitute USD; block currency-dependent submit until loaded. |
| Medium | `lib/features/transactions/presentation/pages/transactions_page.dart:82-113,205-311` | Duplicate date-range picker + nested `BlocBuilder<WalletCubit>` / `BlocBuilder<TransactionCubit>` / `BlocBuilder<TransferCubit>` composition and 107-line `build` | Unified activity feed composes three cubits manually in nested builders, duplicating picker/refresh logic shared with wallet pages; rebuild scope is broad. | Extract `ActivityFeedController`/selector and shared `DateRangePickerField`; use `context.select` per slice and `WalletActivityList` with one combined view state. |
| Medium | `lib/features/transactions/presentation/pages/transactions_page.dart:179-180`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:68-71,60-65`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:199-313,786`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:787-827` | Manual route query building `'${AppRoutes.transactionNew}?type=$query'`; wallet details manual query at `:68-71`; two near-identical icon/color bottom sheets in wallet form (`:199-313`) with `rM` sheet shape duplicated at `:203,270`; raw spacing math `final badgeSize = AppDim.m + AppDim.xs`; `TextPainter` layout measurement `:787-827` | Duplicate sheet builders and manual text measurement are brittle under text scaling/localization; magic arithmetic bypasses spacing tokens; route query strings bypass typed helpers. | Extract `WalletIconPickerSheet`/`WalletColorPickerSheet` or `showAppPickerSheet`; use `AppGap`/space tokens for 20px; replace `TextPainter` with `LayoutBuilder` + `Text`/`RichText` or a tested max-lines widget; use `AppRoutes` helpers. |
| Medium | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:25,179-194,536,547`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:425,841,1217`; `lib/features/wallets/presentation/widgets/wallet_visuals.dart:72-86,147,159-187,209-211`; `lib/features/settings/presentation/widgets/theme_selector.dart:27-28` | `_addWalletSentinel = '__avenlo_add_wallet__'`; manual keyboard/`viewInsets` max-height math; raw alpha `0.16`; `vertical: AppDim.m * 0.75`; raw alpha `0.82`; `EdgeInsets.all(AppDim.xs15 * 2)`; raw `Color.lerp(base, AppColors.black, 0.28)`; `(titleStyle?.fontSize ?? 16) * (titleStyle?.height ?? 1.3)`; `IntrinsicHeight(child: Row(...))` of 3 fixed theme options | Multiple magic numbers/raw alphas/fallback font sizes bypass tokens; manual keyboard math and fixed 3-option row risk overflow on small screens or large text. | Add/reuse tokens (`alphaTintDark` 0.16 exists; add muted-on-gradient alpha; spacing 12/20; radius role token); use `DraggableScrollableSheet`/`SafeArea` for picker; make theme options a `Wrap`/responsive column; use `AppTextStyle` in `TextPainter`/text widgets. |
| Medium | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:177-319`; `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:201-275`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:589-710` (`_CreditDetails`); `lib/features/wallets/presentation/widgets/credit_utilization.dart:10-44` | Credit utilization thresholds (50/80/100), color selection, bar and labels reimplemented in summary card, list tile, and details page around `creditUtilizationColor`/`creditUtilizationBarColor` helpers | Three credit-utilization UI implementations drift from the shared thresholds/indicator; duplicated label/value rows and bar layout. | Keep thresholds in `credit_utilization.dart`; extract a single `CreditUtilizationDisplay` (bar + labels + semantics) and reuse it in summary card, list tile, and details. |
| Medium | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:159-187`; `lib/shared/currency/utils/currency_amount.dart:47-53`; `lib/shared/currency/model/currency_model.dart` | `formatWalletDetailAmount(...)` and `_pow10(...)` duplicate shared currency formatting logic (`formatMinorUnits`/`formatMinorUnitsForCode` in `currency_amount.dart:47-53`) | Wallet-specific formatter clones shared minor-unit formatting and can diverge on symbols, decimals, or locale rules. | Delete duplicate; extend the shared formatter in `currency_amount.dart` (with optional full/compact options) and use it from wallet visuals. |
| Medium | `lib/features/wallets/presentation/pages/wallet_form_page.dart:50-844`; `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:176-642`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:117-1261`; `lib/features/settings/presentation/widgets/theme_selector.dart:1-334`; `lib/core/theme/app_theme.dart:1-648`; `lib/core/theme/app_palette.dart:1-587` | 844-line form, 644-line picker sheet, 1,261-line details page, 334-line theme selector, 648-line theme builder, 587-line palette | Large files mix multiple widgets/concerns; `app_theme.dart` sets `elevation: 0` 11 times (`:237,246,263,277,312,367,516,547,572,585,596`), inline fontWeight conditions (`:78-86,316`); `app_palette.dart` has 66 color fields + 23 alpha constants with manual `copyWith`/`lerp`; `theme_selector.dart` hardcodes `BorderRadius.circular(AppDim.xxs)` at `:205,239,325` for card-sized previews and inline styles at `:108,202,236,247,324` and insets at `:93,303`. | Split theme builder/palette into component-theme/section files; add an elevation-none token or omit zero elevations; use radius role tokens (`rS`/`rM`/`rL`) in `theme_selector`; extract preview styles to `AppTextStyle`/`AppPalette`. |
| Medium | `lib/core/database/schema/database_schema_v1.dart:1-1152` | 1,152-line schema file for 18 tables (`wallets`, `categories`, `recurring_transactions`, `transactions`, `transfers`, `budgets`, `budget_categories`, `savings_goals`, `savings_contributions`, `attachments`, `tags`, `transaction_tags`, `notifications`, `app_settings`, `audit_logs`, `backup_history`, `calculator_history`, `saved_reports`) | Single schema file is very large; schema versioning is split between `database_schema_v1.dart`, `database_schema_v2.dart`, and `database_migrations.dart` (41 lines, `Unsupported database version` at `:26-27`). | Split schema DDL per table/group or generate via table-builder helpers; keep migration table list adjacent; add schema snapshot tests (two database tests already exist: 563 + 89 lines). |
| Medium | `lib/features/overview/presentation/pages/overview_page.dart:212,304-381` | `context.push(AppRoutes.settings)` at `:212`; mix of `context.watch` and `BlocBuilder` in `:304-381` | Mixed subscription styles can cause duplicate rebuilds or stale reads; overview imports wallet widgets/cubits directly (3 cross-feature imports at `:15-17`). | Standardize on `BlocBuilder`/`context.select`; move cross-feature wallet summary presentation behind a shared finance widget/interface. |
| Medium | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:82-96`; `lib/features/transactions/presentation/pages/transaction_detail_page.dart:74-78`; `lib/features/transfers/presentation/pages/transfer_detail_page.dart:70-71` | Sequential wallet fetches; category fetch swallowed; transfer detail fetches two wallets sequentially | Detail pages load related records serially and one silently ignores failure; slower screens and hidden partial-data states. | Batch loads with `Future.wait`; represent related-entity load errors explicitly; reuse one detail loader/controller across transaction and transfer details. |
| Medium | `lib/features/wallets/presentation/pages/wallet_details_page.dart:165-309,422-543,969-1086`; `lib/features/transactions/presentation/pages/transaction_form_page.dart:432-749`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:431-667`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:846-991`; `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:176-441,515-642`; `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:76-272`; `lib/features/overview/presentation/pages/overview_page.dart:110-287`; `lib/features/transactions/presentation/pages/transaction_detail_page.dart:147-292`; `lib/features/transfers/presentation/pages/transfer_detail_page.dart:130-256` | Build methods of 318, 266, 237, 197, 178, 146, 146, 145, 143, 142, 139, 137, 132, 129, 128, 127, 122, 122, 118, 112, 110, 107, 101, 97 lines (full list: Appendix M) | 90 build methods scanned; the listed builds exceed 90 lines and combine layout, data reads, and business branches; difficult to test and prone to rebuild/overflow issues. | Extract sub-widgets per section and pass typed view models; keep `build` declarative; move validation/save logic to cubit/controller; add golden tests at small widths/large text. |

### 3.3 Token system, duplication, and responsiveness findings

| Severity | File:line | Current code | Problem | Suggested token/fix |
|---|---|---|---|---|
| Medium | `lib/core/constants/app_insets.dart:7,15,17,18,19,20,32-47` | `screen`, `hS`, `hL`, `vS`, `vM`, `vL`, `custom`, `symmetric`, `all` have zero external `lib/` references (`screen` only in doc comment `:5`) | 9 of 17 inset tokens are dead while 96 raw inset/spacing lines (72 feature/shared starts + 24 core-widget lines; plus 24 resolved multiline continuations overlapping the 72 starts) construct insets/spacing manually, often from `AppDim` values. | Either delete dead tokens or, preferably, use `AppInsets`/`AppGap` at the 96 raw sites (Appendix E); add missing semantic insets if gaps exist. |
| Medium | `lib/core/constants/app_insets.dart:54,58,60,64`; `lib/core/constants/app_motion.dart:16,37,47,50`; `lib/core/constants/app_dimensions.dart:41`; `lib/core/theme/app_text_style.dart` (`xxl`); `lib/core/constants/app_assets.dart:2-3` | `AppGap`: `vXS15`, `vXL`, `hXXS`, `hL` unused (4/12); `AppMotion`: `expand`, `ambientLoop`, `ambientCurve`, `progressCurve` unused (4/19); `AppDim.rTopCard` unused (1/95); `AppTextStyle.xxl` unused (1/27); `AppAssets.logoLight`/`logoDark` unused (2/6) and files missing | Dead tokens expand API surface and mislead usage; `logoLight`/`logoDark` point at deleted `assets/Logo/avenlo_light_logo.png` and `assets/Logo/avenlo_dark_logo.png`; `assets/Icons/` is declared in `pubspec.yaml:74` but empty. | Prune unused tokens or adopt them; remove stale logo constants or restore assets; remove/restore `assets/Icons/`; add CI check for unused tokens/assets. |
| Medium | `lib/core/constants/app_strings.dart` (`creditCardOutstanding`, `currentBalance`, `balance`, `totalIncome`, `totalExpenses`, `incomingTransfers`, `outgoingTransfers`, `outstandingLiability`, `availableAmount`, `openingBalanceAmount`) | 10 `AppStrings` keys have zero `lib/` references; `creditCardOutstanding`/`currentBalance`/`outstandingLiability` appear only in tests (`wallet_summary_card_test.dart:284`; `wallet_management_widget_test.dart:733-734,1562-1563`); 7 keys are wholly unused | Dead/duplicated string tokens (some duplicate concepts of `outstanding`, `wallets`, `balanceLabel`); unused keys inflate the 270-key catalog. | Remove the 7 wholly unused keys; keep or remove the 3 test-only keys and update tests; ensure repository/domain English strings (Appendix I.2) are moved into `AppStrings` only if they are truly user-facing. |
| Medium | `lib/core/theme/app_colors.dart:10,13,14,15,20-23,29,40-42,74,75,78,91,106,119,135,136,214` | Duplicate hex definitions: `#6254E8` at `primary:13`, `gradientStart:15`, `lightPrimaryText:29`, `walletDisplayColors:106`, `walletGradients:119`, `chart:214`; `0xFFFFFFFF` at `white:10`, `onPrimary:14`, `lightSurface:21`, `lightSurfaceElevated:22`, `lightOnError:34`, `lightWalletCard:78`; `0xFFF6F6FB` at `lightBackground:20` and `lightWalletDescriptionBackground:135`; `0xFF222228` at `darkDivider:42` and `darkWalletDescriptionBackground:136`; `0xFF2C2C34` at `darkBorder:41` and `darkProgressTrack:75`; `0xFFEEEEF6` at `lightSurfaceVariant:23`, `lightProgressTrack:74`, `lightWalletInactiveTile:91`; `chart:214-221` repeats wallet display keys `:106-113`; semantic button aliases `:157-210` repeat base roles | 140 color constants contain many duplicate literals/aliases; changing a brand or surface color requires editing multiple declarations and risks drift between wallet/chart/button themes. | Define each raw color once as a private/base constant; alias all semantic tokens to it (e.g., `gradientStart = primary`, `lightSurfaceElevated = lightSurface`, `lightProgressTrack = lightSurfaceVariant`, `darkProgressTrack = darkBorder`, `walletDisplayColors` referencing chart/base colors); deduplicate button aliases via role map. |
| Medium | `lib/core/theme/app_palette.dart:203,213,214,215,218,219,224,225,227,236,243,249` | Duplicate alpha values: `0.16` at `alphaTintDark:203` and `alphaWalletHeaderPill:225`; `0.55` at `alphaBarrier:213` and `alphaDisabled:218`; `0.45` at `alphaScrim:214` and `alphaDisabledSubtle:219`; `0.18` at `alphaShadow:215`, `alphaWalletHeaderTile:224`, `alphaFinancialTileIcon:227`; `alphaTintDark`, `alphaWalletIconTint`, `alphaBadgeTintLight`, `alphaBadgeTintDark` are used only inside `app_palette.dart` itself (`:236,243,249`), not externally | 23 alpha constants include duplicate values and 4 internal-only constants; `tokens_usage.mjs` reports the 4 as unused externally (verified internal use via `rg`). | Collapse aliases or document role-specific values; reuse `alphaTintDark` (0.16) in `wallet_picker_sheet.dart:536` instead of raw literal; expose/rename internal-only constants if they are intended as private (`_`). |
| Medium | `lib/core/theme/app_colors.dart:108`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:425`; `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:536`; `lib/features/wallets/presentation/widgets/wallet_visuals.dart:147` | `amberWallet` used only internally in `walletDisplayColors` map at `app_colors.dart:108`; raw `white.withValues(alpha: 0.82)`; raw `c.primary.withValues(alpha: 0.16)`; raw `Color.lerp(base, AppColors.black, 0.28)` | Raw opacity literals bypass `AppPalette`; `amberWallet` is an internal helper flagged as unused externally; gradient shade has no token. | Add/reuse palette tokens: reuse `alphaTintDark` (0.16) or `alphaWalletHeaderPill`; add `alphaOnGradientMuted = 0.82` and `alphaGradientShade = 0.28` (or compute gradient via a `walletGradientShade` palette helper); make `amberWallet` private or expose intentional usage. |
| Medium | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:72-86` | `parseWalletColor` manually reconstructs `Color` from hex using `AppColors.black.withValues(red: ..., green: ..., blue: ...)` and bit shifts (`:81-85`) | Hand-rolled hex parser is easy to get wrong (alpha, invalid lengths) and needs no custom logic; duplicates a generic color utility. | Use `Color(int.parse('FF$cleaned', radix: 16))` or a tested shared `colorFromHex` utility in `lib/core/utils`; keep validation; add tests for `#RRGGBB`, case, invalid input. |
| Medium | `lib/core/constants/app_motion.dart:10-22` | `fast` 180ms, `quick` 200ms, `expand` 220ms, `pageSwitch` 280ms, `standard` 300ms | Overlapping durations without clear usage in code (4 of 19 unused); hard to choose between `fast`/`quick`/`standard`. | Document duration choice rules and prune unused `expand`; optionally consolidate to a smaller role-based scale. |
| Medium | `lib/features/wallets/presentation/pages/wallet_details_page.dart:227,386,390,562,841,847,1217`; `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:179-194,317,320,333,416,429,460,476,536,545-548`; `lib/features/wallets/presentation/widgets/wallet_visuals.dart:298,314`; `lib/features/transactions/presentation/pages/transaction_form_page.dart:400,410,419,463,664`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:618,718,814,824,833,876`; all 72 raw inset starts and 24 core-widget inset lines (Appendix E) | `EdgeInsets.fromLTRB(...)`, `EdgeInsets.symmetric(...)`, `EdgeInsets.only(...)`, `EdgeInsets.all(...)` built from `AppDim` values; `SizedBox(width: AppDim.xs15)` (`wallet_visuals.dart:314`); `AppDim.xs15 * 2`; `AppDim.m * 0.75`; `AppDim.m + AppDim.xs` | Raw inset and spacing constructors bypass `AppInsets`/`AppGap`; role-specific values remain scattered across pages; magic arithmetic hides design intent. | Replace with `AppInsets.allS/hM/dialog/...` or add missing tokens; use `AppGap` widgets; define explicit spacing tokens for 12 and 20 (or reuse nearest scale); keep page bottom-nav padding formula in one helper (`AppInsets.bottomNavAware(context)`). |
| Medium | `lib/core/theme/app_theme.dart:78-86,316,237,246,263,277,312,367,516,547,572,585,596` | Inline `fontWeight: FontWeight.w500`/conditional weight; `elevation: 0` at 11 component themes | Raw style/elevation values bypass `AppTextStyle`/`AppPalette`/`AppDim`; zero-elevation has no token and is repeated 11 times. | Use `AppTextStyle` weights or add named weight tokens; add `elevationNone = 0` token (or omit default) and apply to all 11 sites. |
| Medium | `lib/features/settings/presentation/widgets/theme_selector.dart:27-28,93,108,202,205,236,239,247,303,324,325`; `lib/features/settings/presentation/pages/settings_page.dart:28-33,58-61`; `lib/features/settings/presentation/widgets/settings_section.dart:29`; `lib/features/settings/presentation/widgets/settings_tile.dart:42-45,59` | Fixed `Row` of 3 theme options inside `IntrinsicHeight`; inline opacity/`fontWeight`; card previews use `BorderRadius.circular(AppDim.xxs)`; raw insets | Fixed 3-column row can overflow at large text scale or narrow width; `xxs` radius misused for large preview cards; raw styles/insets bypass tokens. | Use `LayoutBuilder`/`Wrap`/`Column` for options; use `rS`/`rM` tokens for preview cards; apply `AppTextStyle`/`AppPalette` and `AppInsets`. |
| Medium | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:179-194,536,547`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:425`; `lib/features/wallets/presentation/widgets/wallet_visuals.dart:147,209-211`; `lib/features/wallets/presentation/pages/wallet_form_page.dart:786` | Manual `keyboardInset`/height constraints; raw alphas `0.16`/`0.82`; raw lerp `0.28`; fallback font sizes `16`/`14`, height `1.3`; `AppDim.m + AppDim.xs` | Raw values bypass design tokens and accessibility text metrics; keyboard math and fallback fonts risk overflow/clipping at large text or landscape. | Use `DraggableScrollableSheet` + `SafeArea` + `MediaQuery.viewInsetsOf`; use `AppTextStyle` styles; add alpha/spacing tokens; add layout tests for landscape, 320px width, and text scale 2.0. |
| Low | `lib/features/wallets/presentation/pages/wallet_details_page.dart:60-65,165-309,312,410,546,589,601,787-827,847,969-1086,1217` | Sequential refresh await; 145-line build; 10+ private widget classes in one file; manual `TextPainter` layout; `rAction` radius at `:847`; `EdgeInsets.all(AppDim.xs15 * 2)` | 1,261-line page is hard to maintain; `rAction` semantic radius for large card; manual `TextPainter` ignores text scaling/localization; taller-than-needed builds. | Split widgets into files; replace `TextPainter` with declarative layout; use appropriate radius token (`rL`/`rM`); batch refresh. |
| Low | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:331-376` | `class WalletCard extends StatelessWidget` wrapping `AppCard` with default `borderRadiusGeometry ?? BorderRadius.circular(AppDim.rM)` | Wrapper duplicates `AppCard` config and may resist future theming changes; unclear value over `AppCard`. | Fold into `AppCard` usage or document/rename as `WalletGradientCard` with only gradient-specific behavior. |
| Low | `lib/features/transactions/presentation/pages/transaction_form_page.dart:269-289,220-221,357-365,391,400,410,419,463,664`; `lib/features/transfers/presentation/pages/transfer_form_page.dart:446-447,643-644,805` | Redundant `final errors = <String>[];`; hardcoded date bounds `DateTime(2000)`/`DateTime(2100)`; inline `fontWeight`, raw paddings; duplicate `_paymentMethodLabel` switch | Dead/local-only validation list; date bounds scattered; inline styles; duplicate label helper. | Remove unused list; centralize date bounds in `AppLimits` tokens; use shared `PaymentMethodLabel`/`AppTextStyle` and `AppInsets`. |
| Low | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:301-309`; `lib/features/transfers/presentation/pages/transfer_detail_page.dart:265-272`; `lib/core/widgets/app_button.dart:67,84,103,120,139,156,175,192` | Transaction detail passes both `destructive: true` and `variant: AppButtonVariant.destructive`; transfer detail passes only `destructive: true`; `AppButton` constructors accept both `destructive` and `variant` | Two APIs for one visual role; inconsistent call sites; future changes can diverge. | Standardize on `variant: AppButtonVariant.destructive` and deprecate/remove the `destructive` convenience flag across constructors and callers. |
| Low | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:129-130`; `lib/features/wallets/data/models/wallet_history.dart:38,42,46,51,77,88`; `lib/core/database/database_migrations.dart:26-27`; `lib/features/transfers/data/repositories/transfer_repository.dart:21,38,57,151,191,234,268,281,293,301`; `lib/features/wallets/data/repositories/wallet_repository.dart:152,157,487,494,535,540,545,549,574`; `lib/features/recurring/data/repositories/recurring_repository.dart:91,108` | String concat `'${AppStrings.walletHasHistoryBody}\n\n${AppStrings.linkedRecords(history.reason)}'`; English plural/reason strings in `WalletHistory`; English exception messages in repositories/migrations | User-facing English copy and pluralization live outside `AppStrings`; localization is impossible without touching repositories/models/domain; string-matching remap breaks. | Move all user-facing copy to `AppStrings`; return error codes or structured history reasons; keep repository exceptions technical-only and map once at presentation. |
| Low | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:25,176-441,515-642`; `lib/features/wallets/presentation/pages/wallets_page.dart` (search/filter UI) | `const String _addWalletSentinel = '__avenlo_add_wallet__';`; picker builds its own search/filter/sort/add UI in two large build methods | Magic string sentinel can collide with real values; picker duplicates wallet list search/filter/sort logic already present in wallets page/filters sheet. | Return a typed result (`sealed class WalletPickerResult { Selected(id); AddNew; Cancelled; }`); extract shared `WalletSearchFilterController` and reuse `WalletFiltersSheet` logic. |
| Low | `lib/features/wallets/presentation/pages/wallet_form_page.dart:199-313` | Two nearly identical bottom sheets for icon and color pickers with duplicated `RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)))` at `:203,270` and `EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m)` at `:210,277` | Duplicate sheet scaffolding and padding; both repeat raw inset/style code. | Add `showAppPickerSheet` helper using shared `AppInsets`/sheet radius token; parameterize grid/list content. |
| Low | `lib/features/shell/presentation/pages/main_screen.dart:31-33,45-85,88-105`; `lib/features/shell/presentation/widgets/app_bottom_nav.dart:44,75-77,237` | `_moving++` (`:93`) ... `await _controller.animateToPage(...)` (`:95-99`) ... `_moving--` (`:104`) with no try/finally; `SystemNavigator.pop()` at `:56` and `:80`; custom 237-line `AppBottomNav` with assertion message `'Use 2-6 items for a bottom bar'` at `:77`; comment `Analytics` at `:44` | If `animateToPage` throws, `_moving` stays > 0 and swipe callbacks are permanently ignored; two exit paths duplicate `SystemNavigator.pop`; custom navigation bar duplicates Material `NavigationBar` behavior/accessibility and carries a hardcoded assertion message; stale Analytics naming. | Wrap `_moving++`/await in `try/finally` (or use a `bool` with guarded reset); consolidate exit helper; use `NavigationBar` or document why custom; rename Analytics comment to Insights. |
| Low | `test/features/wallets/wallet_summary_card_test.dart:284`; `test/features/wallets/wallet_management_widget_test.dart:733-734,1562-1563`; `lib/core/constants/app_strings.dart:164,180,196`; `lib/features/wallets/presentation/pages/wallets_page.dart:341,348-350`; `lib/features/overview/presentation/pages/overview_page.dart:159-161` | `find.text(AppStrings.creditCardOutstanding.toUpperCase())` in test (string now unused in `lib/`); `expect(find.text(AppStrings.currentBalance), findsNothing)` / `outstandingLiability`; USD fallback; nested text-scale clamp | Tests reference UI strings no longer rendered in `lib/` (only `findNothing` assertions for `currentBalance`/`outstandingLiability`), masking dead tokens; USD fallback and clamps are noted above. | Update/remove unused strings and assertions; remove USD fallback/clamps as above. |
| Low | `lib/features/splash/presentation/cubit/splash_cubit.dart:15-18`; `lib/features/splash/presentation/pages/splash_page.dart` | `await Future.delayed(AppMotion.splashHold)` (`Duration(seconds: 3)`) before routing | Fixed 3-second hold delays every launch and tests, regardless of readiness. | Bound splash by app readiness plus a shorter minimum brand reveal; make hold injectable for tests; measure startup. |
| Low | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:536`; `lib/features/wallets/presentation/pages/wallet_details_page.dart:425`; `lib/core/widgets/app_button.dart:497-504` | Raw alpha; doc comments with code examples including literal labels `'Save'`, `'Add'` | Raw alpha bypasses palette; doc comments trip literal scans (14 hardcoded-string hits are doc comments/comments only, not UI copy). | Replace alpha with token; keep docs but exclude `///`/`//` from literal audits or rephrase examples. |
| Low | `lib/app/app.dart:50-66,70-106`; `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:78`; all 94 provider reads in Appendix K.3 | `context.read<T>()`, `context.watch<T>()`, `RepositoryProvider` list | High volume of dynamic `context.read`/`watch` calls (94) with no typed accessor or dependency module; feature code directly reaches into other features' cubits. | Introduce typed provider/accessor helpers and feature-scoped facades; reduce cross-feature reads; document allowed dependency directions. |

---

## 4. Token Inventory

Token usage was recomputed with `tokens_usage.mjs` (non-definition `lib/` files, word-boundary regex) and verified with `rg` for references inside token definition files. Full per-token counts are in Appendix N (`token_usage.txt`). Stale `usage_*.json` files in the scratch directory were not used.

### 4.1 Existing token families

| File | Family | Count | Contents / observations |
|---|---|---:|---|
| `lib/core/constants/app_dimensions.dart` | `AppDim` | 95 getters/constants | Spacing scale (`xxs` 2, `xs` 4, `xs15` 6, `s` 8, `m` 16, `l` 24, `xl` 32, `xxl` 48), strokes, shadows, radii (`rS` 8, `rM` 12, `rAction` 14, `rL` 16, `rTopCard` 20, `rXL` 24, `rFull` 999), icons, logos, badges, buttons, inputs, nav, component metrics, layout caps, responsive ratios, text-scale clamps. Values scale via `AppSize.w/h` except fixed constants. Only `rTopCard` is unused. |
| `lib/core/constants/app_insets.dart` | `AppInsets` + `AppGap` | 17 + 12 | `AppInsets`: 9 unused (`screen` only in doc comment `:5`), 8 used (`allXS`, `allS`, `allM`, `allL`, `hXS`, `hM`, `dialog`, `overlay`). `AppGap`: 4 unused (`vXS15`, `vXL`, `hXXS`, `hL`), 8 used (`vXXS`, `vXS`, `vS`, `vM`, `vL`, `hXS`, `hS`, `hM`). |
| `lib/core/constants/app_motion.dart` | `AppMotion` | 19 | 10 durations (`fast` 180ms, `quick` 200ms, `expand` 220ms, `pageSwitch` 280ms, `standard` 300ms, `pageTransition` 350ms, `contentSwitch` 380ms, `splashReveal` 900ms, `splashHold` 3s, `ambientLoop` 3s), 4 curves (`standardCurve`, `reverseCurve`, `ambientCurve`, `progressCurve`), 5 scale/parallax values (`overlayScaleStart`, `overlayScaleRange`, `splashScaleStart`, `splashScaleRange`, `pageSlideFraction`). 4 unused (`expand`, `ambientLoop`, `ambientCurve`, `progressCurve`). |
| `lib/core/theme/app_colors.dart` | `AppColors` | 140 | Light/dark bases and semantic roles, wallet display colors (`walletDisplayColors` map, 8 entries at `:105-114`), wallet gradients (`walletGradients`, 8 entries at `:118-127`), inactive wallet tokens, icon/button role aliases, `chart` palette (8 colors at `:213-222`). 1 unused externally: `amberWallet` (`:104`), used internally at `:108`. Duplicates listed in Section 4.3. |
| `lib/core/theme/app_palette.dart` | `AppPalette` / `Palette` | 23 alpha constants + palette class (587 lines) | 66 `final Color` fields resolved for light/dark, 23 alpha constants (19 used outside the file; 4 internal-only: `alphaTintDark`, `alphaWalletIconTint`, `alphaBadgeTintLight`, `alphaBadgeTintDark`), manual `copyWith`/`lerp`. |
| `lib/core/theme/app_text_style.dart` | `AppTextStyle` | 27 | `xxs`, `xs`, `s`, `m`, `l`, `xl`, `xxl` (unused), `xxxl`, section labels, body variants, amounts, captions, button labels, field/form errors, nav labels, compact variants. |
| `lib/core/constants/app_strings.dart` | `AppStrings` | 270 | 270 constants/helper functions across 364 lines; 10 unused in `lib/` (Section 4.2); top consumers by file in Appendix I.4 (`transfer_form_page.dart` 74, `transaction_form_page.dart` 47, `wallet_form_page.dart` 42, `wallet_details_page.dart` 38). |
| `lib/core/constants/app_assets.dart` | `AppAssets` | 6 | `logo` (`assets/Logo/main_logo.png`), `onboarding1`-`onboarding3` (`assets/Images/onboarding1-3.png` exist); `logoLight`/`logoDark` point to deleted `assets/Logo/avenlo_light_logo.png` and `assets/Logo/avenlo_dark_logo.png`. `assets/Icons/` exists but is empty while declared in `pubspec.yaml:74`. |
| `lib/core/theme/app_theme.dart` | Theme builder | 648 lines | Builds light/dark `ThemeData` from `AppPalette`; contains 11 raw `elevation: 0` values and inline `fontWeight` conditions (Section 3.3). |
| `lib/core/utils/app_date_formats.dart` | Date formats | 3 format helpers | `shortDate` (`MMM d, y`), full date (`EEEE, MMM d, y`), `time` (`h:mm a`); no hardcoded date formats found in UI call sites. |

### 4.2 Unused token inventory (complete)

| Token family | Total | Unused in `lib/` | Notes |
|---|---:|---|---|
| `AppDim` | 95 | `rTopCard` (`app_dimensions.dart:41`) | Value 20; no references anywhere in `lib/` or `test/`. |
| `AppInsets` | 17 | `screen` (`:7`, doc comment only at `:5`), `hS` (`:15`), `hL` (`:17`), `vS` (`:18`), `vM` (`:19`), `vL` (`:20`), `custom` (`:32`), `symmetric` (`:42`), `all` (`:47`) | 9 of 17 unused; all 8 used tokens are `allXS`, `allS`, `allM`, `allL`, `hXS`, `hM`, `dialog`, `overlay`. |
| `AppGap` | 12 | `vXS15` (`:54`), `vXL` (`:58`), `hXXS` (`:60`), `hL` (`:64`) | 4 of 12 unused; `hXS` is used 17 times, `vS` 46, `vM` 48, `hS` 57. |
| `AppMotion` | 19 | `expand` (`:16`), `ambientLoop` (`:37`), `ambientCurve` (`:47`), `progressCurve` (`:50`) | 4 of 19 unused; documented for expandable lists/ambient onboarding artwork/progress, but no call sites. |
| `AppTextStyle` | 27 | `xxl` | All other 26 styles are used at least once in `lib/`. |
| `AppAssets` | 6 | `logoLight` (`:2`), `logoDark` (`:3`) | Both asset files are deleted in the working tree (`assets/Logo/` contains only `main_logo.png`). |
| `AppStrings` | 270 | `creditCardOutstanding`, `currentBalance`, `balance`, `totalIncome`, `totalExpenses`, `incomingTransfers`, `outgoingTransfers`, `outstandingLiability`, `availableAmount`, `openingBalanceAmount` | 10 keys with 0 `lib/` references. Verified test-only: `creditCardOutstanding` (`test/features/wallets/wallet_summary_card_test.dart:284`), `currentBalance` and `outstandingLiability` (`test/features/wallets/wallet_management_widget_test.dart:733-734,1562-1563`). Wholly unused (lib + test): `balance`, `totalIncome`, `totalExpenses`, `incomingTransfers`, `outgoingTransfers`, `availableAmount`, `openingBalanceAmount` (7). |
| `AppColors` | 140 | `amberWallet` (`:104`, 0 external references) | Used internally inside `app_colors.dart:108` (`walletDisplayColors` map); not dead, but only reachable via the map. |
| `AppPalette` alpha constants | 23 | `alphaTintDark` (`:203`), `alphaWalletIconTint`, `alphaBadgeTintLight`, `alphaBadgeTintDark` (0 external references) | All 4 are used internally in `app_palette.dart`: `alphaTintDark` at `:236`, `alphaBadgeTintLight`/`alphaBadgeTintDark` at `:243`, `alphaWalletIconTint` at `:249`. Not dead, but not directly consumed by UI; external usage counts: other 19 constants have >=1 external reference. |

### 4.3 Duplicate / overlapping tokens (complete)

| Group | Duplicate or overlapping tokens | File:line | Recommendation |
|---|---|---|---|
| Brand indigo `#6254E8` | `primary`, `gradientStart`, `lightPrimaryText`, `walletDisplayColors['#6254E8']`, `walletGradients['#6254E8']`, `chart[0]` | `app_colors.dart:13,15,29,106,119,214` | Define once; alias `gradientStart = primary`, `lightPrimaryText = primary`, and reference in maps/chart. |
| White `0xFFFFFFFF` | `white`, `onPrimary`, `lightSurface`, `lightSurfaceElevated`, `lightOnError`, `lightWalletCard` | `app_colors.dart:10,14,21,22,34,78` | Alias to one base white (or `onPrimary`/`lightSurface` references); keep semantic names only. |
| Light background `0xFFF6F6FB` | `lightBackground`, `lightWalletDescriptionBackground` | `app_colors.dart:20,135` | Reference one base token. |
| Dark divider `0xFF222228` | `darkDivider`, `darkWalletDescriptionBackground` | `app_colors.dart:42,136` | Reference one base token. |
| Dark border/track `0xFF2C2C34` | `darkBorder`, `darkProgressTrack` | `app_colors.dart:41,75` | Reference one base token. (`darkSurfaceVariant` at `:40` is `0xFF2A2A33`, a distinct value.) |
| Light variant/track/tile `0xFFEEEEF6` | `lightSurfaceVariant`, `lightProgressTrack`, `lightWalletInactiveTile` | `app_colors.dart:23,74,91` | Reference one base token. |
| Wallet display vs chart | `chart` (8 colors) repeats the base literals of `walletDisplayColors` (8 keys), with different dark values in places | `app_colors.dart:105-114` vs `:213-222` | Reference shared base color constants or derive chart from one palette table. |
| Button semantic aliases | `light/darkButtonFilled*`, `Outlined*`, `Secondary*`, `Destructive*`, `Inverse*`, `Disabled*` alias base roles (`primary`, `onPrimary`, `lightError`, `darkError`, etc.) | `app_colors.dart:156-210` | Keep only role names needed by theme; generate aliases from role map to prevent drift. |
| Palette alpha `0.16` | `alphaTintDark` (`:203`), `alphaWalletHeaderPill` (`:225`) | `app_palette.dart:203,225` | Reuse one or document separate roles; also use instead of raw `0.16` at `wallet_picker_sheet.dart:536`. |
| Palette alpha `0.55` | `alphaBarrier` (`:213`), `alphaDisabled` (`:218`) | `app_palette.dart:213,218` | Reuse one or document separate roles. |
| Palette alpha `0.45` | `alphaScrim` (`:214`), `alphaDisabledSubtle` (`:219`) | `app_palette.dart:214,219` | Reuse one or document separate roles. |
| Palette alpha `0.18` | `alphaShadow` (`:215`), `alphaWalletHeaderTile` (`:224`), `alphaFinancialTileIcon` (`:227`) | `app_palette.dart:215,224,227` | Reuse one or document separate roles. |
| Motion durations | `fast` 180ms (`:10`), `quick` 200ms (`:13`), `expand` 220ms (`:16`), `pageSwitch` 280ms (`:19`), `standard` 300ms (`:22`) | `app_motion.dart:10-22` | Document choice rules or collapse overlapping durations; prune unused `expand`. |
| Spacing overlaps | `AppDim.m` = 16 and `inputHorizontalPadding` = 16 (`:16,82`); `cardGap` = 12 (`:77`), `chipHorizontalPadding` = 12 (`:75`), `listRowContentGap` = 12 (`:99`); `listRowVerticalPadding` = 14 (`:98`) and `inputVerticalPadding` = 14 (`:81`); role tokens overlap numeric spacing scale | `app_dimensions.dart:16,75-82,98-99` | Intentional role tokens, but raw code duplicates them via arithmetic (`AppDim.m * 0.75` = 12 at `wallet_picker_sheet.dart:547`; `AppDim.xs15 * 2` = 12 at `wallet_details_page.dart:1217`; `AppDim.m + AppDim.xs` = 20 at `wallet_form_page.dart:786`). Add explicit `spacing12`/`spacing20` tokens or reuse role tokens. |
| Radius role overlap | `rM` = 12, `rAction` = 14, `rL` = 16; `rTopCard` = 20 unused | `app_dimensions.dart:38-42` | Adopt or remove `rTopCard`; choose a single role token per surface (e.g., `wallet_details_page.dart:847` uses `rAction` for a large card). |
| Insets vs raw EdgeInsets | `AppInsets.custom/symmetric/all` unused while 96 raw inset/spacing lines (72 feature/shared + 24 core-widget; 24 resolved multiline continuations overlap) use `EdgeInsets.*`/`SizedBox` directly | `app_insets.dart:32-47`; Appendix E | Replace raw constructors with semantic `AppInsets`/`AppGap` or delete unused helpers. |
| Error/string concepts | Dead `AppStrings` keys overlap with used concepts: `balance` vs `balanceLabel`/`outstanding`/`available`; `totalIncome`/`totalExpenses` vs `moneyIn`/`moneyOut`/`incomeTile`/`expensesTile`; `incomingTransfers`/`outgoingTransfers` vs `transfersIn`/`transfersOut`; `availableAmount` vs `availableCreditAmount`/`creditUsed` | `app_strings.dart` (Appendix I.4 usage) | Delete dead keys or consolidate naming; keep one canonical label per concept. |

### 4.4 Raw token bypasses (scan summary)

| Scan | Hits | Verified interpretation | Appendix |
|---|---:|---|---|
| Color/opacity expressions (`colors.json`) | 26 | 6 core-widget token uses, 4 `theme_selector` token/alpha expressions, 5 `wallet_details_page` token/alpha expressions, 1 raw alpha in `wallet_picker_sheet.dart:536` (`0.16`), and 10 `wallet_visuals` color parsing/map/gradient lines. Raw literals: `wallet_details_page.dart:425` (`0.82`), `wallet_picker_sheet.dart:536` (`0.16`), `wallet_visuals.dart:147` (`0.28`), plus manual hex-to-color construction in `wallet_visuals.dart:81-85`. | D |
| Direct `context.colors.*` / `AppColors.*` semantic uses (`colorTokens.json`) | 15 | Legitimate semantic token uses in `wallet_list_tile.dart:80` and `wallet_visuals.dart:39-247`; no raw hex outside `app_colors.dart` token definitions and `parseWalletColor`. | D.2 |
| Raw inset/spacing starts (`rawInsets.json`) | 72 | Feature/shared `EdgeInsets.fromLTRB/only/symmetric/all` built from `AppDim` values; bypasses `AppInsets`/`AppGap`. Hardcoded numeric exceptions: none of these lines use raw numbers except via `AppDim` arithmetic; all are token-valued raw constructors. | E.1 |
| Core widget insets (`coreWidgetInsets.json`) | 24 | `lib/core/widgets/*` raw `EdgeInsets`/`SizedBox` lines; includes `app_button.dart:380` `SizedBox(width: AppDim.s)` (raw `SizedBox` instead of `AppGap.hS`) and `:427` `EdgeInsets.zero` (zero is acceptable; listed for completeness). | E.2 |
| Multiline resolved insets (`multilineInsets.json`) | 24 | Resolved continuations of 24 multiline `EdgeInsets.fromLTRB(...)` calls whose start lines are in `rawInsets.json` (overlapping view, not additional distinct call sites). | E.3 |
| Numeric line-heights / raw sizes (`rawNumericSizes.json`) | 18 | Inline `height: 1.1-1.35` text style overrides and other raw numeric size values; no raw `fontSize` in widgets except `wallet_visuals.dart:209-211` fallback `16`/`14`. | E.4 |
| Inline styles (`styles.json`) | 63 | Inline `fontWeight`/`height`/`letterSpacing` via `copyWith`/`TextStyle` across pages/widgets; no raw `TextStyle` font families. | F |
| Motion literals (`motion.json`) | 2 | `recurrence_calculator.dart:25,27` `Duration(days: ...)` is domain recurrence math, not UI motion; no raw UI `Duration`/`Curves` found. | G |
| Asset paths (`assetPaths.json`) | 12 | All runtime asset usage goes through `AppAssets` (`app_assets.dart:2-8`, `app_button.dart:335`, `onboarding_slide.dart:89`, `overview_page.dart:151`, `splash_page.dart:63`); comments at `app_button.dart:510,513` contain example paths; no hardcoded widget asset path. Stale `logoLight`/`logoDark` remain. | H.1 |
| Hardcoded string candidates (`hardcodedStrings.json`) | 14 | 13 are `app_button.dart:497-513` doc comments; 1 is `wallet_list_tile.dart:304` using `${AppStrings.limit} ` interpolation. No plain hardcoded user-facing copy found. | H.2 |
| Single-quoted literals (`literals.json`) | 180 | 156 are currency table entries in `lib/shared/currency/model/currency_model.dart`; 24 are other literals: 4 assertions/error strings (`app_button.dart:51`, `app_label_value_row.dart:34,38`, `app_bottom_nav.dart:77`), 7 `ValueKey` keys (`theme_selector.dart:35`, `wallet_form_page.dart:235,301`, `wallet_filters_sheet.dart:141,227,235`, `wallet_picker_sheet.dart:390`), 2 route query interpolations (`overview_page.dart:100`, `wallet_details_page.dart:70`), 5 formatting strings (`wallet_visuals.dart:90,167,169`, `currency_amount.dart:62,68`), 6 label/dialog/badge interpolation strings (`wallet_list_tile.dart:284,304`, `wallet_dialogs.dart:129-130`, `wallet_activity_filters.dart:42`, `app_field_action_button.dart:73`). | I.1 |
| Human-readable string literals (`humanStrings.json`) | 43 | SQL `orderBy` strings, repository/domain exception messages, plural/reason strings, assertions, migration error messages; all listed in Appendix I.2. | I.2 |
| All single-quoted extracted strings (`allStrings.json`) | 346 | Extracted every single-quoted literal over `lib/`: `currency_model.dart` 159, `wallet_repository.dart` 33, `transfer_repository.dart` 21, `app_router.dart` 12, `transaction_repository.dart` 12, `recurring_repository.dart` 11, others <=8; full list in Appendix I.3. | I.3 |
| Error leaks (`errorLeak.json`) | 29 candidates | 27 real `error.toString()` leaks + 2 false positives (`wallet_form_page.dart:235` interpolation in `ValueKey`, `wallet_activity_filters.dart:42` separator interpolation). | J.1 |
| Try/catch sites (`tryCatch.json`) | 67 | 35 `try {` and 32 `catch` lines; all 27 non-swallow catches leak raw errors; 5 `catch (_)` swallows exist (`app_database.dart:45`, `overview_page.dart:52`, `transaction_detail_page.dart:76`, `wallet_form_page.dart:128`, `financial_refresh.dart:13`). | J.2 |

### 4.5 Missing / proposed tokens

| Gap | Evidence | Proposed token / fix |
|---|---|---|
| No elevation-none token | `app_theme.dart:237,246,263,277,312,367,516,547,572,585,596` (11 `elevation: 0`) | Add `AppDim.elevationNone = 0` (or `AppElevation.none`) and use it; or omit elevation when zero is default. |
| Muted-on-gradient alpha | `wallet_details_page.dart:425` `white.withValues(alpha: 0.82)` | `AppPalette.alphaOnGradientMuted = 0.82` (or reuse an existing alpha if design permits); replace literal. |
| Gradient shade alpha | `wallet_visuals.dart:147` `Color.lerp(base, AppColors.black, 0.28)` | `AppPalette.alphaGradientShade = 0.28` or a `walletGradientFor(base)` helper in palette; replace literal. |
| Duplicate alpha reuse | `wallet_picker_sheet.dart:536` raw `0.16`; `app_palette.dart:203,225` already define 0.16 | Use `AppPalette.alphaTintDark` or `alphaWalletHeaderPill` (pick one canonical 0.16 role and remove the duplicate). |
| Explicit 12 and 20 spacing | `wallet_picker_sheet.dart:547` `AppDim.m * 0.75`; `wallet_details_page.dart:1217` `AppDim.xs15 * 2`; `wallet_form_page.dart:786` `AppDim.m + AppDim.xs`; existing 12 values at `app_dimensions.dart:75,77,99` | Add `AppDim.spacing12` and `AppDim.spacing20` (or `AppGap.v12`/`v20`) and `AppInsets` equivalents; use where role tokens do not fit. |
| Bottom-inset-aware padding helper | Repeated `AppDim.l + MediaQuery.viewPaddingOf(context).bottom` at `wallet_transactions_page.dart:156`, `wallet_form_page.dart:450`, `wallet_details_page.dart:231`, `settings_page.dart:32`, `transfer_form_page.dart:880`, `transfer_detail_page.dart:167`, `transaction_form_page.dart:467`, `transaction_detail_page.dart:177`; nav-height variant at `wallets_page.dart:100-104`, `transactions_page.dart:272-273`, `overview_page.dart:229-230`; `onboarding_panel.dart:36` | Add `AppInsets.withBottomSafe(context)` / `AppInsets.bottomNavAware(context)` helper (or `AppDim.bottomBarInset(context)`) and replace all listed sites. |
| Sheet/picker shape token | Repeated `BorderRadius.vertical(top: Radius.circular(AppDim.rM))` at `wallet_form_page.dart:203,270`; `showAppBottomSheet` callers | Add `AppDim.bottomSheetRadius` or `AppShapes.bottomSheet` token + shared `showAppPickerSheet` wrapper. |
| Inline text style tokens | 63 inline `fontWeight`/`height`/`letterSpacing` overrides (Appendix F); 18 numeric line-heights (Appendix E.4) | Prefer existing `AppTextStyle` styles (`bodyStrong`, `captionStrong`, `numericAmount`, `amountMedium`, etc.); add named `AppTextStyle` tokens only for repeated missing roles, and remove fallback font literals `wallet_visuals.dart:209-211`. |
| User-safe error strings / mapping | 27 raw `error.toString()` sites (Appendix J.1); English repository/domain messages (Appendix I.2); missing generic fallback keys? Existing `couldNotSave*`, `couldNotDelete*`, `*NotFound` can be reused | Add a single `AppErrorMapper` (code + optional fallback `AppStrings` value) rather than new raw strings; map domain error codes to `AppStrings` and log raw errors. |
| Localized repository/domain copy | English strings in `transfer_repository.dart`, `wallet_repository.dart:484-495`, `wallet_history.dart:38-88`, `database_migrations.dart:26-27`, `recurring_repository.dart:91,108` | Add `AppStrings` helpers/keys only for user-visible messages; otherwise return typed codes and map in presentation; remove pluralization from `wallet_history.dart` model or move to `AppStrings.linkedRecords`. |
| Stale asset tokens / unused asset folder | `AppAssets.logoLight`/`logoDark` (`app_assets.dart:2-3`); files deleted; `assets/Icons/` empty but declared at `pubspec.yaml:74` | Remove stale constants or restore assets; remove the empty `assets/Icons/` declaration or add its icons. |
| Unused/dead tokens | Section 4.2: 31 definitely unused tokens (AppDim 1, AppInsets 9, AppGap 4, AppMotion 4, AppTextStyle 1, AppAssets 2, AppStrings 10) plus 4 internal-only alpha constants and 1 internally-used color constant | Prune or adopt; add a CI check for unused tokens and missing asset files. |
| Text-scale policy tokens | `AppDim.textScaleMin`/`Max` (`:127-128`), `textScaleCompactMin`/`Max` (`:129-130`) used in 4 clamp locations (`app.dart:129-133`, `overview_page.dart:159-161`, `app_bottom_nav.dart:88-90`, `wallets_page.dart:348-350`) | Centralize accessibility scaling policy in one place; remove per-widget clamps; if clamping remains, keep only one pair of tokens and document rationale. |

---

## 5. Reusable Widgets and Consumers

The component consumer scan is generated from all 143 `lib/` files in Appendix C (41 component/function entries, with per-consumer call counts). Summary of the verified reusable surface:

### 5.1 Core shared widgets (`lib/core/widgets/`, 19 files)

| Component / API | Consumer files (count) | Consumers (file(call count)) |
|---|---:|---|
| `AppButton` | 15 | `app_dialog.dart(2)`, `app_state_view.dart(1)`, `app_text_field.dart(1)`, `onboarding_panel.dart(1)`, `onboarding_slide.dart(1)`, `overview_page.dart(6)`, `transaction_detail_page.dart(3)`, `transaction_form_page.dart(3)`, `transfer_detail_page.dart(3)`, `transfer_form_page.dart(3)`, `wallets_page.dart(4)`, `wallet_details_page.dart(5)`, `wallet_form_page.dart(3)`, `wallet_activity_filters.dart(2)`, `wallet_filters_sheet.dart(2)` |
| `AppCard` | 17 | `app_dialog.dart(2)`, `app_dropdown_field.dart(2)`, `app_state_view.dart(1)`, `onboarding_panel.dart(1)`, `overview_page.dart(2)`, `settings_group.dart(1)`, `theme_selector.dart(1)`, `app_bottom_nav.dart(1)`, `transactions_page.dart(1)`, `transaction_detail_page.dart(1)`, `transaction_form_page.dart(2)`, `transfer_detail_page.dart(1)`, `transfer_form_page.dart(2)`, `wallet_filters_sheet.dart(2)`, `wallet_list_tile.dart(1)`, `wallet_visuals.dart(1)`, `currency_picker_dialog.dart(1)` |
| `AppStateView` | 13 | `overview_page.dart(3)`, `transactions_page.dart(3)`, `transaction_detail_page.dart(2)`, `transaction_form_page.dart(1)`, `transfer_detail_page.dart(2)`, `transfer_form_page.dart(1)`, `wallets_page.dart(4)`, `wallet_details_page.dart(3)`, `wallet_form_page.dart(1)`, `wallet_transactions_page.dart(3)`, `wallet_activity_list.dart(1)`, `wallet_picker_sheet.dart(4)`, `currency_picker_dialog.dart(1)` |
| `AppTextField` | 7 | `app_dropdown_field.dart(1)`, `transaction_form_page.dart(4)`, `transfer_form_page.dart(2)`, `wallets_page.dart(3)`, `wallet_form_page.dart(4)`, `wallet_picker_sheet.dart(3)`, `currency_picker_dialog.dart(3)` |
| `AppIconBadge` | 7 | `app_dialog.dart(2)`, `settings_tile.dart(1)`, `wallet_details_page.dart(2)`, `wallet_activity_list.dart(1)`, `wallet_filters_sheet.dart(1)`, `wallet_list_tile.dart(1)`, `wallet_visuals.dart(1)` |
| `AppLabelValueRow` | 4 | `transaction_detail_page.dart(7)`, `transaction_form_page.dart(3)`, `transfer_detail_page.dart(5)`, `transfer_form_page.dart(3)` |
| `AppSelectField` | 4 | `app_field_shell.dart(1)`, `transaction_form_page.dart(2)`, `transfer_form_page.dart(2)`, `wallet_form_page.dart(1)` |
| `AppSectionLabel` | 5 | `settings_section.dart(1)`, `wallet_details_page.dart(1)`, `wallet_form_page.dart(2)`, `wallet_picker_sheet.dart(1)`, `currency_picker_dialog.dart(1)` |
| `AppSnackBar` | 4 | `transaction_detail_page.dart(1)`, `transfer_detail_page.dart(1)`, `transfer_form_page.dart(1)`, `wallet_dialogs.dart(8)` |
| `showAppDialog` / `AppDialog` | 3 each | `main_screen.dart(1)`, `wallet_dialogs.dart(1)`, `currency_picker_dialog.dart(3)` for `showAppDialog`; `main_screen.dart(1)`, `wallet_dialogs.dart(1)`, `currency_picker_dialog.dart(2)` for `AppDialog` |
| `AppDropdownField` | 3 | `app_field_shell.dart(1)`, `transaction_form_page.dart(2)`, `wallet_form_page.dart(1)` |
| `showAppDateRangePicker` | 3 | `transactions_page.dart(1)`, `wallet_details_page.dart(1)`, `wallet_transactions_page.dart(1)` |
| `AppPageAppBar` | 3 | `placeholder_page.dart(1)`, `transactions_page.dart(1)`, `wallets_page.dart(1)` |
| `showAppBottomSheet` | 2 | `wallet_form_page.dart(2)`, `wallet_picker_sheet.dart(1)` |
| `showAppDatePicker` | 2 | `transaction_form_page.dart(1)`, `transfer_form_page.dart(1)` |
| `AppFieldActionButton` | 2 | `wallets_page.dart(1)`, `wallet_picker_sheet.dart(1)` |
| `AppFieldError` | 2 | `app_field_shell.dart(1)`, `app_text_field.dart(2)` |
| `AppFieldShell` | 2 | `app_dropdown_field.dart(1)`, `app_select_field.dart(1)` |
| `AppFilterChipGroup` | 1 | `wallet_filters_sheet.dart(4)` |
| `showAppOverlay` | 1 | `wallets_page.dart(1)` |
| `PlaceholderPage` | 3 | `calculators_page.dart(1)`, `insights_page.dart(1)`, `notifications_page.dart(1)` |

Note: `AppSnackBar`/`showAppDialog` are helpers in `app_snack_bar.dart`/`app_dialog.dart`; `showAppBottomSheet`, `showAppDatePicker`, and `showAppDateRangePicker` are the picker APIs in `app_pickers.dart`; `showAppOverlay` is in `app_overlay.dart`; `AppFilterChipGroup` is in `app_filter_pills.dart`; `AppSectionLabel` is in `app_section_label.dart`.

### 5.2 Feature / shared-domain widgets and helpers

| Component / helper | Consumer files | Consumers |
|---|---:|---|
| `WalletCard` | 6 | `wallets_page.dart`, `wallet_details_page.dart(2)`, `wallet_form_page.dart`, `wallet_activity_list.dart`, `wallet_picker_sheet.dart`, `wallet_summary_card.dart` |
| `WalletIconBadge` | 3 | `transaction_form_page.dart`, `transfer_form_page.dart`, `wallet_picker_sheet.dart` |
| `WalletSummaryCard` | 2 | `overview_page.dart`, `wallets_page.dart` |
| `WalletListTile` | 1 | `wallets_page.dart` |
| `CreditUtilizationIndicator` | 1 | `wallet_list_tile.dart` |
| `WalletActivityList` | 3 | `transactions_page.dart`, `wallet_details_page.dart`, `wallet_transactions_page.dart` |
| `WalletActivityFiltersBar` | 3 | `transactions_page.dart`, `wallet_details_page.dart`, `wallet_transactions_page.dart` |
| `WalletFiltersSheet` | 1 | `wallets_page.dart` |
| `SettingsSection` | 1 | `settings_page.dart(2)` |
| `SettingsGroup` | 1 | `settings_page.dart(1)` |
| `SettingsTile` | 2 | `settings_page.dart(1)`, `settings_group.dart(4)` |
| `ThemeSelector` | 1 | `settings_page.dart(1)` |
| `PageDots` | 1 | `onboarding_panel.dart(1)` |
| `OnboardingHero` | 1 | `onboarding_page.dart(1)` |
| `OnboardingPanel` | 1 | `onboarding_page.dart(1)` |
| `showCurrencyDialog` | 3 | `overview_page.dart`, `settings_page.dart`, `wallets_page.dart` |
| `showCurrencySelectionDialog` | 1 | `wallet_form_page.dart` |
| `CurrencySymbolChip` | 1 | `currency_picker_dialog.dart` |
| `refreshFinancialState` | 5 | `transactions_page.dart(1)`, `transaction_detail_page.dart(2)`, `transaction_form_page.dart(1)`, `transfer_detail_page.dart(2)`, `transfer_form_page.dart(1)` |

### 5.3 Reusability gaps and extraction targets

- **Duplicate transaction/transfer UI:** `_creditCardSummary` (`transaction_form_page.dart:366-429` vs `transfer_form_page.dart:781-843`), wallet selector (`transaction_form_page.dart:517-567` vs `transfer_form_page.dart:683-779`), `_paymentMethodLabel` (`transaction_form_page.dart:357-365` vs `transaction_detail_page.dart:136-144`), and the two detail pages (`transaction_detail_page.dart:147-330` vs `transfer_detail_page.dart:130-293`). Extract shared `CreditCardSummary`, `WalletSelectorField`, `PaymentMethodLabel`, and `RecordDetailView`/action-bar widgets into `lib/shared/finance/`.
- **Credit utilization:** logic and display reimplemented in `credit_utilization.dart:10-44`, `wallet_summary_card.dart:177-319`, `wallet_list_tile.dart:201-275`, and `wallet_details_page.dart:589-710`; one shared widget with thresholds from `credit_utilization.dart` should serve all three consumers.
- **Wallet activity/list tooling:** `WalletActivityList`, `WalletActivityFiltersBar`, `WalletFiltersSheet`, and `wallet_picker_sheet.dart` duplicate filter/sort/search/date-range affordances; `transactions_page.dart:82-113` duplicates date-range picking already available through `showAppDateRangePicker` consumers at `wallet_details_page.dart`/`wallet_transactions_page.dart`.
- **Wallet form sheets:** icon and color sheets (`wallet_form_page.dart:199-313`) duplicate shape/padding/selection grid; extract a shared picker sheet.
- **Formatting:** `formatWalletDetailAmount`/`_pow10` (`wallet_visuals.dart:159-187`) duplicate `formatMinorUnits`/`formatMinorUnitsForCode` (`currency_amount.dart:47-53`); consolidate in `lib/shared/currency/utils/currency_amount.dart`.
- **Cubit mutation pattern:** the same `_mutate` wrapper is reimplemented in 9 cubits (`recurring_cubit.dart:51`, `wallet_cubit.dart:162`, `transfer_cubit.dart:65`, `transaction_cubit.dart:107`, `app_settings_cubit.dart:33`, `budget_cubit.dart:51`, `notification_cubit.dart:34`, `category_cubit.dart:49`, `savings_cubit.dart:53`); extract a shared mixin/base helper with consistent error mapping (also fixing the 27 error leaks centrally).
- **Under-used shared kit:** `AppFilterChipGroup` (1 consumer), `showAppOverlay` (1), `showCurrencySelectionDialog` (1), `CreditUtilizationIndicator` (1), `ThemeSelector` (1), `SettingsSection` (1), `SettingsGroup` (1) have single consumers each; keep them but verify they are the canonical implementation rather than wrappers around duplicated UI.
- **Feature-owned shared widgets:** `WalletSummaryCard`, `WalletListTile`, `WalletIconBadge`, `WalletPickerSheet`, `WalletActivity*`, `credit_utilization.dart`, and `wallet_visuals.dart` are imported across features (Appendix K.1), so they belong in `lib/shared/finance/` rather than `features/wallets/`.

---

## 6. Prioritized Fix Plan

### P0 - Correctness, safety, and highest-leverage duplication (first)

| # | Action | Files / lines | Why | Acceptance check |
|---|---|---|---|---|
| 1 | Pass the selected filter into the wallet activity repository query; add cubit/repository coverage | `wallet_details_cubit.dart:78,96-101,109`; `wallet_details_state.dart:38-39`; `wallet_repository.dart` `getWalletActivities` | Fixes wrong query/filter bypass and over-fetching; in-memory filter can remain as a guard or be removed after tests | Test asserts repository receives `WalletActivityFilter` matching selection and only filtered rows are returned; `flutter analyze` + tests pass |
| 2 | Introduce a single error-mapping layer and remove all 27 raw `error.toString()` displays | 21 cubit sites + 6 page/dialog sites (Appendix J.1); `app.dart`; `lib/core`/`shared` | Stops leaking SQL/runtime details to users and centralizes localization-safe messages | `rg "error\\.toString\\(\\)" lib` returns only logging/mapper internals; tests cover each error state/snackbar using `AppStrings` values |
| 3 | Fix silent error swallowing and unguarded startup | `bootstrap.dart:18-24`; `app_database.dart:41-45`; `overview_page.dart:47-56`; `transaction_detail_page.dart:74-78`; `wallet_form_page.dart:128`; `financial_refresh.dart:10-16` | Prevents app launch failure with no UI and hides partial failures | Bootstrap failure renders retry/error screen; catches are typed; no empty `catch (_)` remains except documented cleanup cases; add failure tests |
| 4 | Extract shared financial widgets/logic and collapse duplicate forms/details | `transaction_form_page.dart:357-429,517-567`; `transfer_form_page.dart:683-843`; `transaction_detail_page.dart:147-330`; `transfer_detail_page.dart:130-293`; `wallet_summary_card.dart:177-319`; `wallet_list_tile.dart:201-275`; `wallet_details_page.dart:589-710`; `wallet_visuals.dart:159-187`; `credit_utilization.dart:10-44` | Removes 1,000+ lines of duplicated UI/formatting and makes bug fixes single-source | Shared widgets in `lib/shared/finance/` used by both transaction/transfer/wallet flows; golden/widget tests for both flows pass; no duplicate `_creditCardSummary`/`_paymentMethodLabel`/formatter definitions |
| 5 | Replace string-matched validation/error remap with typed domain errors and one validation source | `transfer_form_page.dart:507-533,590-598`; `transfer_repository.dart:21,38,57,151,191,234,268,281,293,301`; `wallet_repository.dart:532-578`; `app_strings.dart` fragments | Eliminates brittle English-substring coupling and duplicate rules | UI maps error codes to `AppStrings`; tests cover insufficient balance, over-limit payment, same wallet, currency mismatch, inactive wallet |

### P1 - Token cleanup, state hygiene, and resilience (next)

| # | Action | Files / lines | Why | Acceptance check |
|---|---|---|---|---|
| 6 | Consolidate duplicate color/alpha tokens; remove or adopt unused tokens and stale assets | Section 4.2; `app_colors.dart:10-221`; `app_palette.dart:203-249`; `app_dimensions.dart:41`; `app_insets.dart:7-64`; `app_motion.dart:16-50`; `app_text_style.dart` (`xxl`); `app_assets.dart:2-3`; `pubspec.yaml:74` | Reduces token drift and dead surface | Single base declaration per hex/alpha; zero unused-token findings from updated scan; no missing assets declared in `pubspec.yaml` |
| 7 | Replace raw insets/styles/alpha/elevation with tokens; add missing tokens | `wallet_details_page.dart:425,227,386,390,562,841,847,1217`; `wallet_picker_sheet.dart:179-194,536,547`; `wallet_visuals.dart:72-86,147,209-211,298,314`; `theme_selector.dart:27-28,93,205,239,325`; `app_theme.dart:78-86,237-596`; all Appendix E/F/D entries | Makes tokens actually control UI and removes magic values | Scan shows zero raw alpha literals/fallback fonts/elevation literals; raw inset count materially reduced via `AppInsets`/`AppGap`/bottom-inset helper; visual diff/golden tests pass |
| 8 | Remove text-scale clamps; make layouts resilient | `app.dart:129-133`; `overview_page.dart:159-161`; `app_bottom_nav.dart:88-90`; `wallets_page.dart:348-350`; `main_screen.dart:130`; `theme_selector.dart:27-28`; `wallet_picker_sheet.dart:179-194`; `wallet_details_page.dart:787-827` | Restores accessibility scaling and prevents keyboard/overflow issues | Widget tests at 320px width, landscape, `textScaleFactor` 1.3/2.0 with keyboard insets show no overflow; theme selector and picker remain usable |
| 9 | Decompose large pages/builds | Appendix M top builds: `transaction_form_page.dart:432-749`; `wallet_picker_sheet.dart:176-441,515-642`; `wallet_form_page.dart:431-667`; `wallet_filters_sheet.dart:76-272`; `overview_page.dart:110-287`; `wallet_details_page.dart:165-309,422-543,601-710,969-1086`; `transaction_detail_page.dart:147-292`; `transfer_form_page.dart:846-991`; `transfer_detail_page.dart:130-256`; `wallet_summary_card.dart:32-170,191-319`; `transactions_page.dart:205-311`; `onboarding_panel.dart:33-133` | Improves testability and reduces merge/regression risk | No `build` > ~100 lines; each page split into named section widgets; no new analyzer warnings |
| 10 | Fix state/data hygiene: parallelize independent loads, remove USD fallback, await onboarding/category, scope providers, remove dead features or wire them | `wallet_details_cubit.dart:82-96`; `financial_refresh.dart:33-47`; `transactions_page.dart:79`; `budget_cubit.dart:16-28`; `transaction_form_page.dart:247,261,453`; `transfer_form_page.dart:165`; `wallets_page.dart:341`; `wallet_form_page.dart:61,120`; `onboarding_page.dart:59-62`; `app.dart:46,50-106`; placeholder pages | Removes hidden races/fallbacks, improves performance, trims inactive modules | Parallel load tests; no `Currency.usd` fallback in forms/pages; onboarding persistence failure surfaces; only active providers registered; dead modules removed or explicitly marked |
| 11 | Wrap multi-write repository paths in transactions and add validation; replace `StateError` with typed errors | `budget_repository.dart`, `savings_repository.dart`, `category_repository.dart` (no `.transaction(` calls), plus other 7 repositories with zero calls; `recurring_repository.dart:91,108` | Atomicity and invariant consistency | Tests simulate mid-operation failures and verify rollback/no partial rows; repository validation tests |
| 12 | Use `AppRoutes` helpers, typed query parsing, router `errorBuilder`/`redirect` | `app_router.dart:65-67,78,91,98,109-117,123,136,150-153,159,172`; `app_routes.dart:4,11-23`; `overview_page.dart:100`; `wallet_details_page.dart:68-71` | Removes magic route strings and stale tab comment | All route `path`/push calls use helpers; invalid ID/query shows error page; comment says 4 tabs |
| 13 | Remove legacy `destructive` flag and standardize `variant`; split theme builder/palette; clean `wallet_picker_sheet` sentinel | `app_button.dart:67-192`; `transaction_detail_page.dart:301-309`; `transfer_detail_page.dart:265-272`; `app_theme.dart`; `app_palette.dart`; `wallet_picker_sheet.dart:25` | Removes dual APIs, reduces 600+ line files, removes magic sentinel | Deprecated flag removed; callers compile; theme files split by component; picker returns typed result |

### P2 - Polish and long-term quality

| # | Action | Files / lines | Why | Acceptance check |
|---|---|---|---|---|
| 14 | Replace hardcoded English domain/repository/dialog copy with error codes + `AppStrings`; remove dead `AppStrings` keys | Appendix I.2; `transfer_repository.dart`; `wallet_repository.dart:484-495,532-578`; `wallet_history.dart:38-88`; `wallet_dialogs.dart:129-130`; `database_migrations.dart:26-27`; `recurring_repository.dart:91,108`; Section 4.2 (`AppStrings`) | Localization readiness and removes duplicated copy | No user-facing English literals in repository/domain/dialog; dead keys removed; `flutter analyze` clean |
| 15 | Clean small UI items: exit helper, `_moving` guard try/finally, splash delay, duplicate `SystemNavigator.pop`, Analytics/Insights naming, custom bottom nav review | `main_screen.dart:31-105`; `app_bottom_nav.dart:44,75-77,237`; `splash_cubit.dart:15-18`; `splash_page.dart` | Small correctness/accessibility/latency polish | `_moving` resets in `finally`; one exit path; splash hold configurable/short; naming consistent; navigation bar semantics tested |
| 16 | Split test monoliths and add feature test coverage | `test/features/wallets/wallet_management_widget_test.dart` 5,345 lines; `wallet_summary_card_test.dart` 1,649 lines; 3 flat tests under `test/features/`; missing feature test folders in Appendix B | 19 test files / 11,153 lines, but wallet tests are concentrated and there are no test folders for transactions, transfers, settings, onboarding, or shell (and no UI tests for those flows; repository logic is partly covered by the flat tests) | Focused test files per feature; UI/widget tests for transactions, transfers, settings, onboarding, shell, error mapper, token/layout regression |
| 17 | Adopt or prune unused motion/insets/gap tokens; document token usage | `app_motion.dart:16,37,47,50`; `app_insets.dart:7-64`; `app_dimensions.dart:41`; `app_text_style.dart` | Token system hygiene | README/comment guidance; no unused exports or documented exceptions |

---

## 7. Coverage and Verification

### 7.1 Scope checked

- **All `lib/` Dart files:** 143 of 143 files read and scanned (23,332 lines). No generated Dart files exist in `lib/` (`*.g.dart`, `*.freezed.dart`, `*.mocks.dart`: 0 matches), so 100% of `lib/` Dart files were checked.
- **Full file inventory and line counts:** Appendix A (143 rows).
- **Feature inventory and tests:** Appendix B (20 features, tests per feature; total test files 19 / 11,153 lines).
- **Token usage:** every `AppDim`, `AppInsets`, `AppGap`, `AppMotion`, `AppTextStyle`, `AppColors`, `AppPalette`, `AppAssets`, and `AppStrings` member counted via `tokens_usage.mjs` plus manual `rg` verification for internal usage (`app_colors.dart:108`; `app_palette.dart:203,236,243,249`; `app_insets.dart:5` doc comment); Appendix N has the raw counts.
- **Exhaustive scans over all 143 `lib/` files (all occurrences listed in appendices):**
  - Colors/opacity: 26 hits (Appendix D.1), semantic color uses 15 (D.2).
  - Raw insets: 72 feature/shared starts (E.1), 24 core-widget lines (E.2), 24 resolved multiline insets (E.3), 18 numeric line-heights/sizes (E.4).
  - Inline typography overrides: 63 (F).
  - Motion: 2 hits, both domain recurrence `Duration(days:)` (G).
  - Asset paths: 12 (H.1); hardcoded string candidates: 14, all comments/interpolation (H.2).
  - Single-quoted literals: 180 (I.1); human-readable strings: 43 (I.2); all extracted single-quoted strings: 346 (I.3); `AppStrings` usage by file: 35 (I.4).
  - Error handling: 29 error-leak candidates = 27 real + 2 false positives (J.1); try/catch 67 lines = 35 `try` + 32 `catch` (27 leaking + 5 swallowing) (J.2).
  - Architecture/dependencies: 60 cross-feature hits = 47 cross-feature + 13 same-feature false positives (K.1); 59 presentation-to-presentation/layer imports (K.2); 94 dynamic provider reads (K.3); 233 declarations (K.4).
  - Responsive/layout: 149 responsive hits (L.1); 139 Column/Row/Expanded/Flexible/Stack layout lines (L.2).
  - Build methods: 90 methods with line ranges/lengths (M).
  - Reusable component consumers: 41 entries (C).
- **Supporting files reviewed:** `pubspec.yaml` (assets `assets/Logo/`, `assets/Images/`, `assets/Icons/` at `:72-74`; `assets/Icons/` is empty), `analysis_options.yaml`, `assets/` actual files (`assets/Logo/main_logo.png`, `assets/Images/onboarding1.png`, `onboarding2.png`, `onboarding3.png`; `assets/Logo/avenlo_light_logo.png` and `avenlo_dark_logo.png` are deleted in the working tree), and `git status --short` for pre-existing changes.
- **Tests:** inventory of 19 test files and their line counts/feature mapping; test-only token usages verified with `rg`; tests were not audited line-by-line for code quality (outside requested `lib/` scope).

### 7.2 Skipped / out of scope

- **Generated files:** none in `lib/` (nothing skipped for generation).
- **Platform runner folders** (`android/`, `ios/`, `web/`, `linux/`, `macos/`, `windows/`): not audited; native/platform project code is outside the Flutter `lib/` audit. Asset/icon deletions were noted only where they affect `AppAssets` (`logoLight`/`logoDark`).
- **Test files:** not audited for quality/duplication line-by-line; only inventoried and used to verify test-only token usage and coverage (outside the requested 143-file `lib/` scan).
- **Runtime/device testing:** none performed; findings are static analysis and source verification (no emulator/simulator runs). Overflow/responsiveness items are code-level risks, not runtime-measured exceptions.
- **Pre-existing worktree modifications/untracked files:** left untouched (`lib/core/utils/app_focus.dart`, `lib/core/widgets/app_page_app_bar.dart`, `test/core/widgets/`, plus staged/unstaged modifications); audited as current code, not attributed to the auditor.
- **Android/iOS app icons and font binaries:** not audited beyond existence/asset declarations.

### 7.3 `flutter analyze`

Command run from `D:\AVENLO\App\avenlo` with the project’s existing `analysis_options.yaml`:

```text
No issues found! (ran in 6.4s)
```

### 7.4 Report limitations

- Static audit only: no runtime profiling, database query plans, or device layout traces were collected.
- Severity ratings are based on static impact; e.g., wallet filter bypass currently displays correct in-memory results, so it is rated High for data-access/performance/architecture risk rather than immediate user-visible wrong data.
- Appendix hits are machine scans; false positives and non-UI contexts are explicitly labeled (motion = 2 domain recurrences; hardcoded strings = doc comments/interpolation; error leak = 2 false positives; cross-feature = 13 same-feature self-imports).
- `tokens_usage.mjs` excludes token definition files, so token members used only inside their own definition file are annotated separately (`amberWallet`, 4 `AppPalette` alphas).

---

# Appendices: Exhaustive Scan Occurrences
Generated from the 143-file `lib/` scan and supporting files. Every occurrence behind the report summaries is listed below. File line counts use Node `split(/\r?\n/).length` (matching the 23,332-line inventory). Masks/escapes are markdown-table escapes only (a literal `|` in source is displayed as `\|`).

---

## Appendix A: Full File Inventory (143 files, 23332 lines)

| # | File | Lines |
|---|---|---|
| 1 | `lib/app/app.dart` | 142 |
| 2 | `lib/app/bootstrap.dart` | 26 |
| 3 | `lib/app/router/app_router.dart` | 181 |
| 4 | `lib/app/router/app_routes.dart` | 25 |
| 5 | `lib/app/router/app_transitions.dart` | 109 |
| 6 | `lib/core/constants/app_assets.dart` | 10 |
| 7 | `lib/core/constants/app_dimensions.dart` | 132 |
| 8 | `lib/core/constants/app_insets.dart` | 66 |
| 9 | `lib/core/constants/app_motion.dart` | 61 |
| 10 | `lib/core/constants/app_strings.dart` | 364 |
| 11 | `lib/core/database/app_database.dart` | 106 |
| 12 | `lib/core/database/database_migrations.dart` | 41 |
| 13 | `lib/core/database/schema/database_schema_v1.dart` | 1152 |
| 14 | `lib/core/database/schema/database_schema_v2.dart` | 81 |
| 15 | `lib/core/database/validation/iso_currency_codes.dart` | 160 |
| 16 | `lib/core/extensions/context_ext.dart` | 13 |
| 17 | `lib/core/finance/finance_math.dart` | 176 |
| 18 | `lib/core/theme/app_colors.dart` | 227 |
| 19 | `lib/core/theme/app_palette.dart` | 587 |
| 20 | `lib/core/theme/app_text_style.dart` | 140 |
| 21 | `lib/core/theme/app_theme.dart` | 648 |
| 22 | `lib/core/utils/app_date_formats.dart` | 27 |
| 23 | `lib/core/utils/app_focus.dart` | 10 |
| 24 | `lib/core/utils/app_size.dart` | 53 |
| 25 | `lib/core/utils/id_generator.dart` | 18 |
| 26 | `lib/core/widgets/app_button.dart` | 518 |
| 27 | `lib/core/widgets/app_card.dart` | 109 |
| 28 | `lib/core/widgets/app_dialog.dart` | 294 |
| 29 | `lib/core/widgets/app_dropdown_field.dart` | 311 |
| 30 | `lib/core/widgets/app_field_action_button.dart` | 90 |
| 31 | `lib/core/widgets/app_field_error.dart` | 82 |
| 32 | `lib/core/widgets/app_field_shell.dart` | 85 |
| 33 | `lib/core/widgets/app_filter_pills.dart` | 134 |
| 34 | `lib/core/widgets/app_icon_badge.dart` | 88 |
| 35 | `lib/core/widgets/app_label_value_row.dart` | 167 |
| 36 | `lib/core/widgets/app_overlay.dart` | 101 |
| 37 | `lib/core/widgets/app_page_app_bar.dart` | 72 |
| 38 | `lib/core/widgets/app_pickers.dart` | 76 |
| 39 | `lib/core/widgets/app_section_label.dart` | 23 |
| 40 | `lib/core/widgets/app_select_field.dart` | 49 |
| 41 | `lib/core/widgets/app_snack_bar.dart` | 40 |
| 42 | `lib/core/widgets/app_state_view.dart` | 147 |
| 43 | `lib/core/widgets/app_text_field.dart` | 301 |
| 44 | `lib/core/widgets/placeholder_page.dart` | 52 |
| 45 | `lib/features/attachments/data/models/attachment_model.dart` | 46 |
| 46 | `lib/features/attachments/data/repositories/attachment_repository.dart` | 32 |
| 47 | `lib/features/audit/data/models/audit_log_model.dart` | 59 |
| 48 | `lib/features/audit/data/repositories/audit_log_repository.dart` | 57 |
| 49 | `lib/features/backup/data/models/backup_history_model.dart` | 69 |
| 50 | `lib/features/backup/data/repositories/backup_repository.dart` | 49 |
| 51 | `lib/features/budgets/data/models/budget_model.dart` | 144 |
| 52 | `lib/features/budgets/data/repositories/budget_repository.dart` | 93 |
| 53 | `lib/features/budgets/presentation/cubit/budget_cubit.dart` | 62 |
| 54 | `lib/features/budgets/presentation/cubit/budget_state.dart` | 32 |
| 55 | `lib/features/calculators/data/models/calculator_history_model.dart` | 64 |
| 56 | `lib/features/calculators/data/repositories/calculator_history_repository.dart` | 36 |
| 57 | `lib/features/calculators/presentation/pages/calculators_page.dart` | 15 |
| 58 | `lib/features/categories/data/models/category_model.dart` | 74 |
| 59 | `lib/features/categories/data/repositories/category_repository.dart` | 87 |
| 60 | `lib/features/categories/presentation/cubit/category_cubit.dart` | 64 |
| 61 | `lib/features/categories/presentation/cubit/category_state.dart` | 26 |
| 62 | `lib/features/insights/presentation/pages/insights_page.dart` | 16 |
| 63 | `lib/features/notifications/data/models/notification_model.dart` | 59 |
| 64 | `lib/features/notifications/data/repositories/notification_repository.dart` | 46 |
| 65 | `lib/features/notifications/presentation/cubit/notification_cubit.dart` | 45 |
| 66 | `lib/features/notifications/presentation/cubit/notification_state.dart` | 29 |
| 67 | `lib/features/notifications/presentation/pages/notifications_page.dart` | 15 |
| 68 | `lib/features/onboarding/cubit/onboarding_cubit.dart` | 15 |
| 69 | `lib/features/onboarding/presentation/pages/onboarding_page.dart` | 154 |
| 70 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart` | 178 |
| 71 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart` | 104 |
| 72 | `lib/features/onboarding/presentation/widgets/page_dots.dart` | 38 |
| 73 | `lib/features/overview/presentation/pages/overview_page.dart` | 383 |
| 74 | `lib/features/recurring/data/models/recurring_model.dart` | 107 |
| 75 | `lib/features/recurring/data/repositories/recurring_repository.dart` | 144 |
| 76 | `lib/features/recurring/domain/recurrence_calculator.dart` | 80 |
| 77 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart` | 62 |
| 78 | `lib/features/recurring/presentation/cubit/recurring_state.dart` | 26 |
| 79 | `lib/features/reports/data/models/saved_report_model.dart` | 62 |
| 80 | `lib/features/reports/data/repositories/saved_report_repository.dart` | 32 |
| 81 | `lib/features/savings/data/models/savings_model.dart` | 174 |
| 82 | `lib/features/savings/data/repositories/savings_repository.dart` | 117 |
| 83 | `lib/features/savings/presentation/cubit/savings_cubit.dart` | 64 |
| 84 | `lib/features/savings/presentation/cubit/savings_state.dart` | 32 |
| 85 | `lib/features/settings/data/models/app_setting_model.dart` | 26 |
| 86 | `lib/features/settings/data/repositories/settings_repository.dart` | 59 |
| 87 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart` | 44 |
| 88 | `lib/features/settings/presentation/cubit/app_settings_state.dart` | 26 |
| 89 | `lib/features/settings/presentation/pages/settings_page.dart` | 93 |
| 90 | `lib/features/settings/presentation/widgets/settings_group.dart` | 44 |
| 91 | `lib/features/settings/presentation/widgets/settings_section.dart` | 58 |
| 92 | `lib/features/settings/presentation/widgets/settings_tile.dart` | 109 |
| 93 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 334 |
| 94 | `lib/features/shell/presentation/pages/main_screen.dart` | 188 |
| 95 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart` | 237 |
| 96 | `lib/features/splash/presentation/cubit/splash_cubit.dart` | 20 |
| 97 | `lib/features/splash/presentation/pages/splash_page.dart` | 75 |
| 98 | `lib/features/tags/data/models/tag_model.dart` | 27 |
| 99 | `lib/features/tags/data/repositories/tag_repository.dart` | 80 |
| 100 | `lib/features/transactions/data/models/transaction_model.dart` | 128 |
| 101 | `lib/features/transactions/data/repositories/transaction_repository.dart` | 153 |
| 102 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart` | 120 |
| 103 | `lib/features/transactions/presentation/cubit/transaction_state.dart` | 27 |
| 104 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart` | 330 |
| 105 | `lib/features/transactions/presentation/pages/transaction_form_page.dart` | 751 |
| 106 | `lib/features/transactions/presentation/pages/transactions_page.dart` | 313 |
| 107 | `lib/features/transfers/data/models/transfer_model.dart` | 61 |
| 108 | `lib/features/transfers/data/repositories/transfer_repository.dart` | 334 |
| 109 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart` | 78 |
| 110 | `lib/features/transfers/presentation/cubit/transfer_state.dart` | 26 |
| 111 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart` | 293 |
| 112 | `lib/features/transfers/presentation/pages/transfer_form_page.dart` | 993 |
| 113 | `lib/features/wallets/data/models/wallet_activity.dart` | 111 |
| 114 | `lib/features/wallets/data/models/wallet_history.dart` | 90 |
| 115 | `lib/features/wallets/data/models/wallet_model.dart` | 215 |
| 116 | `lib/features/wallets/data/models/wallet_query.dart` | 103 |
| 117 | `lib/features/wallets/data/models/wallet_summary.dart` | 179 |
| 118 | `lib/features/wallets/data/repositories/wallet_repository.dart` | 579 |
| 119 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart` | 175 |
| 120 | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart` | 120 |
| 121 | `lib/features/wallets/presentation/cubit/wallet_details_state.dart` | 73 |
| 122 | `lib/features/wallets/presentation/cubit/wallet_state.dart` | 64 |
| 123 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 1261 |
| 124 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 844 |
| 125 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart` | 182 |
| 126 | `lib/features/wallets/presentation/pages/wallets_page.dart` | 458 |
| 127 | `lib/features/wallets/presentation/utils/financial_refresh.dart` | 49 |
| 128 | `lib/features/wallets/presentation/widgets/credit_utilization.dart` | 166 |
| 129 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart` | 101 |
| 130 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart` | 227 |
| 131 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart` | 193 |
| 132 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart` | 274 |
| 133 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart` | 357 |
| 134 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart` | 644 |
| 135 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart` | 321 |
| 136 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart` | 377 |
| 137 | `lib/main.dart` | 8 |
| 138 | `lib/shared/appearance/cubit/theme_cubit.dart` | 20 |
| 139 | `lib/shared/currency/cubit/currency_cubit.dart` | 24 |
| 140 | `lib/shared/currency/model/currency_model.dart` | 242 |
| 141 | `lib/shared/currency/utils/currency_amount.dart` | 70 |
| 142 | `lib/shared/currency/widgets/currency_picker_dialog.dart` | 445 |
| 143 | `lib/shared/currency/widgets/currency_symbol_chip.dart` | 48 |


---

## Appendix B: Feature Inventory and Test Tree

Feature inventory counts (from scan): 20 feature folders, 92 files, 9 test files inside feature folders.

| Feature | Files | Tests in featureInventory | Files (complete) |
|---|---|---|---|
| `attachments` | 2 | 0 | `lib/features/attachments/data/models/attachment_model.dart`<br>`lib/features/attachments/data/repositories/attachment_repository.dart` |
| `audit` | 2 | 0 | `lib/features/audit/data/models/audit_log_model.dart`<br>`lib/features/audit/data/repositories/audit_log_repository.dart` |
| `backup` | 2 | 0 | `lib/features/backup/data/models/backup_history_model.dart`<br>`lib/features/backup/data/repositories/backup_repository.dart` |
| `budgets` | 4 | 0 | `lib/features/budgets/data/models/budget_model.dart`<br>`lib/features/budgets/data/repositories/budget_repository.dart`<br>`lib/features/budgets/presentation/cubit/budget_cubit.dart`<br>`lib/features/budgets/presentation/cubit/budget_state.dart` |
| `calculators` | 3 | 0 | `lib/features/calculators/data/models/calculator_history_model.dart`<br>`lib/features/calculators/data/repositories/calculator_history_repository.dart`<br>`lib/features/calculators/presentation/pages/calculators_page.dart` |
| `categories` | 4 | 0 | `lib/features/categories/data/models/category_model.dart`<br>`lib/features/categories/data/repositories/category_repository.dart`<br>`lib/features/categories/presentation/cubit/category_cubit.dart`<br>`lib/features/categories/presentation/cubit/category_state.dart` |
| `insights` | 1 | 1 | `lib/features/insights/presentation/pages/insights_page.dart` |
| `notifications` | 5 | 1 | `lib/features/notifications/data/models/notification_model.dart`<br>`lib/features/notifications/data/repositories/notification_repository.dart`<br>`lib/features/notifications/presentation/cubit/notification_cubit.dart`<br>`lib/features/notifications/presentation/cubit/notification_state.dart`<br>`lib/features/notifications/presentation/pages/notifications_page.dart` |
| `onboarding` | 5 | 0 | `lib/features/onboarding/cubit/onboarding_cubit.dart`<br>`lib/features/onboarding/presentation/pages/onboarding_page.dart`<br>`lib/features/onboarding/presentation/widgets/onboarding_panel.dart`<br>`lib/features/onboarding/presentation/widgets/onboarding_slide.dart`<br>`lib/features/onboarding/presentation/widgets/page_dots.dart` |
| `overview` | 1 | 2 | `lib/features/overview/presentation/pages/overview_page.dart` |
| `recurring` | 5 | 1 | `lib/features/recurring/data/models/recurring_model.dart`<br>`lib/features/recurring/data/repositories/recurring_repository.dart`<br>`lib/features/recurring/domain/recurrence_calculator.dart`<br>`lib/features/recurring/presentation/cubit/recurring_cubit.dart`<br>`lib/features/recurring/presentation/cubit/recurring_state.dart` |
| `reports` | 2 | 0 | `lib/features/reports/data/models/saved_report_model.dart`<br>`lib/features/reports/data/repositories/saved_report_repository.dart` |
| `savings` | 4 | 0 | `lib/features/savings/data/models/savings_model.dart`<br>`lib/features/savings/data/repositories/savings_repository.dart`<br>`lib/features/savings/presentation/cubit/savings_cubit.dart`<br>`lib/features/savings/presentation/cubit/savings_state.dart` |
| `settings` | 9 | 0 | `lib/features/settings/data/models/app_setting_model.dart`<br>`lib/features/settings/data/repositories/settings_repository.dart`<br>`lib/features/settings/presentation/cubit/app_settings_cubit.dart`<br>`lib/features/settings/presentation/cubit/app_settings_state.dart`<br>`lib/features/settings/presentation/pages/settings_page.dart`<br>`lib/features/settings/presentation/widgets/settings_group.dart`<br>`lib/features/settings/presentation/widgets/settings_section.dart`<br>`lib/features/settings/presentation/widgets/settings_tile.dart`<br>`lib/features/settings/presentation/widgets/theme_selector.dart` |
| `shell` | 2 | 0 | `lib/features/shell/presentation/pages/main_screen.dart`<br>`lib/features/shell/presentation/widgets/app_bottom_nav.dart` |
| `splash` | 2 | 0 | `lib/features/splash/presentation/cubit/splash_cubit.dart`<br>`lib/features/splash/presentation/pages/splash_page.dart` |
| `tags` | 2 | 0 | `lib/features/tags/data/models/tag_model.dart`<br>`lib/features/tags/data/repositories/tag_repository.dart` |
| `transactions` | 7 | 0 | `lib/features/transactions/data/models/transaction_model.dart`<br>`lib/features/transactions/data/repositories/transaction_repository.dart`<br>`lib/features/transactions/presentation/cubit/transaction_cubit.dart`<br>`lib/features/transactions/presentation/cubit/transaction_state.dart`<br>`lib/features/transactions/presentation/pages/transactions_page.dart`<br>`lib/features/transactions/presentation/pages/transaction_detail_page.dart`<br>`lib/features/transactions/presentation/pages/transaction_form_page.dart` |
| `transfers` | 6 | 0 | `lib/features/transfers/data/models/transfer_model.dart`<br>`lib/features/transfers/data/repositories/transfer_repository.dart`<br>`lib/features/transfers/presentation/cubit/transfer_cubit.dart`<br>`lib/features/transfers/presentation/cubit/transfer_state.dart`<br>`lib/features/transfers/presentation/pages/transfer_detail_page.dart`<br>`lib/features/transfers/presentation/pages/transfer_form_page.dart` |
| `wallets` | 24 | 4 | `lib/features/wallets/data/models/wallet_activity.dart`<br>`lib/features/wallets/data/models/wallet_history.dart`<br>`lib/features/wallets/data/models/wallet_model.dart`<br>`lib/features/wallets/data/models/wallet_query.dart`<br>`lib/features/wallets/data/models/wallet_summary.dart`<br>`lib/features/wallets/data/repositories/wallet_repository.dart`<br>`lib/features/wallets/presentation/cubit/wallet_cubit.dart`<br>`lib/features/wallets/presentation/cubit/wallet_details_cubit.dart`<br>`lib/features/wallets/presentation/cubit/wallet_details_state.dart`<br>`lib/features/wallets/presentation/cubit/wallet_state.dart`<br>`lib/features/wallets/presentation/pages/wallets_page.dart`<br>`lib/features/wallets/presentation/pages/wallet_details_page.dart`<br>`lib/features/wallets/presentation/pages/wallet_form_page.dart`<br>`lib/features/wallets/presentation/pages/wallet_transactions_page.dart`<br>`lib/features/wallets/presentation/utils/financial_refresh.dart`<br>`lib/features/wallets/presentation/widgets/credit_utilization.dart`<br>`lib/features/wallets/presentation/widgets/wallet_activity_filters.dart`<br>`lib/features/wallets/presentation/widgets/wallet_activity_list.dart`<br>`lib/features/wallets/presentation/widgets/wallet_dialogs.dart`<br>`lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart`<br>`lib/features/wallets/presentation/widgets/wallet_list_tile.dart`<br>`lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart`<br>`lib/features/wallets/presentation/widgets/wallet_summary_card.dart`<br>`lib/features/wallets/presentation/widgets/wallet_visuals.dart` |
Test tree (all `test/**/*.dart` files, scanned at report time): 19 files, 11153 lines.

| # | Test file | Directory | Lines |
|---|---|---|---|
| 1 | `test/core/database/database_migration_test.dart` | `test/core/database` | 89 |
| 2 | `test/core/database/database_schema_test.dart` | `test/core/database` | 563 |
| 3 | `test/core/widgets/form_focus_test.dart` | `test/core/widgets` | 115 |
| 4 | `test/features/credit_card_repository_test.dart` | `test/features` | 553 |
| 5 | `test/features/finance_repositories_test.dart` | `test/features` | 413 |
| 6 | `test/features/insights/insights_page_test.dart` | `test/features/insights` | 26 |
| 7 | `test/features/notifications/notifications_page_test.dart` | `test/features/notifications` | 30 |
| 8 | `test/features/overview/overview_app_bar_test.dart` | `test/features/overview` | 172 |
| 9 | `test/features/overview/overview_page_test.dart` | `test/features/overview` | 67 |
| 10 | `test/features/recurring/recurrence_calculator_test.dart` | `test/features/recurring` | 58 |
| 11 | `test/features/transfer_flow_test.dart` | `test/features` | 474 |
| 12 | `test/features/wallets/wallet_management_cubit_test.dart` | `test/features/wallets` | 478 |
| 13 | `test/features/wallets/wallet_management_repository_test.dart` | `test/features/wallets` | 730 |
| 14 | `test/features/wallets/wallet_management_widget_test.dart` | `test/features/wallets` | 5345 |
| 15 | `test/features/wallets/wallet_summary_card_test.dart` | `test/features/wallets` | 1649 |
| 16 | `test/helpers/in_memory_storage.dart` | `test/helpers` | 32 |
| 17 | `test/shared/currency/currency_amount_test.dart` | `test/shared/currency` | 45 |
| 18 | `test/shared/currency/currency_cubit_test.dart` | `test/shared/currency` | 61 |
| 19 | `test/shared/currency/currency_picker_dialog_test.dart` | `test/shared/currency` | 253 |

Notes: 3 flat repository/flow tests live directly in `test/features/` (`credit_card_repository_test.dart`, `finance_repositories_test.dart`, `transfer_flow_test.dart`) and are not assigned to a feature subfolder by `featureInventory`. No test files exist under `test/features/transactions/`, `test/features/transfers/`, `test/features/settings/`, `test/features/onboarding/`, `test/features/shell/`, `test/features/budgets/`, `test/features/savings/`, `test/features/categories/`, `test/features/attachments/`, `test/features/audit/`, `test/features/backup/`, `test/features/calculators/`, `test/features/reports/`, or `test/features/tags/`.


---

## Appendix C: Reusable Component / Helper Consumers (41 entries)

| Component / API | Consumer files | Consumers (path(call count)) |
|---|---|---|
| `AppButton` | 15 files | `lib/core/widgets/app_dialog.dart(2), lib/core/widgets/app_state_view.dart(1), lib/core/widgets/app_text_field.dart(1), lib/features/onboarding/presentation/widgets/onboarding_panel.dart(1), lib/features/onboarding/presentation/widgets/onboarding_slide.dart(1), lib/features/overview/presentation/pages/overview_page.dart(6), lib/features/transactions/presentation/pages/transaction_detail_page.dart(3), lib/features/transactions/presentation/pages/transaction_form_page.dart(3), lib/features/transfers/presentation/pages/transfer_detail_page.dart(3), lib/features/transfers/presentation/pages/transfer_form_page.dart(3), lib/features/wallets/presentation/pages/wallets_page.dart(4), lib/features/wallets/presentation/pages/wallet_details_page.dart(5), lib/features/wallets/presentation/pages/wallet_form_page.dart(3), lib/features/wallets/presentation/widgets/wallet_activity_filters.dart(2), lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart(2)` |
| `AppCard` | 17 files | `lib/core/widgets/app_dialog.dart(2), lib/core/widgets/app_dropdown_field.dart(2), lib/core/widgets/app_state_view.dart(1), lib/features/onboarding/presentation/widgets/onboarding_panel.dart(1), lib/features/overview/presentation/pages/overview_page.dart(2), lib/features/settings/presentation/widgets/settings_group.dart(1), lib/features/settings/presentation/widgets/theme_selector.dart(1), lib/features/shell/presentation/widgets/app_bottom_nav.dart(1), lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/transactions/presentation/pages/transaction_detail_page.dart(1), lib/features/transactions/presentation/pages/transaction_form_page.dart(2), lib/features/transfers/presentation/pages/transfer_detail_page.dart(1), lib/features/transfers/presentation/pages/transfer_form_page.dart(2), lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart(2), lib/features/wallets/presentation/widgets/wallet_list_tile.dart(1), lib/features/wallets/presentation/widgets/wallet_visuals.dart(1), lib/shared/currency/widgets/currency_picker_dialog.dart(1)` |
| `AppDialog` | 3 files | `lib/features/shell/presentation/pages/main_screen.dart(1), lib/features/wallets/presentation/widgets/wallet_dialogs.dart(1), lib/shared/currency/widgets/currency_picker_dialog.dart(2)` |
| `showAppDialog` | 3 files | `lib/features/shell/presentation/pages/main_screen.dart(1), lib/features/wallets/presentation/widgets/wallet_dialogs.dart(1), lib/shared/currency/widgets/currency_picker_dialog.dart(3)` |
| `AppDropdownField` | 3 files | `lib/core/widgets/app_field_shell.dart(1), lib/features/transactions/presentation/pages/transaction_form_page.dart(2), lib/features/wallets/presentation/pages/wallet_form_page.dart(1)` |
| `AppFieldActionButton` | 2 files | `lib/features/wallets/presentation/pages/wallets_page.dart(1), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(1)` |
| `AppFieldError` | 2 files | `lib/core/widgets/app_field_shell.dart(1), lib/core/widgets/app_text_field.dart(2)` |
| `AppFieldShell` | 2 files | `lib/core/widgets/app_dropdown_field.dart(1), lib/core/widgets/app_select_field.dart(1)` |
| `AppFilterChipGroup` | 1 files | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart(4)` |
| `AppIconBadge` | 7 files | `lib/core/widgets/app_dialog.dart(2), lib/features/settings/presentation/widgets/settings_tile.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(2), lib/features/wallets/presentation/widgets/wallet_activity_list.dart(1), lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart(1), lib/features/wallets/presentation/widgets/wallet_list_tile.dart(1), lib/features/wallets/presentation/widgets/wallet_visuals.dart(1)` |
| `AppLabelValueRow` | 4 files | `lib/features/transactions/presentation/pages/transaction_detail_page.dart(7), lib/features/transactions/presentation/pages/transaction_form_page.dart(3), lib/features/transfers/presentation/pages/transfer_detail_page.dart(5), lib/features/transfers/presentation/pages/transfer_form_page.dart(3)` |
| `showAppOverlay` | 1 files | `lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `AppPageAppBar` | 3 files | `lib/core/widgets/placeholder_page.dart(1), lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `showAppBottomSheet` | 2 files | `lib/features/wallets/presentation/pages/wallet_form_page.dart(2), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(1)` |
| `showAppDatePicker` | 2 files | `lib/features/transactions/presentation/pages/transaction_form_page.dart(1), lib/features/transfers/presentation/pages/transfer_form_page.dart(1)` |
| `showAppDateRangePicker` | 3 files | `lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(1), lib/features/wallets/presentation/pages/wallet_transactions_page.dart(1)` |
| `AppSectionLabel` | 5 files | `lib/features/settings/presentation/widgets/settings_section.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(1), lib/features/wallets/presentation/pages/wallet_form_page.dart(2), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(1), lib/shared/currency/widgets/currency_picker_dialog.dart(1)` |
| `AppSelectField` | 4 files | `lib/core/widgets/app_field_shell.dart(1), lib/features/transactions/presentation/pages/transaction_form_page.dart(2), lib/features/transfers/presentation/pages/transfer_form_page.dart(2), lib/features/wallets/presentation/pages/wallet_form_page.dart(1)` |
| `AppSnackBar` | 4 files | `lib/features/transactions/presentation/pages/transaction_detail_page.dart(1), lib/features/transfers/presentation/pages/transfer_detail_page.dart(1), lib/features/transfers/presentation/pages/transfer_form_page.dart(1), lib/features/wallets/presentation/widgets/wallet_dialogs.dart(8)` |
| `AppStateView` | 13 files | `lib/features/overview/presentation/pages/overview_page.dart(3), lib/features/transactions/presentation/pages/transactions_page.dart(3), lib/features/transactions/presentation/pages/transaction_detail_page.dart(2), lib/features/transactions/presentation/pages/transaction_form_page.dart(1), lib/features/transfers/presentation/pages/transfer_detail_page.dart(2), lib/features/transfers/presentation/pages/transfer_form_page.dart(1), lib/features/wallets/presentation/pages/wallets_page.dart(4), lib/features/wallets/presentation/pages/wallet_details_page.dart(3), lib/features/wallets/presentation/pages/wallet_form_page.dart(1), lib/features/wallets/presentation/pages/wallet_transactions_page.dart(3), lib/features/wallets/presentation/widgets/wallet_activity_list.dart(1), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(4), lib/shared/currency/widgets/currency_picker_dialog.dart(1)` |
| `AppTextField` | 7 files | `lib/core/widgets/app_dropdown_field.dart(1), lib/features/transactions/presentation/pages/transaction_form_page.dart(4), lib/features/transfers/presentation/pages/transfer_form_page.dart(2), lib/features/wallets/presentation/pages/wallets_page.dart(3), lib/features/wallets/presentation/pages/wallet_form_page.dart(4), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(3), lib/shared/currency/widgets/currency_picker_dialog.dart(3)` |
| `PlaceholderPage` | 3 files | `lib/features/calculators/presentation/pages/calculators_page.dart(1), lib/features/insights/presentation/pages/insights_page.dart(1), lib/features/notifications/presentation/pages/notifications_page.dart(1)` |
| `showCurrencyDialog` | 3 files | `lib/features/overview/presentation/pages/overview_page.dart(1), lib/features/settings/presentation/pages/settings_page.dart(1), lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `showCurrencySelectionDialog` | 1 files | `lib/features/wallets/presentation/pages/wallet_form_page.dart(1)` |
| `CurrencySymbolChip` | 1 files | `lib/shared/currency/widgets/currency_picker_dialog.dart(1)` |
| `WalletSummaryCard` | 2 files | `lib/features/overview/presentation/pages/overview_page.dart(1), lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `WalletListTile` | 1 files | `lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `WalletCard` | 6 files | `lib/features/wallets/presentation/pages/wallets_page.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(2), lib/features/wallets/presentation/pages/wallet_form_page.dart(1), lib/features/wallets/presentation/widgets/wallet_activity_list.dart(1), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(1), lib/features/wallets/presentation/widgets/wallet_summary_card.dart(1)` |
| `WalletIconBadge` | 3 files | `lib/features/transactions/presentation/pages/transaction_form_page.dart(1), lib/features/transfers/presentation/pages/transfer_form_page.dart(1), lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart(1)` |
| `CreditUtilizationIndicator` | 1 files | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart(1)` |
| `WalletActivityList` | 3 files | `lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(1), lib/features/wallets/presentation/pages/wallet_transactions_page.dart(1)` |
| `WalletActivityFiltersBar` | 3 files | `lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/wallets/presentation/pages/wallet_details_page.dart(1), lib/features/wallets/presentation/pages/wallet_transactions_page.dart(1)` |
| `WalletFiltersSheet` | 1 files | `lib/features/wallets/presentation/pages/wallets_page.dart(1)` |
| `SettingsSection` | 1 files | `lib/features/settings/presentation/pages/settings_page.dart(2)` |
| `SettingsGroup` | 1 files | `lib/features/settings/presentation/pages/settings_page.dart(1)` |
| `SettingsTile` | 2 files | `lib/features/settings/presentation/pages/settings_page.dart(1), lib/features/settings/presentation/widgets/settings_group.dart(4)` |
| `ThemeSelector` | 1 files | `lib/features/settings/presentation/pages/settings_page.dart(1)` |
| `PageDots` | 1 files | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart(1)` |
| `OnboardingHero` | 1 files | `lib/features/onboarding/presentation/pages/onboarding_page.dart(1)` |
| `OnboardingPanel` | 1 files | `lib/features/onboarding/presentation/pages/onboarding_page.dart(1)` |
| `refreshFinancialState` | 5 files | `lib/features/transactions/presentation/pages/transactions_page.dart(1), lib/features/transactions/presentation/pages/transaction_detail_page.dart(2), lib/features/transactions/presentation/pages/transaction_form_page.dart(1), lib/features/transfers/presentation/pages/transfer_detail_page.dart(2), lib/features/transfers/presentation/pages/transfer_form_page.dart(1)` |


---

## Appendix D: Colors and Opacity

### D.1 Color/opacity expressions (`colors.json`, 26 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/widgets/app_card.dart:57` | `color: c.shadow.withValues(alpha: AppPalette.alphaShadow),` |
| 2 | `lib/core/widgets/app_dialog.dart:60` | `barrierColor: context.colors.shadow.withValues(` |
| 3 | `lib/core/widgets/app_field_action_button.dart:36` | `: c.primary.withValues(alpha: AppPalette.alphaDisabledSubtle);` |
| 4 | `lib/core/widgets/app_field_action_button.dart:44` | `: c.surfaceVariant.withValues(alpha: AppPalette.alphaDisabled),` |
| 5 | `lib/core/widgets/app_overlay.dart:69` | `color: c.shadow.withValues(alpha: AppPalette.alphaScrim),` |
| 6 | `lib/core/widgets/app_text_field.dart:200` | `c.border.withValues(alpha: AppPalette.alphaDisabledBorder),` |
| 7 | `lib/features/settings/presentation/widgets/theme_selector.dart:202` | `color: palette.textSecondary.withValues(` |
| 8 | `lib/features/settings/presentation/widgets/theme_selector.dart:236` | `color: palette.onGradient.withValues(` |
| 9 | `lib/features/settings/presentation/widgets/theme_selector.dart:247` | `color: palette.onGradient.withValues(` |
| 10 | `lib/features/settings/presentation/widgets/theme_selector.dart:324` | `color: line.withValues(alpha: AppPalette.alphaPreviewLine),` |
| 11 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:425` | `final muted = white.withValues(alpha: 0.82);` |
| 12 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:444` | `background: white.withValues(` |
| 13 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:564` | `color: white.withValues(alpha: AppPalette.alphaWalletHeaderPill),` |
| 14 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1219` | `color: color.withValues(alpha: AppPalette.alphaFinancialTile),` |
| 15 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1228` | `background: color.withValues(` |
| 16 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:536` | `color: c.primary.withValues(alpha: 0.16),` |
| 17 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:39` | `String get defaultColorKey => colorToWalletHex(AppColors.chartAt(index));` |
| 18 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:43` | `AppColors.chartAt(index);` |
| 19 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:45` | `Color get defaultColor => AppColors.chartAt(index);` |
| 20 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:66` | `AppColors.walletDisplayColors;` |
| 21 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:69` | `AppColors.chart.map(colorToWalletHex),` |
| 22 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:81` | `return AppColors.black.withValues(` |
| 23 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:134` | `start: AppColors.inactiveWalletGradientStart,` |
| 24 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:135` | `end: AppColors.inactiveWalletGradientEnd,` |
| 25 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:142` | `final mapped = AppColors.walletGradients[key.toUpperCase()];` |
| 26 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:147` | `return (start: base, end: Color.lerp(base, AppColors.black, 0.28)!);` |

### D.2 Direct semantic color uses (`colorTokens.json`, 15 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:80` | `color: context.colors.textPrimary,` |
| 2 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:39` | `String get defaultColorKey => colorToWalletHex(AppColors.chartAt(index));` |
| 3 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:43` | `AppColors.chartAt(index);` |
| 4 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:45` | `Color get defaultColor => AppColors.chartAt(index);` |
| 5 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:66` | `AppColors.walletDisplayColors;` |
| 6 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:69` | `AppColors.chart.map(colorToWalletHex),` |
| 7 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:81` | `return AppColors.black.withValues(` |
| 8 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:134` | `start: AppColors.inactiveWalletGradientStart,` |
| 9 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:135` | `end: AppColors.inactiveWalletGradientEnd,` |
| 10 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:142` | `final mapped = AppColors.walletGradients[key.toUpperCase()];` |
| 11 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:147` | `return (start: base, end: Color.lerp(base, AppColors.black, 0.28)!);` |
| 12 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:229` | `final color = walletColorFor(wallet, isDark: context.colors.isDark);` |
| 13 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:233` | `background: context.colors.badgeTint(color),` |
| 14 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:243` | `final color = walletColorFor(wallet, isDark: context.colors.isDark);` |
| 15 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:247` | `background: context.colors.tint(color),` |


---

## Appendix E: Raw Insets, Spacing, and Numeric Sizes

### E.1 Raw inset starts in features/shared (72 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:63` | `padding: EdgeInsets.fromLTRB(` |
| 2 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:91` | `padding: EdgeInsets.fromLTRB(` |
| 3 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:49` | `padding: EdgeInsets.fromLTRB(` |
| 4 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:82` | `padding: EdgeInsets.fromLTRB(` |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart:138` | `padding: EdgeInsets.only(top: topInset),` |
| 6 | `lib/features/overview/presentation/pages/overview_page.dart:224` | `padding: EdgeInsets.fromLTRB(` |
| 7 | `lib/features/settings/presentation/pages/settings_page.dart:28` | `padding: EdgeInsets.fromLTRB(` |
| 8 | `lib/features/settings/presentation/pages/settings_page.dart:58` | `padding: EdgeInsets.symmetric(` |
| 9 | `lib/features/settings/presentation/widgets/settings_section.dart:29` | `padding: EdgeInsets.only(left: AppDim.xs),` |
| 10 | `lib/features/settings/presentation/widgets/settings_tile.dart:42` | `padding: EdgeInsets.symmetric(` |
| 11 | `lib/features/settings/presentation/widgets/settings_tile.dart:59` | `SizedBox(width: contentGap),` |
| 12 | `lib/features/settings/presentation/widgets/theme_selector.dart:93` | `padding: EdgeInsets.only(top: AppDim.xxs),` |
| 13 | `lib/features/settings/presentation/widgets/theme_selector.dart:303` | `padding: EdgeInsets.all(AppDim.xs),` |
| 14 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:93` | `minimum: EdgeInsets.only(bottom: AppDim.s),` |
| 15 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:214` | `padding: EdgeInsets.only(top: AppDim.xxs),` |
| 16 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:173` | `padding: EdgeInsets.fromLTRB(` |
| 17 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:400` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 18 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:410` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 19 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:419` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 20 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:463` | `padding: EdgeInsets.fromLTRB(` |
| 21 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:664` | `padding: EdgeInsets.only(top: AppDim.xs),` |
| 22 | `lib/features/transactions/presentation/pages/transactions_page.dart:267` | `padding: EdgeInsets.fromLTRB(` |
| 23 | `lib/features/transactions/presentation/pages/transactions_page.dart:288` | `padding: EdgeInsets.symmetric(` |
| 24 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:163` | `padding: EdgeInsets.fromLTRB(` |
| 25 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:618` | `padding: EdgeInsets.symmetric(` |
| 26 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:718` | `: EdgeInsets.symmetric(horizontal: AppDim.m, vertical: AppDim.m),` |
| 27 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:814` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 28 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:824` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 29 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:833` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 30 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:876` | `padding: EdgeInsets.fromLTRB(` |
| 31 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:227` | `padding: EdgeInsets.fromLTRB(` |
| 32 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:386` | `padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),` |
| 33 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:390` | `padding: EdgeInsets.all(AppDim.walletDescriptionPadding),` |
| 34 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:562` | `padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),` |
| 35 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:841` | `padding: EdgeInsets.symmetric(` |
| 36 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1217` | `padding: EdgeInsets.all(AppDim.xs15 * 2),` |
| 37 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:210` | `padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),` |
| 38 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:277` | `padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),` |
| 39 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:446` | `padding: EdgeInsets.fromLTRB(` |
| 40 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:636` | `padding: EdgeInsets.symmetric(horizontal: AppDim.m),` |
| 41 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:638` | `contentPadding: EdgeInsets.zero,` |
| 42 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:796` | `padding: EdgeInsets.all(selected ? AppDim.xs : AppDim.xxs),` |
| 43 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:152` | `padding: EdgeInsets.fromLTRB(` |
| 44 | `lib/features/wallets/presentation/pages/wallets_page.dart:202` | `padding: EdgeInsets.fromLTRB(` |
| 45 | `lib/features/wallets/presentation/pages/wallets_page.dart:295` | `padding: EdgeInsets.symmetric(vertical: AppDim.xl),` |
| 46 | `lib/features/wallets/presentation/pages/wallets_page.dart:313` | `if (i > 0) SizedBox(height: AppDim.cardGap),` |
| 47 | `lib/features/wallets/presentation/pages/wallets_page.dart:379` | `padding: EdgeInsets.symmetric(` |
| 48 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:58` | `padding: EdgeInsets.only(right: AppDim.xs),` |
| 49 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:32` | `padding: EdgeInsets.symmetric(vertical: AppDim.xl),` |
| 50 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:56` | `padding: EdgeInsets.only(top: AppDim.s, bottom: AppDim.xs),` |
| 51 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:64` | `padding: EdgeInsets.only(bottom: AppDim.cardGap),` |
| 52 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:134` | `padding: EdgeInsets.symmetric(` |
| 53 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:326` | `padding: EdgeInsets.zero,` |
| 54 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:334` | `padding: EdgeInsets.zero,` |
| 55 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:187` | `padding: EdgeInsets.only(bottom: keyboardInset),` |
| 56 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:193` | `padding: EdgeInsets.only(bottom: AppDim.m),` |
| 57 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:198` | `padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.s),` |
| 58 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:211` | `padding: EdgeInsets.symmetric(horizontal: AppDim.m),` |
| 59 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:317` | `padding: EdgeInsets.symmetric(horizontal: AppDim.m),` |
| 60 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:320` | `padding: EdgeInsets.symmetric(vertical: AppDim.l),` |
| 61 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:333` | `padding: EdgeInsets.only(bottom: AppDim.s),` |
| 62 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:416` | `padding: EdgeInsets.symmetric(vertical: AppDim.m),` |
| 63 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:429` | `padding: EdgeInsets.symmetric(horizontal: AppDim.m),` |
| 64 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:460` | `padding: EdgeInsets.only(top: AppDim.s, bottom: AppDim.xs),` |
| 65 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:476` | `SizedBox(width: AppDim.xxs),` |
| 66 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:545` | `padding: EdgeInsets.symmetric(` |
| 67 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:298` | `padding: EdgeInsets.symmetric(horizontal: AppDim.s, vertical: AppDim.xs),` |
| 68 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:314` | `SizedBox(width: AppDim.xs15),` |
| 69 | `lib/shared/currency/widgets/currency_picker_dialog.dart:236` | `contentPadding: EdgeInsets.zero,` |
| 70 | `lib/shared/currency/widgets/currency_picker_dialog.dart:317` | `padding: EdgeInsets.fromLTRB(` |
| 71 | `lib/shared/currency/widgets/currency_picker_dialog.dart:372` | `padding: EdgeInsets.only(bottom: AppDim.xs),` |
| 72 | `lib/shared/currency/widgets/currency_symbol_chip.dart:28` | `padding: EdgeInsets.all(box * AppDim.badgePaddingRatio),` |

### E.2 Core widget inset/spacing lines (24 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/widgets/app_button.dart:380` | `final gap = SizedBox(width: AppDim.s);` |
| 2 | `lib/core/widgets/app_button.dart:427` | `? EdgeInsets.zero` |
| 3 | `lib/core/widgets/app_button.dart:428` | `: EdgeInsets.symmetric(` |
| 4 | `lib/core/widgets/app_button.dart:484` | `? SizedBox(width: double.infinity, child: button)` |
| 5 | `lib/core/widgets/app_card.dart:90` | `child: Padding(padding: padding ?? EdgeInsets.zero, child: child),` |
| 6 | `lib/core/widgets/app_card.dart:101` | `child: Padding(padding: padding ?? EdgeInsets.zero, child: content),` |
| 7 | `lib/core/widgets/app_dialog.dart:173` | `EdgeInsets.fromLTRB(AppDim.l, AppDim.m, AppDim.l, 0),` |
| 8 | `lib/core/widgets/app_dialog.dart:180` | `EdgeInsets.fromLTRB(AppDim.l, AppDim.s, AppDim.l, 0),` |
| 9 | `lib/core/widgets/app_dialog.dart:195` | `padding: EdgeInsets.fromLTRB(AppDim.m, AppDim.m, AppDim.m, 0),` |
| 10 | `lib/core/widgets/app_dialog.dart:286` | `? SizedBox(height: height, child: dialogColumn)` |
| 11 | `lib/core/widgets/app_dropdown_field.dart:270` | `padding: EdgeInsets.symmetric(vertical: AppDim.xxs),` |
| 12 | `lib/core/widgets/app_dropdown_field.dart:278` | `padding: EdgeInsets.symmetric(` |
| 13 | `lib/core/widgets/app_field_action_button.dart:66` | `padding: EdgeInsets.symmetric(horizontal: AppDim.xxs),` |
| 14 | `lib/core/widgets/app_field_error.dart:18` | `padding: EdgeInsets.only(top: AppDim.xxs),` |
| 15 | `lib/core/widgets/app_field_error.dart:23` | `padding: EdgeInsets.only(top: AppDim.xxs),` |
| 16 | `lib/core/widgets/app_field_error.dart:54` | `padding: EdgeInsets.symmetric(` |
| 17 | `lib/core/widgets/app_filter_pills.dart:105` | `padding: EdgeInsets.symmetric(` |
| 18 | `lib/core/widgets/app_label_value_row.dart:141` | `labelContent = SizedBox(width: labelWidth, child: labelContent);` |
| 19 | `lib/core/widgets/app_label_value_row.dart:154` | `if (rowSpacing > 0) SizedBox(width: rowSpacing),` |
| 20 | `lib/core/widgets/app_label_value_row.dart:156` | `if (trailing != null) ...[SizedBox(width: AppDim.xs), trailing!],` |
| 21 | `lib/core/widgets/app_label_value_row.dart:162` | `(compact ? EdgeInsets.zero : EdgeInsets.symmetric(vertical: AppDim.xs));` |
| 22 | `lib/core/widgets/app_label_value_row.dart:163` | `if (rowPadding == EdgeInsets.zero) return row;` |
| 23 | `lib/core/widgets/app_page_app_bar.dart:67` | `if (actions.isNotEmpty) SizedBox(width: AppDim.m),` |
| 24 | `lib/core/widgets/app_state_view.dart:119` | `: SizedBox(height: actionSpacing!);` |

### E.3 Multiline resolved inset continuations (24 hits; same call sites as E.1 starts)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:63` | `padding: EdgeInsets.fromLTRB( AppDim.l, AppDim.xl, AppDim.l, AppDim.xs, ),` |
| 2 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:91` | `padding: EdgeInsets.fromLTRB( AppDim.l, AppDim.l, AppDim.l, AppDim.l + bottomInset, ),` |
| 3 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:49` | `padding: EdgeInsets.fromLTRB( AppDim.l, topInset + AppDim.xs, AppDim.l, AppDim.xs, ),` |
| 4 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:82` | `padding: EdgeInsets.fromLTRB( AppDim.l, AppDim.xs, AppDim.l, AppDim.m, ),` |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart:224` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + AppDim.navBarHeight + MediaQuery.viewPaddingOf(context).bottom,` |
| 6 | `lib/features/settings/presentation/pages/settings_page.dart:28` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.m, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 7 | `lib/features/settings/presentation/pages/settings_page.dart:58` | `padding: EdgeInsets.symmetric( horizontal: AppDim.s, vertical: AppDim.xxs, ),` |
| 8 | `lib/features/settings/presentation/widgets/settings_tile.dart:42` | `padding: EdgeInsets.symmetric( horizontal: horizontalPadding, vertical: verticalPadding, ),` |
| 9 | `lib/features/transactions/presentation/pages/transactions_page.dart:267` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + AppDim.navBarHeight + MediaQuery.viewPaddingOf(context).bottom,` |
| 10 | `lib/features/transactions/presentation/pages/transactions_page.dart:288` | `padding: EdgeInsets.symmetric( vertical: AppDim.xl, ),` |
| 11 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:173` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 12 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:463` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 13 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:163` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 14 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:618` | `padding: EdgeInsets.symmetric( horizontal: AppDim.s + AppDim.xxs, vertical: AppDim.s, ),` |
| 15 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:876` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 16 | `lib/features/wallets/presentation/pages/wallets_page.dart:202` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.m, AppDim.m, _bottomContentPadding(context),` |
| 17 | `lib/features/wallets/presentation/pages/wallets_page.dart:379` | `padding: EdgeInsets.symmetric( horizontal: AppDim.s, vertical: AppDim.xs, ),` |
| 18 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:227` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 19 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:841` | `padding: EdgeInsets.symmetric( horizontal: AppDim.m, vertical: AppDim.xs15 * 2, ),` |
| 20 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:446` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 21 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:152` | `padding: EdgeInsets.fromLTRB( AppDim.m, AppDim.s, AppDim.m, AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 22 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:134` | `padding: EdgeInsets.symmetric( horizontal: AppDim.xs15, vertical: AppDim.xxs, ),` |
| 23 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:545` | `padding: EdgeInsets.symmetric( horizontal: AppDim.m, vertical: AppDim.m * 0.75, ),` |
| 24 | `lib/shared/currency/widgets/currency_picker_dialog.dart:317` | `padding: EdgeInsets.fromLTRB( AppDim.s, AppDim.xs, AppDim.s, AppDim.xs, ),` |

### E.4 Raw numeric sizes / line heights (18 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:644` | `height: 1.35,` |
| 2 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:464` | `height: 1.25,` |
| 3 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:477` | `height: 1.2,` |
| 4 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:498` | `height: 1.2,` |
| 5 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:579` | `height: 1.1,` |
| 6 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:628` | `height: 1.2,` |
| 7 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:764` | `height: 1.2,` |
| 8 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1243` | `height: 1.25,` |
| 9 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:79` | `height: 1.25,` |
| 10 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:116` | `height: 1.2,` |
| 11 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:148` | `height: 1.1,` |
| 12 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:171` | `height: 1.2,` |
| 13 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:225` | `height: 1.2,` |
| 14 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:229` | `height: 1.2,` |
| 15 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:253` | `height: 1.2,` |
| 16 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:487` | `height: 1.2,` |
| 17 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:519` | `height: 1.3,` |
| 18 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:523` | `height: 1.3,` |


---

## Appendix F: Inline Typography / Style Overrides (63 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/widgets/app_dialog.dart:218` | `fontWeight: FontWeight.w700,` |
| 2 | `lib/core/widgets/app_dropdown_field.dart:162` | `fontWeight: FontWeight.w500,` |
| 3 | `lib/core/widgets/app_dropdown_field.dart:291` | `fontWeight: selected ? FontWeight.w600 : FontWeight.w500,` |
| 4 | `lib/core/widgets/app_filter_pills.dart:122` | `fontWeight: selected ? FontWeight.w700 : FontWeight.w500,` |
| 5 | `lib/core/widgets/app_label_value_row.dart:105` | `fontWeight: valueFontWeight,` |
| 6 | `lib/core/widgets/app_label_value_row.dart:115` | `: DefaultTextStyle(` |
| 7 | `lib/core/widgets/app_label_value_row.dart:127` | `: DefaultTextStyle(` |
| 8 | `lib/core/widgets/app_page_app_bar.dart:58` | `fontWeight: FontWeight.w700,` |
| 9 | `lib/features/overview/presentation/pages/overview_page.dart:319` | `fontWeight: FontWeight.w700,` |
| 10 | `lib/features/settings/presentation/widgets/theme_selector.dart:108` | `fontWeight: selected ? FontWeight.w700 : FontWeight.w500,` |
| 11 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:214` | `fontWeight: FontWeight.w700,` |
| 12 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:391` | `fontWeight: FontWeight.w700,` |
| 13 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:643` | `fontWeight: FontWeight.w600,` |
| 14 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:644` | `height: 1.35,` |
| 15 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:805` | `fontWeight: FontWeight.w700,` |
| 16 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:264` | `letterSpacing: 0,` |
| 17 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:463` | `fontWeight: FontWeight.w700,` |
| 18 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:464` | `height: 1.25,` |
| 19 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:477` | `height: 1.2,` |
| 20 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:497` | `fontWeight: FontWeight.w600,` |
| 21 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:498` | `height: 1.2,` |
| 22 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:579` | `height: 1.1,` |
| 23 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:627` | `fontWeight: FontWeight.w500,` |
| 24 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:628` | `height: 1.2,` |
| 25 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:664` | `fontWeight: FontWeight.w700,` |
| 26 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:763` | `fontWeight: FontWeight.w500,` |
| 27 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:764` | `height: 1.2,` |
| 28 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:819` | `fontWeight: FontWeight.w600,` |
| 29 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:858` | `fontWeight: FontWeight.w500,` |
| 30 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1120` | `fontWeight: FontWeight.w600,` |
| 31 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1242` | `fontWeight: FontWeight.w600,` |
| 32 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1243` | `height: 1.25,` |
| 33 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:218` | `fontWeight: FontWeight.w700,` |
| 34 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:285` | `fontWeight: FontWeight.w700,` |
| 35 | `lib/features/wallets/presentation/pages/wallets_page.dart:281` | `fontWeight: FontWeight.w700,` |
| 36 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:141` | `fontWeight: FontWeight.w700,` |
| 37 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:155` | `fontWeight: FontWeight.w700,` |
| 38 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:102` | `fontWeight: FontWeight.w700,` |
| 39 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:78` | `fontWeight: FontWeight.w500,` |
| 40 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:79` | `height: 1.25,` |
| 41 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:116` | `height: 1.2,` |
| 42 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:147` | `fontWeight: FontWeight.w600,` |
| 43 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:148` | `height: 1.1,` |
| 44 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:170` | `fontWeight: FontWeight.w600,` |
| 45 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:171` | `height: 1.2,` |
| 46 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:225` | `height: 1.2,` |
| 47 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:228` | `fontWeight: FontWeight.w700,` |
| 48 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:229` | `height: 1.2,` |
| 49 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:252` | `fontWeight: FontWeight.w700,` |
| 50 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:253` | `height: 1.2,` |
| 51 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:205` | `fontWeight: FontWeight.w700,` |
| 52 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:486` | `fontWeight: FontWeight.w600,` |
| 53 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:487` | `height: 1.2,` |
| 54 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:518` | `fontWeight: FontWeight.w700,` |
| 55 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:519` | `height: 1.3,` |
| 56 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:523` | `height: 1.3,` |
| 57 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:73` | `fontWeight: FontWeight.w800,` |
| 58 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:245` | `fontWeight: FontWeight.w700,` |
| 59 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:256` | `fontWeight: FontWeight.w700,` |
| 60 | `lib/shared/currency/widgets/currency_picker_dialog.dart:267` | `fontWeight: FontWeight.w500,` |
| 61 | `lib/shared/currency/widgets/currency_picker_dialog.dart:327` | `fontWeight: FontWeight.w700,` |
| 62 | `lib/shared/currency/widgets/currency_picker_dialog.dart:423` | `fontWeight: FontWeight.w700,` |
| 63 | `lib/shared/currency/widgets/currency_symbol_chip.dart:41` | `fontWeight: FontWeight.w700,` |


---

## Appendix G: Motion Literals (2 hits)

These 2 hits are domain recurrence calculations in `lib/features/recurring/domain/recurrence_calculator.dart`, not UI animation durations. No raw UI `Duration` or `Curves` literals were found outside `AppMotion`.

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/recurring/domain/recurrence_calculator.dart:25` | `next = current.add(Duration(days: interval));` |
| 2 | `lib/features/recurring/domain/recurrence_calculator.dart:27` | `next = current.add(Duration(days: 7 * interval));` |


---

## Appendix H: Assets and Hardcoded String Candidates

### H.1 Asset path lines (12 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/constants/app_assets.dart:2` | `static const logoLight = 'assets/Logo/avenlo_light_logo.png';` |
| 2 | `lib/core/constants/app_assets.dart:3` | `static const logoDark = 'assets/Logo/avenlo_dark_logo.png';` |
| 3 | `lib/core/constants/app_assets.dart:4` | `static const logo = 'assets/Logo/main_logo.png';` |
| 4 | `lib/core/constants/app_assets.dart:6` | `static const onboarding1 = 'assets/Images/onboarding1.png';` |
| 5 | `lib/core/constants/app_assets.dart:7` | `static const onboarding2 = 'assets/Images/onboarding2.png';` |
| 6 | `lib/core/constants/app_assets.dart:8` | `static const onboarding3 = 'assets/Images/onboarding3.png';` |
| 7 | `lib/core/widgets/app_button.dart:335` | `return Image.asset(` |
| 8 | `lib/core/widgets/app_button.dart:510` | `//                              assetIcon: 'assets/images/google.png', tintIcon: false, onPressed: () {})` |
| 9 | `lib/core/widgets/app_button.dart:513` | `// Asset icon only            AppButton.iconOnly(assetIcon: 'assets/icons/share.png', onPressed: () {})` |
| 10 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:89` | `child: Image.asset(` |
| 11 | `lib/features/overview/presentation/pages/overview_page.dart:151` | `child: Image.asset(` |
| 12 | `lib/features/splash/presentation/pages/splash_page.dart:63` | `child: Image.asset(` |

### H.2 Hardcoded string candidates (14 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/widgets/app_button.dart:497` | `// Primary (filled)           AppButton.filled(label: 'Save', onPressed: () {})` |
| 2 | `lib/core/widgets/app_button.dart:498` | `// Inverse filled             AppButton.filled(label: 'Add', variant: AppButtonVariant.inverse, onPressed: () {})` |
| 3 | `lib/core/widgets/app_button.dart:499` | `// Disabled                   AppButton.filled(label: 'Save')            // onPressed null` |
| 4 | `lib/core/widgets/app_button.dart:500` | `// Loading                    AppButton.filled(label: 'Save', isLoading: true, onPressed: () {})` |
| 5 | `lib/core/widgets/app_button.dart:501` | `// Secondary (tonal)         AppButton.filled(label: 'Skip', variant: AppButtonVariant.secondary, onPressed: () {})` |
| 6 | `lib/core/widgets/app_button.dart:502` | `// Outlined                   AppButton.outlined(label: 'Cancel', onPressed: () {})` |
| 7 | `lib/core/widgets/app_button.dart:503` | `// Outlined secondary         AppButton.outlined(label: 'Reset', variant: AppButtonVariant.secondary, onPressed: () {})` |
| 8 | `lib/core/widgets/app_button.dart:504` | `// Destructive                AppButton.filled(label: 'Delete', destructive: true, onPressed: () {})` |
| 9 | `lib/core/widgets/app_button.dart:505` | `// Text only                  AppButton.text(label: 'Forgot password?', onPressed: () {})` |
| 10 | `lib/core/widgets/app_button.dart:506` | `// Icon left + text           AppButton.filled(label: 'Add', icon: Icons.add, onPressed: () {})` |
| 11 | `lib/core/widgets/app_button.dart:507` | `// Icon right + text          AppButton.filled(label: 'Next', icon: Icons.arrow_forward,` |
| 12 | `lib/core/widgets/app_button.dart:509` | `// Asset image + text         AppButton.outlined(label: 'Continue with Google',` |
| 13 | `lib/core/widgets/app_button.dart:512` | `//                              tooltip: 'Close', onPressed: () {})` |
| 14 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:304` | `TextSpan(text: '${AppStrings.limit} ', style: labelStyle),` |

Note: H.2 hits are `app_button.dart:497-513` documentation comments plus the `wallet_list_tile.dart:304` `AppStrings.limit` interpolation; no hardcoded user-facing UI copy was found.


---

## Appendix I: String Literals, Localization Candidates, and String Usage

### I.1 Single-quoted literals (180 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/widgets/app_button.dart:51` | `'AppButton needs a label, an icon or an assetIcon',` |
| 2 | `lib/core/widgets/app_field_action_button.dart:73` | `'$badgeCount',` |
| 3 | `lib/core/widgets/app_label_value_row.dart:34` | `'label must be String/Widget',` |
| 4 | `lib/core/widgets/app_label_value_row.dart:38` | `'value must be String/Widget',` |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart:100` | `await context.push<Object?>('${AppRoutes.transactionNew}?type=$query');` |
| 6 | `lib/features/settings/presentation/widgets/theme_selector.dart:35` | `key: ValueKey('theme-option-${_options[i].$1.name}'),` |
| 7 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:77` | `'Use 2–6 items for a bottom bar',` |
| 8 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:70` | `'${AppRoutes.transferNew}?toWalletId=${wallet.id}&lockToWallet=true',` |
| 9 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:235` | `key: ValueKey('wallet-icon-${entry.key}'),` |
| 10 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:301` | `key: ValueKey('wallet-color-$hex'),` |
| 11 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:42` | `return '$start${AppStrings.rangeSeparator}$end';` |
| 12 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:129` | `'${wallet.isActive ? AppStrings.walletHasHistoryBody : AppStrings.walletHasHistoryInactiveBody}\n\n'` |
| 13 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:130` | `'${AppStrings.linkedRecords(history.reason)}',` |
| 14 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:141` | `'wallet-type-filter-${type.dbValue}',` |
| 15 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:227` | `'wallet-sort-filter-balanceHigh',` |
| 16 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:235` | `'wallet-sort-filter-balanceLow',` |
| 17 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:284` | `text: '${AppStrings.outstanding} ',` |
| 18 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:304` | `TextSpan(text: '${AppStrings.limit} ', style: labelStyle),` |
| 19 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:390` | `key: ValueKey('wallet-picker-currency-$code'),` |
| 20 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:90` | `return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';` |
| 21 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:167` | `final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(currency.symbol);` |
| 22 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:169` | `? '${currency.symbol}\u00A0'` |
| 23 | `lib/shared/currency/model/currency_model.dart:29` | `final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(symbol);` |
| 24 | `lib/shared/currency/model/currency_model.dart:30` | `final normalizedSymbol = needsSpace ? '$symbol\u00A0' : symbol;` |
| 25 | `lib/shared/currency/model/currency_model.dart:39` | `return '$sign$normalizedSymbol${_compactAmount(amount.abs())}';` |
| 26 | `lib/shared/currency/model/currency_model.dart:59` | `return '${formatter.format(rounded)}$suffix';` |
| 27 | `lib/shared/currency/model/currency_model.dart:63` | `static const usd = Currency('USD', 'US Dollar', r'$');` |
| 28 | `lib/shared/currency/model/currency_model.dart:66` | `Currency('AED', 'UAE Dirham', 'AED'),` |
| 29 | `lib/shared/currency/model/currency_model.dart:67` | `Currency('AFN', 'Afghan Afghani', 'AFN'),` |
| 30 | `lib/shared/currency/model/currency_model.dart:68` | `Currency('ALL', 'Albanian Lek', 'ALL'),` |
| 31 | `lib/shared/currency/model/currency_model.dart:69` | `Currency('AMD', 'Armenian Dram', '֏'),` |
| 32 | `lib/shared/currency/model/currency_model.dart:70` | `Currency('ANG', 'Netherlands Antillean Guilder', 'ƒ'),` |
| 33 | `lib/shared/currency/model/currency_model.dart:71` | `Currency('AOA', 'Angolan Kwanza', 'Kz'),` |
| 34 | `lib/shared/currency/model/currency_model.dart:72` | `Currency('ARS', 'Argentine Peso', r'AR$'),` |
| 35 | `lib/shared/currency/model/currency_model.dart:73` | `Currency('AUD', 'Australian Dollar', r'A$'),` |
| 36 | `lib/shared/currency/model/currency_model.dart:74` | `Currency('AWG', 'Aruban Florin', 'Afl.'),` |
| 37 | `lib/shared/currency/model/currency_model.dart:75` | `Currency('AZN', 'Azerbaijani Manat', '₼'),` |
| 38 | `lib/shared/currency/model/currency_model.dart:76` | `Currency('BAM', 'Bosnia-Herzegovina Convertible Mark', 'KM'),` |
| 39 | `lib/shared/currency/model/currency_model.dart:77` | `Currency('BBD', 'Barbadian Dollar', r'Bds$'),` |
| 40 | `lib/shared/currency/model/currency_model.dart:78` | `Currency('BDT', 'Bangladeshi Taka', '৳', locale: 'en_IN'),` |
| 41 | `lib/shared/currency/model/currency_model.dart:79` | `Currency('BHD', 'Bahraini Dinar', 'BHD', decimalDigits: 3),` |
| 42 | `lib/shared/currency/model/currency_model.dart:80` | `Currency('BIF', 'Burundian Franc', 'FBu', decimalDigits: 0),` |
| 43 | `lib/shared/currency/model/currency_model.dart:81` | `Currency('BMD', 'Bermudian Dollar', r'BD$'),` |
| 44 | `lib/shared/currency/model/currency_model.dart:82` | `Currency('BND', 'Brunei Dollar', r'B$'),` |
| 45 | `lib/shared/currency/model/currency_model.dart:83` | `Currency('BOB', 'Bolivian Boliviano', 'Bs.'),` |
| 46 | `lib/shared/currency/model/currency_model.dart:84` | `Currency('BRL', 'Brazilian Real', r'R$'),` |
| 47 | `lib/shared/currency/model/currency_model.dart:85` | `Currency('BSD', 'Bahamian Dollar', r'B$'),` |
| 48 | `lib/shared/currency/model/currency_model.dart:86` | `Currency('BTN', 'Bhutanese Ngultrum', 'Nu.'),` |
| 49 | `lib/shared/currency/model/currency_model.dart:87` | `Currency('BWP', 'Botswana Pula', 'P'),` |
| 50 | `lib/shared/currency/model/currency_model.dart:88` | `Currency('BYN', 'Belarusian Ruble', 'Br'),` |
| 51 | `lib/shared/currency/model/currency_model.dart:89` | `Currency('BZD', 'Belize Dollar', r'BZ$'),` |
| 52 | `lib/shared/currency/model/currency_model.dart:90` | `Currency('CAD', 'Canadian Dollar', r'C$'),` |
| 53 | `lib/shared/currency/model/currency_model.dart:91` | `Currency('CDF', 'Congolese Franc', 'FC'),` |
| 54 | `lib/shared/currency/model/currency_model.dart:92` | `Currency('CHF', 'Swiss Franc', 'CHF'),` |
| 55 | `lib/shared/currency/model/currency_model.dart:93` | `Currency('CLP', 'Chilean Peso', r'CL$', decimalDigits: 0),` |
| 56 | `lib/shared/currency/model/currency_model.dart:94` | `Currency('CNY', 'Chinese Yuan', 'CN¥'),` |
| 57 | `lib/shared/currency/model/currency_model.dart:95` | `Currency('COP', 'Colombian Peso', r'CO$'),` |
| 58 | `lib/shared/currency/model/currency_model.dart:96` | `Currency('CRC', 'Costa Rican Colón', '₡'),` |
| 59 | `lib/shared/currency/model/currency_model.dart:97` | `Currency('CUP', 'Cuban Peso', r'CU$'),` |
| 60 | `lib/shared/currency/model/currency_model.dart:98` | `Currency('CVE', 'Cape Verdean Escudo', 'CVE'),` |
| 61 | `lib/shared/currency/model/currency_model.dart:99` | `Currency('CZK', 'Czech Koruna', 'Kč'),` |
| 62 | `lib/shared/currency/model/currency_model.dart:100` | `Currency('DJF', 'Djiboutian Franc', 'Fdj', decimalDigits: 0),` |
| 63 | `lib/shared/currency/model/currency_model.dart:101` | `Currency('DKK', 'Danish Krone', 'kr'),` |
| 64 | `lib/shared/currency/model/currency_model.dart:102` | `Currency('DOP', 'Dominican Peso', r'RD$'),` |
| 65 | `lib/shared/currency/model/currency_model.dart:103` | `Currency('DZD', 'Algerian Dinar', 'DA'),` |
| 66 | `lib/shared/currency/model/currency_model.dart:104` | `Currency('EGP', 'Egyptian Pound', 'E£'),` |
| 67 | `lib/shared/currency/model/currency_model.dart:105` | `Currency('ERN', 'Eritrean Nakfa', 'Nfk'),` |
| 68 | `lib/shared/currency/model/currency_model.dart:106` | `Currency('ETB', 'Ethiopian Birr', 'ETB'),` |
| 69 | `lib/shared/currency/model/currency_model.dart:108` | `Currency('FJD', 'Fijian Dollar', r'FJ$'),` |
| 70 | `lib/shared/currency/model/currency_model.dart:109` | `Currency('FKP', 'Falkland Islands Pound', 'FK£'),` |
| 71 | `lib/shared/currency/model/currency_model.dart:110` | `Currency('GBP', 'British Pound', '£'),` |
| 72 | `lib/shared/currency/model/currency_model.dart:111` | `Currency('GEL', 'Georgian Lari', '₾'),` |
| 73 | `lib/shared/currency/model/currency_model.dart:112` | `Currency('GHS', 'Ghanaian Cedi', 'GH₵'),` |
| 74 | `lib/shared/currency/model/currency_model.dart:113` | `Currency('GIP', 'Gibraltar Pound', 'GI£'),` |
| 75 | `lib/shared/currency/model/currency_model.dart:114` | `Currency('GMD', 'Gambian Dalasi', 'D'),` |
| 76 | `lib/shared/currency/model/currency_model.dart:115` | `Currency('GNF', 'Guinean Franc', 'FG', decimalDigits: 0),` |
| 77 | `lib/shared/currency/model/currency_model.dart:116` | `Currency('GTQ', 'Guatemalan Quetzal', 'Q'),` |
| 78 | `lib/shared/currency/model/currency_model.dart:117` | `Currency('GYD', 'Guyanese Dollar', r'G$'),` |
| 79 | `lib/shared/currency/model/currency_model.dart:118` | `Currency('HKD', 'Hong Kong Dollar', r'HK$'),` |
| 80 | `lib/shared/currency/model/currency_model.dart:119` | `Currency('HNL', 'Honduran Lempira', 'HNL'),` |
| 81 | `lib/shared/currency/model/currency_model.dart:120` | `Currency('HTG', 'Haitian Gourde', 'HTG'),` |
| 82 | `lib/shared/currency/model/currency_model.dart:121` | `Currency('HUF', 'Hungarian Forint', 'Ft'),` |
| 83 | `lib/shared/currency/model/currency_model.dart:122` | `Currency('IDR', 'Indonesian Rupiah', 'Rp', decimalDigits: 0),` |
| 84 | `lib/shared/currency/model/currency_model.dart:123` | `Currency('ILS', 'Israeli New Shekel', '₪'),` |
| 85 | `lib/shared/currency/model/currency_model.dart:124` | `Currency('INR', 'Indian Rupee', '₹', locale: 'en_IN'),` |
| 86 | `lib/shared/currency/model/currency_model.dart:125` | `Currency('IQD', 'Iraqi Dinar', 'IQD', decimalDigits: 3),` |
| 87 | `lib/shared/currency/model/currency_model.dart:126` | `Currency('IRR', 'Iranian Rial', 'IRR', decimalDigits: 0),` |
| 88 | `lib/shared/currency/model/currency_model.dart:127` | `Currency('ISK', 'Icelandic Króna', 'ISK', decimalDigits: 0),` |
| 89 | `lib/shared/currency/model/currency_model.dart:128` | `Currency('JMD', 'Jamaican Dollar', r'J$'),` |
| 90 | `lib/shared/currency/model/currency_model.dart:129` | `Currency('JOD', 'Jordanian Dinar', 'JOD', decimalDigits: 3),` |
| 91 | `lib/shared/currency/model/currency_model.dart:130` | `Currency('JPY', 'Japanese Yen', '¥', decimalDigits: 0),` |
| 92 | `lib/shared/currency/model/currency_model.dart:131` | `Currency('KES', 'Kenyan Shilling', 'KSh'),` |
| 93 | `lib/shared/currency/model/currency_model.dart:132` | `Currency('KGS', 'Kyrgyzstani Som', 'KGS'),` |
| 94 | `lib/shared/currency/model/currency_model.dart:133` | `Currency('KHR', 'Cambodian Riel', '៛'),` |
| 95 | `lib/shared/currency/model/currency_model.dart:134` | `Currency('KMF', 'Comorian Franc', 'CF', decimalDigits: 0),` |
| 96 | `lib/shared/currency/model/currency_model.dart:135` | `Currency('KPW', 'North Korean Won', 'KPW'),` |
| 97 | `lib/shared/currency/model/currency_model.dart:136` | `Currency('KRW', 'South Korean Won', '₩', decimalDigits: 0),` |
| 98 | `lib/shared/currency/model/currency_model.dart:137` | `Currency('KWD', 'Kuwaiti Dinar', 'KWD', decimalDigits: 3),` |
| 99 | `lib/shared/currency/model/currency_model.dart:138` | `Currency('KYD', 'Cayman Islands Dollar', r'CI$'),` |
| 100 | `lib/shared/currency/model/currency_model.dart:139` | `Currency('KZT', 'Kazakhstani Tenge', '₸'),` |
| 101 | `lib/shared/currency/model/currency_model.dart:140` | `Currency('LAK', 'Lao Kip', '₭'),` |
| 102 | `lib/shared/currency/model/currency_model.dart:141` | `Currency('LBP', 'Lebanese Pound', 'LBP'),` |
| 103 | `lib/shared/currency/model/currency_model.dart:142` | `Currency('LKR', 'Sri Lankan Rupee', 'Rs', locale: 'en_IN'),` |
| 104 | `lib/shared/currency/model/currency_model.dart:143` | `Currency('LRD', 'Liberian Dollar', r'L$'),` |
| 105 | `lib/shared/currency/model/currency_model.dart:144` | `Currency('LSL', 'Lesotho Loti', 'LSL'),` |
| 106 | `lib/shared/currency/model/currency_model.dart:145` | `Currency('LYD', 'Libyan Dinar', 'LYD', decimalDigits: 3),` |
| 107 | `lib/shared/currency/model/currency_model.dart:146` | `Currency('MAD', 'Moroccan Dirham', 'MAD'),` |
| 108 | `lib/shared/currency/model/currency_model.dart:147` | `Currency('MDL', 'Moldovan Leu', 'MDL'),` |
| 109 | `lib/shared/currency/model/currency_model.dart:148` | `Currency('MGA', 'Malagasy Ariary', 'Ar'),` |
| 110 | `lib/shared/currency/model/currency_model.dart:149` | `Currency('MKD', 'Macedonian Denar', 'ден'),` |
| 111 | `lib/shared/currency/model/currency_model.dart:150` | `Currency('MMK', 'Myanmar Kyat', 'K'),` |
| 112 | `lib/shared/currency/model/currency_model.dart:151` | `Currency('MNT', 'Mongolian Tögrög', '₮'),` |
| 113 | `lib/shared/currency/model/currency_model.dart:152` | `Currency('MOP', 'Macanese Pataca', r'MOP$'),` |
| 114 | `lib/shared/currency/model/currency_model.dart:153` | `Currency('MRU', 'Mauritanian Ouguiya', 'UM'),` |
| 115 | `lib/shared/currency/model/currency_model.dart:154` | `Currency('MUR', 'Mauritian Rupee', 'MUR'),` |
| 116 | `lib/shared/currency/model/currency_model.dart:155` | `Currency('MVR', 'Maldivian Rufiyaa', 'MVR'),` |
| 117 | `lib/shared/currency/model/currency_model.dart:156` | `Currency('MWK', 'Malawian Kwacha', 'MK'),` |
| 118 | `lib/shared/currency/model/currency_model.dart:157` | `Currency('MXN', 'Mexican Peso', r'MX$'),` |
| 119 | `lib/shared/currency/model/currency_model.dart:158` | `Currency('MYR', 'Malaysian Ringgit', 'RM'),` |
| 120 | `lib/shared/currency/model/currency_model.dart:159` | `Currency('MZN', 'Mozambican Metical', 'MT'),` |
| 121 | `lib/shared/currency/model/currency_model.dart:160` | `Currency('NAD', 'Namibian Dollar', r'N$'),` |
| 122 | `lib/shared/currency/model/currency_model.dart:161` | `Currency('NGN', 'Nigerian Naira', '₦'),` |
| 123 | `lib/shared/currency/model/currency_model.dart:162` | `Currency('NIO', 'Nicaraguan Córdoba', 'NIO'),` |
| 124 | `lib/shared/currency/model/currency_model.dart:163` | `Currency('NOK', 'Norwegian Krone', 'kr'),` |
| 125 | `lib/shared/currency/model/currency_model.dart:164` | `Currency('NPR', 'Nepalese Rupee', 'NPR', locale: 'en_IN'),` |
| 126 | `lib/shared/currency/model/currency_model.dart:165` | `Currency('NZD', 'New Zealand Dollar', r'NZ$'),` |
| 127 | `lib/shared/currency/model/currency_model.dart:166` | `Currency('OMR', 'Omani Rial', 'OMR', decimalDigits: 3),` |
| 128 | `lib/shared/currency/model/currency_model.dart:167` | `Currency('PAB', 'Panamanian Balboa', r'B/.'),` |
| 129 | `lib/shared/currency/model/currency_model.dart:168` | `Currency('PEN', 'Peruvian Sol', r'S/'),` |
| 130 | `lib/shared/currency/model/currency_model.dart:169` | `Currency('PGK', 'Papua New Guinean Kina', 'PGK'),` |
| 131 | `lib/shared/currency/model/currency_model.dart:170` | `Currency('PHP', 'Philippine Peso', '₱'),` |
| 132 | `lib/shared/currency/model/currency_model.dart:171` | `Currency('PKR', 'Pakistani Rupee', 'Rs', locale: 'en_IN'),` |
| 133 | `lib/shared/currency/model/currency_model.dart:172` | `Currency('PLN', 'Polish Złoty', 'zł'),` |
| 134 | `lib/shared/currency/model/currency_model.dart:173` | `Currency('PYG', 'Paraguayan Guaraní', '₲', decimalDigits: 0),` |
| 135 | `lib/shared/currency/model/currency_model.dart:174` | `Currency('QAR', 'Qatari Riyal', 'QAR'),` |
| 136 | `lib/shared/currency/model/currency_model.dart:175` | `Currency('RON', 'Romanian Leu', 'lei'),` |
| 137 | `lib/shared/currency/model/currency_model.dart:176` | `Currency('RSD', 'Serbian Dinar', 'RSD'),` |
| 138 | `lib/shared/currency/model/currency_model.dart:177` | `Currency('RUB', 'Russian Ruble', '₽'),` |
| 139 | `lib/shared/currency/model/currency_model.dart:178` | `Currency('RWF', 'Rwandan Franc', 'RF', decimalDigits: 0),` |
| 140 | `lib/shared/currency/model/currency_model.dart:179` | `Currency('SAR', 'Saudi Riyal', 'SAR'),` |
| 141 | `lib/shared/currency/model/currency_model.dart:180` | `Currency('SBD', 'Solomon Islands Dollar', r'SI$'),` |
| 142 | `lib/shared/currency/model/currency_model.dart:181` | `Currency('SCR', 'Seychellois Rupee', 'SCR'),` |
| 143 | `lib/shared/currency/model/currency_model.dart:182` | `Currency('SDG', 'Sudanese Pound', 'SDG'),` |
| 144 | `lib/shared/currency/model/currency_model.dart:183` | `Currency('SEK', 'Swedish Krona', 'kr'),` |
| 145 | `lib/shared/currency/model/currency_model.dart:184` | `Currency('SGD', 'Singapore Dollar', r'S$'),` |
| 146 | `lib/shared/currency/model/currency_model.dart:185` | `Currency('SHP', 'Saint Helena Pound', 'SH£'),` |
| 147 | `lib/shared/currency/model/currency_model.dart:186` | `Currency('SLE', 'Sierra Leonean Leone', 'Le'),` |
| 148 | `lib/shared/currency/model/currency_model.dart:187` | `Currency('SOS', 'Somali Shilling', 'Sh'),` |
| 149 | `lib/shared/currency/model/currency_model.dart:188` | `Currency('SRD', 'Surinamese Dollar', r'Sr$'),` |
| 150 | `lib/shared/currency/model/currency_model.dart:189` | `Currency('SSP', 'South Sudanese Pound', 'SSP'),` |
| 151 | `lib/shared/currency/model/currency_model.dart:190` | `Currency('STN', 'São Tomé and Príncipe Dobra', 'Db'),` |
| 152 | `lib/shared/currency/model/currency_model.dart:191` | `Currency('SYP', 'Syrian Pound', 'SYP'),` |
| 153 | `lib/shared/currency/model/currency_model.dart:192` | `Currency('SZL', 'Eswatini Lilangeni', 'E'),` |
| 154 | `lib/shared/currency/model/currency_model.dart:193` | `Currency('THB', 'Thai Baht', '฿'),` |
| 155 | `lib/shared/currency/model/currency_model.dart:194` | `Currency('TJS', 'Tajikistani Somoni', 'TJS'),` |
| 156 | `lib/shared/currency/model/currency_model.dart:195` | `Currency('TMT', 'Turkmenistani Manat', 'TMT'),` |
| 157 | `lib/shared/currency/model/currency_model.dart:196` | `Currency('TND', 'Tunisian Dinar', 'TND', decimalDigits: 3),` |
| 158 | `lib/shared/currency/model/currency_model.dart:197` | `Currency('TOP', 'Tongan Paʻanga', r'T$'),` |
| 159 | `lib/shared/currency/model/currency_model.dart:198` | `Currency('TRY', 'Turkish Lira', '₺'),` |
| 160 | `lib/shared/currency/model/currency_model.dart:199` | `Currency('TTD', 'Trinidad and Tobago Dollar', r'TT$'),` |
| 161 | `lib/shared/currency/model/currency_model.dart:200` | `Currency('TWD', 'New Taiwan Dollar', r'NT$'),` |
| 162 | `lib/shared/currency/model/currency_model.dart:201` | `Currency('TZS', 'Tanzanian Shilling', 'TSh'),` |
| 163 | `lib/shared/currency/model/currency_model.dart:202` | `Currency('UAH', 'Ukrainian Hryvnia', '₴'),` |
| 164 | `lib/shared/currency/model/currency_model.dart:203` | `Currency('UGX', 'Ugandan Shilling', 'USh', decimalDigits: 0),` |
| 165 | `lib/shared/currency/model/currency_model.dart:205` | `Currency('UYU', 'Uruguayan Peso', r'UY$'),` |
| 166 | `lib/shared/currency/model/currency_model.dart:206` | `Currency('UZS', 'Uzbekistani Som', 'UZS'),` |
| 167 | `lib/shared/currency/model/currency_model.dart:207` | `Currency('VES', 'Venezuelan Bolívar', 'VES'),` |
| 168 | `lib/shared/currency/model/currency_model.dart:208` | `Currency('VND', 'Vietnamese Dong', '₫', decimalDigits: 0),` |
| 169 | `lib/shared/currency/model/currency_model.dart:209` | `Currency('VUV', 'Vanuatu Vatu', 'VT', decimalDigits: 0),` |
| 170 | `lib/shared/currency/model/currency_model.dart:210` | `Currency('WST', 'Samoan Tala', r'WS$'),` |
| 171 | `lib/shared/currency/model/currency_model.dart:211` | `Currency('XAF', 'Central African CFA Franc', 'FCFA', decimalDigits: 0),` |
| 172 | `lib/shared/currency/model/currency_model.dart:212` | `Currency('XCD', 'East Caribbean Dollar', r'EC$'),` |
| 173 | `lib/shared/currency/model/currency_model.dart:213` | `Currency('XOF', 'West African CFA Franc', 'CFA', decimalDigits: 0),` |
| 174 | `lib/shared/currency/model/currency_model.dart:214` | `Currency('XPF', 'CFP Franc', 'CFP', decimalDigits: 0),` |
| 175 | `lib/shared/currency/model/currency_model.dart:215` | `Currency('YER', 'Yemeni Rial', 'YER'),` |
| 176 | `lib/shared/currency/model/currency_model.dart:216` | `Currency('ZAR', 'South African Rand', 'R'),` |
| 177 | `lib/shared/currency/model/currency_model.dart:217` | `Currency('ZMW', 'Zambian Kwacha', 'ZK'),` |
| 178 | `lib/shared/currency/model/currency_model.dart:218` | `Currency('ZWG', 'Zimbabwe Gold', 'ZiG'),` |
| 179 | `lib/shared/currency/utils/currency_amount.dart:62` | `return '${negative ? '-' : ''}$whole';` |
| 180 | `lib/shared/currency/utils/currency_amount.dart:68` | `return '${negative ? '-' : ''}$whole.$fraction';` |

### I.2 Human-readable string literals (43 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/core/database/database_migrations.dart:26` | `'Unsupported database version $newVersion '` |
| 2 | `lib/core/database/database_migrations.dart:27` | `'(current schema is $databaseSchemaVersion).',` |
| 3 | `lib/core/widgets/app_label_value_row.dart:34` | `'label must be String/Widget',` |
| 4 | `lib/core/widgets/app_label_value_row.dart:38` | `'value must be String/Widget',` |
| 5 | `lib/features/attachments/data/repositories/attachment_repository.dart:16` | `orderBy: 'created_at ASC',` |
| 6 | `lib/features/audit/data/repositories/audit_log_repository.dart:51` | `orderBy: 'created_at DESC',` |
| 7 | `lib/features/backup/data/repositories/backup_repository.dart:14` | `orderBy: 'created_at DESC',` |
| 8 | `lib/features/budgets/data/repositories/budget_repository.dart:17` | `orderBy: 'created_at DESC',` |
| 9 | `lib/features/budgets/data/repositories/budget_repository.dart:66` | `orderBy: 'created_at ASC',` |
| 10 | `lib/features/calculators/data/repositories/calculator_history_repository.dart:19` | `orderBy: 'created_at DESC',` |
| 11 | `lib/features/notifications/data/repositories/notification_repository.dart:15` | `orderBy: 'created_at DESC',` |
| 12 | `lib/features/recurring/data/repositories/recurring_repository.dart:91` | `throw StateError('Recurring transaction $recurringId not found');` |
| 13 | `lib/features/recurring/data/repositories/recurring_repository.dart:108` | `throw StateError('Wallet ${recurring.walletId} not found');` |
| 14 | `lib/features/reports/data/repositories/saved_report_repository.dart:16` | `orderBy: 'created_at DESC',` |
| 15 | `lib/features/savings/data/repositories/savings_repository.dart:17` | `orderBy: 'created_at DESC',` |
| 16 | `lib/features/savings/data/repositories/savings_repository.dart:65` | `orderBy: 'contribution_date DESC, created_at DESC',` |
| 17 | `lib/features/settings/data/repositories/settings_repository.dart:15` | `final rows = await db.query('app_settings', orderBy: 'key ASC');` |
| 18 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:77` | `'Use 2–6 items for a bottom bar',` |
| 19 | `lib/features/transfers/data/repositories/transfer_repository.dart:21` | `'Insufficient balance in wallet $walletId: '` |
| 20 | `lib/features/transfers/data/repositories/transfer_repository.dart:38` | `'Payment amount exceeds the credit card outstanding balance '` |
| 21 | `lib/features/transfers/data/repositories/transfer_repository.dart:57` | `String toString() => 'Transfer $transferId has already been recorded.';` |
| 22 | `lib/features/transfers/data/repositories/transfer_repository.dart:151` | `throw InvalidTransferException('Transfer ${transfer.id} not found.');` |
| 23 | `lib/features/transfers/data/repositories/transfer_repository.dart:191` | `throw InvalidTransferException('Transfer $id not found.');` |
| 24 | `lib/features/transfers/data/repositories/transfer_repository.dart:234` | `throw InvalidTransferException('Wallet $id not found.');` |
| 25 | `lib/features/transfers/data/repositories/transfer_repository.dart:268` | `'Transfer amount must be greater than zero.',` |
| 26 | `lib/features/transfers/data/repositories/transfer_repository.dart:281` | `'Credit cards cannot be used as a transfer source.',` |
| 27 | `lib/features/transfers/data/repositories/transfer_repository.dart:293` | `'Both wallets must be active to transfer.',` |
| 28 | `lib/features/transfers/data/repositories/transfer_repository.dart:301` | `'Both wallets must use the same currency.',` |
| 29 | `lib/features/wallets/data/models/wallet_history.dart:38` | `'$transactionCount transaction${transactionCount == 1 ? '' : 's'}',` |
| 30 | `lib/features/wallets/data/models/wallet_history.dart:42` | `parts.add('$transferCount transfer${transferCount == 1 ? '' : 's'}');` |
| 31 | `lib/features/wallets/data/models/wallet_history.dart:46` | `'$recurringCount recurring rule${recurringCount == 1 ? '' : 's'}',` |
| 32 | `lib/features/wallets/data/models/wallet_history.dart:51` | `'$savingsContributionCount savings contribution'` |
| 33 | `lib/features/wallets/data/models/wallet_history.dart:77` | `String toString() => 'Wallet not found';` |
| 34 | `lib/features/wallets/data/models/wallet_history.dart:88` | `'(${history.reason}). Deactivate it instead.';` |
| 35 | `lib/features/wallets/data/repositories/wallet_repository.dart:152` | `'while financial history exists.',` |
| 36 | `lib/features/wallets/data/repositories/wallet_repository.dart:157` | `'Cannot change wallet currency while financial history exists.',` |
| 37 | `lib/features/wallets/data/repositories/wallet_repository.dart:487` | `? 'Credit card payment: $fromName → $toName'` |
| 38 | `lib/features/wallets/data/repositories/wallet_repository.dart:494` | `title = 'Transfer to $toName';` |
| 39 | `lib/features/wallets/data/repositories/wallet_repository.dart:535` | `throw const WalletValidationException('Wallet name cannot be empty.');` |
| 40 | `lib/features/wallets/data/repositories/wallet_repository.dart:540` | `'Currency "$currency" is not a valid ISO 4217 code.',` |
| 41 | `lib/features/wallets/data/repositories/wallet_repository.dart:545` | `'Opening balance cannot be negative for this wallet type.',` |
| 42 | `lib/features/wallets/data/repositories/wallet_repository.dart:549` | `throw const WalletValidationException('Credit limit cannot be negative.');` |
| 43 | `lib/features/wallets/data/repositories/wallet_repository.dart:574` | `'A wallet named "${wallet.name}" already exists.',` |

### I.3 All extracted single-quoted strings (346 hits)

| # | File:line | Value | Source line |
|---|---|---|---|
| 1 | `lib/app/router/app_router.dart:67` | `lockCurrency` | `final locked = params['lockCurrency'] == 'true';` |
| 2 | `lib/app/router/app_router.dart:78` | `/wallets/:id/edit` | `path: '/wallets/:id/edit',` |
| 3 | `lib/app/router/app_router.dart:91` | `/wallets/:id/transactions` | `path: '/wallets/:id/transactions',` |
| 4 | `lib/app/router/app_router.dart:98` | `/wallets/:id` | `path: '/wallets/:id',` |
| 5 | `lib/app/router/app_router.dart:110` | `walletId` | `final walletId = s.uri.queryParameters['walletId'];` |
| 6 | `lib/app/router/app_router.dart:123` | `/transactions/:id/edit` | `path: '/transactions/:id/edit',` |
| 7 | `lib/app/router/app_router.dart:136` | `/transactions/:id` | `path: '/transactions/:id',` |
| 8 | `lib/app/router/app_router.dart:151` | `fromWalletId` | `initialFromWalletId: params['fromWalletId'],` |
| 9 | `lib/app/router/app_router.dart:152` | `toWalletId` | `initialToWalletId: params['toWalletId'],` |
| 10 | `lib/app/router/app_router.dart:153` | `lockToWallet` | `lockToWallet: params['lockToWallet'] == 'true',` |
| 11 | `lib/app/router/app_router.dart:159` | `/transfers/:id/edit` | `path: '/transfers/:id/edit',` |
| 12 | `lib/app/router/app_router.dart:172` | `/transfers/:id` | `path: '/transfers/:id',` |
| 13 | `lib/app/router/app_routes.dart:11` | `/wallets/$id` | `static String walletDetails(String id) => '/wallets/$id';` |
| 14 | `lib/app/router/app_routes.dart:12` | `/wallets/$id/edit` | `static String walletEdit(String id) => '/wallets/$id/edit';` |
| 15 | `lib/app/router/app_routes.dart:13` | `/wallets/$id/transactions` | `static String walletTransactions(String id) => '/wallets/$id/transactions';` |
| 16 | `lib/app/router/app_routes.dart:17` | `/transactions/$id` | `static String transactionDetails(String id) => '/transactions/$id';` |
| 17 | `lib/app/router/app_routes.dart:18` | `/transactions/$id/edit` | `static String transactionEdit(String id) => '/transactions/$id/edit';` |
| 18 | `lib/app/router/app_routes.dart:22` | `/transfers/$id` | `static String transferDetails(String id) => '/transfers/$id';` |
| 19 | `lib/app/router/app_routes.dart:23` | `/transfers/$id/edit` | `static String transferEdit(String id) => '/transfers/$id/edit';` |
| 20 | `lib/core/database/database_migrations.dart:26` | `Unsupported database version $newVersion` | `'Unsupported database version $newVersion '` |
| 21 | `lib/core/database/database_migrations.dart:27` | `(current schema is $databaseSchemaVersion).` | `'(current schema is $databaseSchemaVersion).',` |
| 22 | `lib/core/theme/app_colors.dart:109` | `#EF4444` | `'#EF4444': (light: Color(0xFFEF4444), dark: Color(0xFFF87171)), // Red` |
| 23 | `lib/core/theme/app_colors.dart:110` | `#0EA5E9` | `'#0EA5E9': (light: Color(0xFF0284C7), dark: Color(0xFF38BDF8)), // Sky` |
| 24 | `lib/core/theme/app_colors.dart:112` | `#EC4899` | `'#EC4899': (light: Color(0xFFEC4899), dark: Color(0xFFF472B6)), // Pink` |
| 25 | `lib/core/theme/app_colors.dart:122` | `#EF4444` | `'#EF4444': (start: Color(0xFFDC2626), end: Color(0xFFB91C1C)), // Red` |
| 26 | `lib/core/theme/app_colors.dart:123` | `#0EA5E9` | `'#0EA5E9': (start: Color(0xFF0369A1), end: Color(0xFF075985)), // Sky` |
| 27 | `lib/core/theme/app_colors.dart:125` | `#EC4899` | `'#EC4899': (start: Color(0xFFDB2777), end: Color(0xFFBE185D)), // Pink` |
| 28 | `lib/core/utils/app_date_formats.dart:18` | `MMM d, y` | `static String shortDate(DateTime date) => DateFormat('MMM d, y').format(date);` |
| 29 | `lib/core/utils/app_date_formats.dart:22` | `EEEE, MMM d, y` | `DateFormat('EEEE, MMM d, y').format(date);` |
| 30 | `lib/core/utils/app_date_formats.dart:25` | `h:mm a` | `static String time(DateTime date) => DateFormat('h:mm a').format(date);` |
| 31 | `lib/core/widgets/app_field_action_button.dart:73` | `$badgeCount` | `'$badgeCount',` |
| 32 | `lib/core/widgets/app_label_value_row.dart:34` | `label must be String/Widget` | `'label must be String/Widget',` |
| 33 | `lib/core/widgets/app_label_value_row.dart:38` | `value must be String/Widget` | `'value must be String/Widget',` |
| 34 | `lib/features/attachments/data/repositories/attachment_repository.dart:14` | `transaction_id = ?` | `where: 'transaction_id = ?',` |
| 35 | `lib/features/attachments/data/repositories/attachment_repository.dart:29` | `id = ?` | `await db.delete('attachments', where: 'id = ?', whereArgs: [id]);` |
| 36 | `lib/features/audit/data/repositories/audit_log_repository.dart:40` | `entity_type = ?` | `conditions.add('entity_type = ?');` |
| 37 | `lib/features/audit/data/repositories/audit_log_repository.dart:44` | `entity_id = ?` | `conditions.add('entity_id = ?');` |
| 38 | `lib/features/backup/data/repositories/backup_repository.dart:39` | `id = ?` | `where: 'id = ?',` |
| 39 | `lib/features/backup/data/repositories/backup_repository.dart:46` | `id = ?` | `await db.delete('backup_history', where: 'id = ?', whereArgs: [id]);` |
| 40 | `lib/features/budgets/data/repositories/budget_repository.dart:15` | `is_active = ?` | `where: isActive == null ? null : 'is_active = ?',` |
| 41 | `lib/features/budgets/data/repositories/budget_repository.dart:26` | `id = ?` | `where: 'id = ?',` |
| 42 | `lib/features/budgets/data/repositories/budget_repository.dart:48` | `id = ?` | `where: 'id = ?',` |
| 43 | `lib/features/budgets/data/repositories/budget_repository.dart:57` | `id = ?` | `await db.delete('budgets', where: 'id = ?', whereArgs: [id]);` |
| 44 | `lib/features/budgets/data/repositories/budget_repository.dart:64` | `budget_id = ?` | `where: budgetId == null ? null : 'budget_id = ?',` |
| 45 | `lib/features/budgets/data/repositories/budget_repository.dart:79` | `id = ?` | `await db.delete('budget_categories', where: 'id = ?', whereArgs: [id]);` |
| 46 | `lib/features/budgets/data/repositories/budget_repository.dart:86` | `budget_id = ?` | `where: budgetId == null ? null : 'budget_id = ?',` |
| 47 | `lib/features/budgets/data/repositories/budget_repository.dart:88` | `start_date DESC` | `orderBy: 'start_date DESC',` |
| 48 | `lib/features/calculators/data/models/calculator_history_model.dart:8` | `EMI` | `emi('EMI'),` |
| 49 | `lib/features/calculators/data/models/calculator_history_model.dart:9` | `SIP` | `sip('SIP'),` |
| 50 | `lib/features/calculators/data/models/calculator_history_model.dart:11` | `FD` | `fd('FD'),` |
| 51 | `lib/features/calculators/data/models/calculator_history_model.dart:12` | `RD` | `rd('RD'),` |
| 52 | `lib/features/calculators/data/models/calculator_history_model.dart:13` | `GST` | `gst('GST'),` |
| 53 | `lib/features/calculators/data/repositories/calculator_history_repository.dart:17` | `calculator_type = ?` | `where: calculatorType == null ? null : 'calculator_type = ?',` |
| 54 | `lib/features/calculators/data/repositories/calculator_history_repository.dart:33` | `id = ?` | `await db.delete('calculator_history', where: 'id = ?', whereArgs: [id]);` |
| 55 | `lib/features/categories/data/repositories/category_repository.dart:19` | `is_active = 1` | `if (!includeInactive) conditions.add('is_active = 1');` |
| 56 | `lib/features/categories/data/repositories/category_repository.dart:21` | `type = ?` | `conditions.add('type = ?');` |
| 57 | `lib/features/categories/data/repositories/category_repository.dart:25` | `parent_id = ?` | `conditions.add('parent_id = ?');` |
| 58 | `lib/features/categories/data/repositories/category_repository.dart:33` | `sort_order ASC, name COLLATE NOCASE ASC` | `orderBy: 'sort_order ASC, name COLLATE NOCASE ASC',` |
| 59 | `lib/features/categories/data/repositories/category_repository.dart:42` | `id = ?` | `where: 'id = ?',` |
| 60 | `lib/features/categories/data/repositories/category_repository.dart:64` | `id = ?` | `where: 'id = ?',` |
| 61 | `lib/features/categories/data/repositories/category_repository.dart:75` | `id = ?` | `where: 'id = ?',` |
| 62 | `lib/features/categories/data/repositories/category_repository.dart:84` | `id = ?` | `await db.delete('categories', where: 'id = ?', whereArgs: [id]);` |
| 63 | `lib/features/notifications/data/repositories/notification_repository.dart:14` | `is_read = 0` | `where: unreadOnly == true ? 'is_read = 0' : null,` |
| 64 | `lib/features/notifications/data/repositories/notification_repository.dart:31` | `id = ?` | `where: 'id = ?',` |
| 65 | `lib/features/notifications/data/repositories/notification_repository.dart:38` | `is_read = 0` | `await db.update('notifications', {'is_read': 1}, where: 'is_read = 0');` |
| 66 | `lib/features/notifications/data/repositories/notification_repository.dart:43` | `id = ?` | `await db.delete('notifications', where: 'id = ?', whereArgs: [id]);` |
| 67 | `lib/features/overview/presentation/pages/overview_page.dart:100` | `${AppRoutes.transactionNew}?type=$query` | `await context.push<Object?>('${AppRoutes.transactionNew}?type=$query');` |
| 68 | `lib/features/recurring/data/repositories/recurring_repository.dart:17` | `is_active = ?` | `where: isActive == null ? null : 'is_active = ?',` |
| 69 | `lib/features/recurring/data/repositories/recurring_repository.dart:19` | `next_occurrence ASC` | `orderBy: 'next_occurrence ASC',` |
| 70 | `lib/features/recurring/data/repositories/recurring_repository.dart:28` | `id = ?` | `where: 'id = ?',` |
| 71 | `lib/features/recurring/data/repositories/recurring_repository.dart:43` | `next_occurrence ASC` | `orderBy: 'next_occurrence ASC',` |
| 72 | `lib/features/recurring/data/repositories/recurring_repository.dart:63` | `id = ?` | `where: 'id = ?',` |
| 73 | `lib/features/recurring/data/repositories/recurring_repository.dart:72` | `id = ?` | `await db.delete('recurring_transactions', where: 'id = ?', whereArgs: [id]);` |
| 74 | `lib/features/recurring/data/repositories/recurring_repository.dart:86` | `id = ?` | `where: 'id = ?',` |
| 75 | `lib/features/recurring/data/repositories/recurring_repository.dart:91` | `Recurring transaction $recurringId not found` | `throw StateError('Recurring transaction $recurringId not found');` |
| 76 | `lib/features/recurring/data/repositories/recurring_repository.dart:103` | `id = ?` | `where: 'id = ?',` |
| 77 | `lib/features/recurring/data/repositories/recurring_repository.dart:108` | `Wallet ${recurring.walletId} not found` | `throw StateError('Wallet ${recurring.walletId} not found');` |
| 78 | `lib/features/recurring/data/repositories/recurring_repository.dart:136` | `id = ?` | `where: 'id = ?',` |
| 79 | `lib/features/reports/data/repositories/saved_report_repository.dart:14` | `report_type = ?` | `where: reportType == null ? null : 'report_type = ?',` |
| 80 | `lib/features/reports/data/repositories/saved_report_repository.dart:29` | `id = ?` | `await db.delete('saved_reports', where: 'id = ?', whereArgs: [id]);` |
| 81 | `lib/features/savings/data/repositories/savings_repository.dart:15` | `status = ?` | `where: status == null ? null : 'status = ?',` |
| 82 | `lib/features/savings/data/repositories/savings_repository.dart:26` | `id = ?` | `where: 'id = ?',` |
| 83 | `lib/features/savings/data/repositories/savings_repository.dart:48` | `id = ?` | `where: 'id = ?',` |
| 84 | `lib/features/savings/data/repositories/savings_repository.dart:56` | `id = ?` | `await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);` |
| 85 | `lib/features/savings/data/repositories/savings_repository.dart:63` | `goal_id = ?` | `where: 'goal_id = ?',` |
| 86 | `lib/features/savings/data/repositories/savings_repository.dart:89` | `id = ?` | `where: 'id = ?',` |
| 87 | `lib/features/savings/data/repositories/savings_repository.dart:97` | `id = ?` | `await db.delete('savings_contributions', where: 'id = ?', whereArgs: [id]);` |
| 88 | `lib/features/savings/data/repositories/savings_repository.dart:110` | `goal_id = ?` | `where: 'goal_id = ?',` |
| 89 | `lib/features/settings/data/repositories/settings_repository.dart:15` | `key ASC` | `final rows = await db.query('app_settings', orderBy: 'key ASC');` |
| 90 | `lib/features/settings/data/repositories/settings_repository.dart:23` | `key = ?` | `where: 'key = ?',` |
| 91 | `lib/features/settings/data/repositories/settings_repository.dart:56` | `key = ?` | `await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);` |
| 92 | `lib/features/settings/presentation/widgets/theme_selector.dart:35` | `theme-option-${_options[i].$1.name}` | `key: ValueKey('theme-option-${_options[i].$1.name}'),` |
| 93 | `lib/features/tags/data/repositories/tag_repository.dart:14` | `name COLLATE NOCASE ASC` | `final rows = await db.query('tags', orderBy: 'name COLLATE NOCASE ASC');` |
| 94 | `lib/features/tags/data/repositories/tag_repository.dart:26` | `id = ?` | `await db.delete('tags', where: 'id = ?', whereArgs: [id]);` |
| 95 | `lib/features/tags/data/repositories/tag_repository.dart:68` | `transaction_id = ?` | `where: 'transaction_id = ?',` |
| 96 | `lib/features/transactions/data/repositories/transaction_repository.dart:25` | `transaction_date >= ?` | `conditions.add('transaction_date >= ?');` |
| 97 | `lib/features/transactions/data/repositories/transaction_repository.dart:29` | `transaction_date <= ?` | `conditions.add('transaction_date <= ?');` |
| 98 | `lib/features/transactions/data/repositories/transaction_repository.dart:33` | `wallet_id = ?` | `conditions.add('wallet_id = ?');` |
| 99 | `lib/features/transactions/data/repositories/transaction_repository.dart:37` | `category_id = ?` | `conditions.add('category_id = ?');` |
| 100 | `lib/features/transactions/data/repositories/transaction_repository.dart:41` | `type = ?` | `conditions.add('type = ?');` |
| 101 | `lib/features/transactions/data/repositories/transaction_repository.dart:58` | `id = ?` | `where: 'id = ?',` |
| 102 | `lib/features/transactions/data/repositories/transaction_repository.dart:85` | `id = ?` | `where: 'id = ?',` |
| 103 | `lib/features/transactions/data/repositories/transaction_repository.dart:98` | `id = ?` | `where: 'id = ?',` |
| 104 | `lib/features/transactions/data/repositories/transaction_repository.dart:109` | `id = ?` | `where: 'id = ?',` |
| 105 | `lib/features/transactions/data/repositories/transaction_repository.dart:121` | `currency_code = ?` | `final conditions = <String>['deleted_at IS NULL', 'currency_code = ?'];` |
| 106 | `lib/features/transactions/data/repositories/transaction_repository.dart:124` | `transaction_date >= ?` | `conditions.add('transaction_date >= ?');` |
| 107 | `lib/features/transactions/data/repositories/transaction_repository.dart:128` | `transaction_date <= ?` | `conditions.add('transaction_date <= ?');` |
| 108 | `lib/features/transfers/data/repositories/transfer_repository.dart:21` | `Insufficient balance in wallet $walletId:` | `'Insufficient balance in wallet $walletId: '` |
| 109 | `lib/features/transfers/data/repositories/transfer_repository.dart:22` | `available $available, required $required` | `'available $available, required $required';` |
| 110 | `lib/features/transfers/data/repositories/transfer_repository.dart:38` | `Payment amount exceeds the credit card outstanding balance` | `'Payment amount exceeds the credit card outstanding balance '` |
| 111 | `lib/features/transfers/data/repositories/transfer_repository.dart:39` | `(outstanding $outstanding, requested $requested).` | `'(outstanding $outstanding, requested $requested).';` |
| 112 | `lib/features/transfers/data/repositories/transfer_repository.dart:57` | `Transfer $transferId has already been recorded.` | `String toString() => 'Transfer $transferId has already been recorded.';` |
| 113 | `lib/features/transfers/data/repositories/transfer_repository.dart:96` | `transfer_date >= ?` | `conditions.add('transfer_date >= ?');` |
| 114 | `lib/features/transfers/data/repositories/transfer_repository.dart:100` | `transfer_date <= ?` | `conditions.add('transfer_date <= ?');` |
| 115 | `lib/features/transfers/data/repositories/transfer_repository.dart:117` | `id = ?` | `where: 'id = ?',` |
| 116 | `lib/features/transfers/data/repositories/transfer_repository.dart:151` | `Transfer ${transfer.id} not found.` | `throw InvalidTransferException('Transfer ${transfer.id} not found.');` |
| 117 | `lib/features/transfers/data/repositories/transfer_repository.dart:166` | `id = ?` | `where: 'id = ?',` |
| 118 | `lib/features/transfers/data/repositories/transfer_repository.dart:179` | `id = ?` | `where: 'id = ?',` |
| 119 | `lib/features/transfers/data/repositories/transfer_repository.dart:191` | `Transfer $id not found.` | `throw InvalidTransferException('Transfer $id not found.');` |
| 120 | `lib/features/transfers/data/repositories/transfer_repository.dart:198` | `id = ?` | `where: 'id = ?',` |
| 121 | `lib/features/transfers/data/repositories/transfer_repository.dart:208` | `id = ?` | `where: 'id = ?',` |
| 122 | `lib/features/transfers/data/repositories/transfer_repository.dart:218` | `id = ?` | `where: 'id = ?',` |
| 123 | `lib/features/transfers/data/repositories/transfer_repository.dart:234` | `Wallet $id not found.` | `throw InvalidTransferException('Wallet $id not found.');` |
| 124 | `lib/features/transfers/data/repositories/transfer_repository.dart:248` | `wallet_id = ?` | `where: 'wallet_id = ?',` |
| 125 | `lib/features/transfers/data/repositories/transfer_repository.dart:268` | `Transfer amount must be greater than zero.` | `'Transfer amount must be greater than zero.',` |
| 126 | `lib/features/transfers/data/repositories/transfer_repository.dart:281` | `Credit cards cannot be used as a transfer source.` | `'Credit cards cannot be used as a transfer source.',` |
| 127 | `lib/features/transfers/data/repositories/transfer_repository.dart:293` | `Both wallets must be active to transfer.` | `'Both wallets must be active to transfer.',` |
| 128 | `lib/features/transfers/data/repositories/transfer_repository.dart:301` | `Both wallets must use the same currency.` | `'Both wallets must use the same currency.',` |
| 129 | `lib/features/wallets/data/models/wallet_history.dart:38` | `$transactionCount transaction${transactionCount == 1 ?` | `'$transactionCount transaction${transactionCount == 1 ? '' : 's'}',` |
| 130 | `lib/features/wallets/data/models/wallet_history.dart:42` | `$transferCount transfer${transferCount == 1 ?` | `parts.add('$transferCount transfer${transferCount == 1 ? '' : 's'}');` |
| 131 | `lib/features/wallets/data/models/wallet_history.dart:46` | `$recurringCount recurring rule${recurringCount == 1 ?` | `'$recurringCount recurring rule${recurringCount == 1 ? '' : 's'}',` |
| 132 | `lib/features/wallets/data/models/wallet_history.dart:51` | `$savingsContributionCount savings contribution` | `'$savingsContributionCount savings contribution'` |
| 133 | `lib/features/wallets/data/models/wallet_history.dart:52` | `${savingsContributionCount == 1 ?` | `'${savingsContributionCount == 1 ? '' : 's'}',` |
| 134 | `lib/features/wallets/data/models/wallet_history.dart:59` | `WalletHistoryInfo($reason)` | `String toString() => 'WalletHistoryInfo($reason)';` |
| 135 | `lib/features/wallets/data/models/wallet_history.dart:77` | `Wallet not found` | `String toString() => 'Wallet not found';` |
| 136 | `lib/features/wallets/data/models/wallet_history.dart:88` | `(${history.reason}). Deactivate it instead.` | `'(${history.reason}). Deactivate it instead.';` |
| 137 | `lib/features/wallets/data/repositories/wallet_repository.dart:30` | `is_active = ?` | `conditions.add('is_active = ?');` |
| 138 | `lib/features/wallets/data/repositories/wallet_repository.dart:33` | `is_active = 1` | `conditions.add('is_active = 1');` |
| 139 | `lib/features/wallets/data/repositories/wallet_repository.dart:36` | `type = ?` | `conditions.add('type = ?');` |
| 140 | `lib/features/wallets/data/repositories/wallet_repository.dart:40` | `include_in_total = ?` | `conditions.add('include_in_total = ?');` |
| 141 | `lib/features/wallets/data/repositories/wallet_repository.dart:45` | `instr(lower(name), lower(?)) > 0` | `conditions.add('instr(lower(name), lower(?)) > 0');` |
| 142 | `lib/features/wallets/data/repositories/wallet_repository.dart:52` | `name COLLATE NOCASE DESC` | `WalletSortOrder.nameDesc => 'name COLLATE NOCASE DESC',` |
| 143 | `lib/features/wallets/data/repositories/wallet_repository.dart:53` | `name COLLATE NOCASE ASC` | `_ => 'name COLLATE NOCASE ASC',` |
| 144 | `lib/features/wallets/data/repositories/wallet_repository.dart:126` | `id = ?` | `where: 'id = ?',` |
| 145 | `lib/features/wallets/data/repositories/wallet_repository.dart:152` | `while financial history exists.` | `'while financial history exists.',` |
| 146 | `lib/features/wallets/data/repositories/wallet_repository.dart:157` | `Cannot change wallet currency while financial history exists.` | `'Cannot change wallet currency while financial history exists.',` |
| 147 | `lib/features/wallets/data/repositories/wallet_repository.dart:171` | `id = ?` | `where: 'id = ?',` |
| 148 | `lib/features/wallets/data/repositories/wallet_repository.dart:211` | `id = ?` | `where: 'id = ?',` |
| 149 | `lib/features/wallets/data/repositories/wallet_repository.dart:221` | `id = ?` | `where: 'id = ?',` |
| 150 | `lib/features/wallets/data/repositories/wallet_repository.dart:229` | `id = ?` | `await db.delete('wallets', where: 'id = ?', whereArgs: [id]);` |
| 151 | `lib/features/wallets/data/repositories/wallet_repository.dart:280` | `is_active = 1` | `where: includeInactive ? null : 'is_active = 1',` |
| 152 | `lib/features/wallets/data/repositories/wallet_repository.dart:281` | `name COLLATE NOCASE ASC` | `orderBy: 'name COLLATE NOCASE ASC',` |
| 153 | `lib/features/wallets/data/repositories/wallet_repository.dart:290` | `wallet_id = ?` | `where: 'wallet_id = ?',` |
| 154 | `lib/features/wallets/data/repositories/wallet_repository.dart:389` | `t.wallet_id = ?` | `conditions.add('t.wallet_id = ?');` |
| 155 | `lib/features/wallets/data/repositories/wallet_repository.dart:393` | `t.type = 'income'` | `conditions.add("t.type = 'income'");` |
| 156 | `lib/features/wallets/data/repositories/wallet_repository.dart:395` | `t.type = 'expense'` | `conditions.add("t.type = 'expense'");` |
| 157 | `lib/features/wallets/data/repositories/wallet_repository.dart:398` | `t.transaction_date >= ?` | `conditions.add('t.transaction_date >= ?');` |
| 158 | `lib/features/wallets/data/repositories/wallet_repository.dart:402` | `t.transaction_date <= ?` | `conditions.add('t.transaction_date <= ?');` |
| 159 | `lib/features/wallets/data/repositories/wallet_repository.dart:452` | `tr.transfer_date >= ?` | `conditions.add('tr.transfer_date >= ?');` |
| 160 | `lib/features/wallets/data/repositories/wallet_repository.dart:456` | `tr.transfer_date <= ?` | `conditions.add('tr.transfer_date <= ?');` |
| 161 | `lib/features/wallets/data/repositories/wallet_repository.dart:476` | `Wallet` | `final fromName = row['from_name'] as String? ?? 'Wallet';` |
| 162 | `lib/features/wallets/data/repositories/wallet_repository.dart:477` | `Wallet` | `final toName = row['to_name'] as String? ?? 'Wallet';` |
| 163 | `lib/features/wallets/data/repositories/wallet_repository.dart:487` | `Credit card payment: $fromName → $toName` | `? 'Credit card payment: $fromName → $toName'` |
| 164 | `lib/features/wallets/data/repositories/wallet_repository.dart:488` | `Transfer: $fromName → $toName` | `: 'Transfer: $fromName → $toName';` |
| 165 | `lib/features/wallets/data/repositories/wallet_repository.dart:494` | `Transfer to $toName` | `title = 'Transfer to $toName';` |
| 166 | `lib/features/wallets/data/repositories/wallet_repository.dart:535` | `Wallet name cannot be empty.` | `throw const WalletValidationException('Wallet name cannot be empty.');` |
| 167 | `lib/features/wallets/data/repositories/wallet_repository.dart:540` | `Currency "$currency" is not a valid ISO 4217 code.` | `'Currency "$currency" is not a valid ISO 4217 code.',` |
| 168 | `lib/features/wallets/data/repositories/wallet_repository.dart:549` | `Credit limit cannot be negative.` | `throw const WalletValidationException('Credit limit cannot be negative.');` |
| 169 | `lib/features/wallets/data/repositories/wallet_repository.dart:574` | `A wallet named "${wallet.name}" already exists.` | `'A wallet named "${wallet.name}" already exists.',` |
| 170 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:70` | `${AppRoutes.transferNew}?toWalletId=${wallet.id}&lockToWallet=true` | `'${AppRoutes.transferNew}?toWalletId=${wallet.id}&lockToWallet=true',` |
| 171 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:235` | `wallet-icon-${entry.key}` | `key: ValueKey('wallet-icon-${entry.key}'),` |
| 172 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:301` | `wallet-color-$hex` | `key: ValueKey('wallet-color-$hex'),` |
| 173 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:42` | `$start${AppStrings.rangeSeparator}$end` | `return '$start${AppStrings.rangeSeparator}$end';` |
| 174 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:129` | `${wallet.isActive ? AppStrings.walletHasHistoryBody : AppStrings.walletHasHistoryInactiveBody}\n\n` | `'${wallet.isActive ? AppStrings.walletHasHistoryBody : AppStrings.walletHasHistoryInactiveBody}\n\n'` |
| 175 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:130` | `${AppStrings.linkedRecords(history.reason)}` | `'${AppStrings.linkedRecords(history.reason)}',` |
| 176 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:141` | `wallet-type-filter-${type.dbValue}` | `'wallet-type-filter-${type.dbValue}',` |
| 177 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:227` | `wallet-sort-filter-balanceHigh` | `'wallet-sort-filter-balanceHigh',` |
| 178 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:235` | `wallet-sort-filter-balanceLow` | `'wallet-sort-filter-balanceLow',` |
| 179 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:284` | `${AppStrings.outstanding}` | `text: '${AppStrings.outstanding} ',` |
| 180 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:304` | `${AppStrings.limit}` | `TextSpan(text: '${AppStrings.limit} ', style: labelStyle),` |
| 181 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:41` | `lockCurrency` | `if (locked != null && locked.isNotEmpty) 'lockCurrency': 'true',` |
| 182 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:390` | `wallet-picker-currency-$code` | `key: ValueKey('wallet-picker-currency-$code'),` |
| 183 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:90` | `#${value.toRadixString(16).padLeft(6,` | `return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';` |
| 184 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:167` | `[A-Za-z.]$` | `final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(currency.symbol);` |
| 185 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:169` | `${currency.symbol}\u00A0` | `? '${currency.symbol}\u00A0'` |
| 186 | `lib/shared/currency/model/currency_model.dart:11` | `en_US` | `this.locale = 'en_US',` |
| 187 | `lib/shared/currency/model/currency_model.dart:29` | `[A-Za-z.]$` | `final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(symbol);` |
| 188 | `lib/shared/currency/model/currency_model.dart:30` | `$symbol\u00A0` | `final normalizedSymbol = needsSpace ? '$symbol\u00A0' : symbol;` |
| 189 | `lib/shared/currency/model/currency_model.dart:39` | `$sign$normalizedSymbol${_compactAmount(amount.abs())}` | `return '$sign$normalizedSymbol${_compactAmount(amount.abs())}';` |
| 190 | `lib/shared/currency/model/currency_model.dart:59` | `${formatter.format(rounded)}$suffix` | `return '${formatter.format(rounded)}$suffix';` |
| 191 | `lib/shared/currency/model/currency_model.dart:63` | `USD` | `static const usd = Currency('USD', 'US Dollar', r'$');` |
| 192 | `lib/shared/currency/model/currency_model.dart:66` | `AED` | `Currency('AED', 'UAE Dirham', 'AED'),` |
| 193 | `lib/shared/currency/model/currency_model.dart:67` | `AFN` | `Currency('AFN', 'Afghan Afghani', 'AFN'),` |
| 194 | `lib/shared/currency/model/currency_model.dart:68` | `ALL` | `Currency('ALL', 'Albanian Lek', 'ALL'),` |
| 195 | `lib/shared/currency/model/currency_model.dart:69` | `AMD` | `Currency('AMD', 'Armenian Dram', '֏'),` |
| 196 | `lib/shared/currency/model/currency_model.dart:70` | `ANG` | `Currency('ANG', 'Netherlands Antillean Guilder', 'ƒ'),` |
| 197 | `lib/shared/currency/model/currency_model.dart:71` | `AOA` | `Currency('AOA', 'Angolan Kwanza', 'Kz'),` |
| 198 | `lib/shared/currency/model/currency_model.dart:72` | `ARS` | `Currency('ARS', 'Argentine Peso', r'AR$'),` |
| 199 | `lib/shared/currency/model/currency_model.dart:73` | `AUD` | `Currency('AUD', 'Australian Dollar', r'A$'),` |
| 200 | `lib/shared/currency/model/currency_model.dart:74` | `AWG` | `Currency('AWG', 'Aruban Florin', 'Afl.'),` |
| 201 | `lib/shared/currency/model/currency_model.dart:75` | `AZN` | `Currency('AZN', 'Azerbaijani Manat', '₼'),` |
| 202 | `lib/shared/currency/model/currency_model.dart:76` | `BAM` | `Currency('BAM', 'Bosnia-Herzegovina Convertible Mark', 'KM'),` |
| 203 | `lib/shared/currency/model/currency_model.dart:77` | `BBD` | `Currency('BBD', 'Barbadian Dollar', r'Bds$'),` |
| 204 | `lib/shared/currency/model/currency_model.dart:78` | `BDT` | `Currency('BDT', 'Bangladeshi Taka', '৳', locale: 'en_IN'),` |
| 205 | `lib/shared/currency/model/currency_model.dart:79` | `BHD` | `Currency('BHD', 'Bahraini Dinar', 'BHD', decimalDigits: 3),` |
| 206 | `lib/shared/currency/model/currency_model.dart:80` | `BIF` | `Currency('BIF', 'Burundian Franc', 'FBu', decimalDigits: 0),` |
| 207 | `lib/shared/currency/model/currency_model.dart:81` | `BMD` | `Currency('BMD', 'Bermudian Dollar', r'BD$'),` |
| 208 | `lib/shared/currency/model/currency_model.dart:82` | `BND` | `Currency('BND', 'Brunei Dollar', r'B$'),` |
| 209 | `lib/shared/currency/model/currency_model.dart:83` | `BOB` | `Currency('BOB', 'Bolivian Boliviano', 'Bs.'),` |
| 210 | `lib/shared/currency/model/currency_model.dart:84` | `BRL` | `Currency('BRL', 'Brazilian Real', r'R$'),` |
| 211 | `lib/shared/currency/model/currency_model.dart:85` | `BSD` | `Currency('BSD', 'Bahamian Dollar', r'B$'),` |
| 212 | `lib/shared/currency/model/currency_model.dart:86` | `BTN` | `Currency('BTN', 'Bhutanese Ngultrum', 'Nu.'),` |
| 213 | `lib/shared/currency/model/currency_model.dart:87` | `BWP` | `Currency('BWP', 'Botswana Pula', 'P'),` |
| 214 | `lib/shared/currency/model/currency_model.dart:88` | `BYN` | `Currency('BYN', 'Belarusian Ruble', 'Br'),` |
| 215 | `lib/shared/currency/model/currency_model.dart:89` | `BZD` | `Currency('BZD', 'Belize Dollar', r'BZ$'),` |
| 216 | `lib/shared/currency/model/currency_model.dart:90` | `CAD` | `Currency('CAD', 'Canadian Dollar', r'C$'),` |
| 217 | `lib/shared/currency/model/currency_model.dart:91` | `CDF` | `Currency('CDF', 'Congolese Franc', 'FC'),` |
| 218 | `lib/shared/currency/model/currency_model.dart:92` | `CHF` | `Currency('CHF', 'Swiss Franc', 'CHF'),` |
| 219 | `lib/shared/currency/model/currency_model.dart:93` | `CLP` | `Currency('CLP', 'Chilean Peso', r'CL$', decimalDigits: 0),` |
| 220 | `lib/shared/currency/model/currency_model.dart:94` | `CNY` | `Currency('CNY', 'Chinese Yuan', 'CN¥'),` |
| 221 | `lib/shared/currency/model/currency_model.dart:95` | `COP` | `Currency('COP', 'Colombian Peso', r'CO$'),` |
| 222 | `lib/shared/currency/model/currency_model.dart:96` | `CRC` | `Currency('CRC', 'Costa Rican Colón', '₡'),` |
| 223 | `lib/shared/currency/model/currency_model.dart:97` | `CUP` | `Currency('CUP', 'Cuban Peso', r'CU$'),` |
| 224 | `lib/shared/currency/model/currency_model.dart:98` | `CVE` | `Currency('CVE', 'Cape Verdean Escudo', 'CVE'),` |
| 225 | `lib/shared/currency/model/currency_model.dart:99` | `CZK` | `Currency('CZK', 'Czech Koruna', 'Kč'),` |
| 226 | `lib/shared/currency/model/currency_model.dart:100` | `DJF` | `Currency('DJF', 'Djiboutian Franc', 'Fdj', decimalDigits: 0),` |
| 227 | `lib/shared/currency/model/currency_model.dart:101` | `DKK` | `Currency('DKK', 'Danish Krone', 'kr'),` |
| 228 | `lib/shared/currency/model/currency_model.dart:102` | `DOP` | `Currency('DOP', 'Dominican Peso', r'RD$'),` |
| 229 | `lib/shared/currency/model/currency_model.dart:103` | `DZD` | `Currency('DZD', 'Algerian Dinar', 'DA'),` |
| 230 | `lib/shared/currency/model/currency_model.dart:104` | `EGP` | `Currency('EGP', 'Egyptian Pound', 'E£'),` |
| 231 | `lib/shared/currency/model/currency_model.dart:105` | `ERN` | `Currency('ERN', 'Eritrean Nakfa', 'Nfk'),` |
| 232 | `lib/shared/currency/model/currency_model.dart:106` | `ETB` | `Currency('ETB', 'Ethiopian Birr', 'ETB'),` |
| 233 | `lib/shared/currency/model/currency_model.dart:107` | `EUR` | `Currency('EUR', 'Euro', '€'),` |
| 234 | `lib/shared/currency/model/currency_model.dart:108` | `FJD` | `Currency('FJD', 'Fijian Dollar', r'FJ$'),` |
| 235 | `lib/shared/currency/model/currency_model.dart:109` | `FKP` | `Currency('FKP', 'Falkland Islands Pound', 'FK£'),` |
| 236 | `lib/shared/currency/model/currency_model.dart:110` | `GBP` | `Currency('GBP', 'British Pound', '£'),` |
| 237 | `lib/shared/currency/model/currency_model.dart:111` | `GEL` | `Currency('GEL', 'Georgian Lari', '₾'),` |
| 238 | `lib/shared/currency/model/currency_model.dart:112` | `GHS` | `Currency('GHS', 'Ghanaian Cedi', 'GH₵'),` |
| 239 | `lib/shared/currency/model/currency_model.dart:113` | `GIP` | `Currency('GIP', 'Gibraltar Pound', 'GI£'),` |
| 240 | `lib/shared/currency/model/currency_model.dart:114` | `GMD` | `Currency('GMD', 'Gambian Dalasi', 'D'),` |
| 241 | `lib/shared/currency/model/currency_model.dart:115` | `GNF` | `Currency('GNF', 'Guinean Franc', 'FG', decimalDigits: 0),` |
| 242 | `lib/shared/currency/model/currency_model.dart:116` | `GTQ` | `Currency('GTQ', 'Guatemalan Quetzal', 'Q'),` |
| 243 | `lib/shared/currency/model/currency_model.dart:117` | `GYD` | `Currency('GYD', 'Guyanese Dollar', r'G$'),` |
| 244 | `lib/shared/currency/model/currency_model.dart:118` | `HKD` | `Currency('HKD', 'Hong Kong Dollar', r'HK$'),` |
| 245 | `lib/shared/currency/model/currency_model.dart:119` | `HNL` | `Currency('HNL', 'Honduran Lempira', 'HNL'),` |
| 246 | `lib/shared/currency/model/currency_model.dart:120` | `HTG` | `Currency('HTG', 'Haitian Gourde', 'HTG'),` |
| 247 | `lib/shared/currency/model/currency_model.dart:121` | `HUF` | `Currency('HUF', 'Hungarian Forint', 'Ft'),` |
| 248 | `lib/shared/currency/model/currency_model.dart:122` | `IDR` | `Currency('IDR', 'Indonesian Rupiah', 'Rp', decimalDigits: 0),` |
| 249 | `lib/shared/currency/model/currency_model.dart:123` | `ILS` | `Currency('ILS', 'Israeli New Shekel', '₪'),` |
| 250 | `lib/shared/currency/model/currency_model.dart:124` | `INR` | `Currency('INR', 'Indian Rupee', '₹', locale: 'en_IN'),` |
| 251 | `lib/shared/currency/model/currency_model.dart:125` | `IQD` | `Currency('IQD', 'Iraqi Dinar', 'IQD', decimalDigits: 3),` |
| 252 | `lib/shared/currency/model/currency_model.dart:126` | `IRR` | `Currency('IRR', 'Iranian Rial', 'IRR', decimalDigits: 0),` |
| 253 | `lib/shared/currency/model/currency_model.dart:127` | `ISK` | `Currency('ISK', 'Icelandic Króna', 'ISK', decimalDigits: 0),` |
| 254 | `lib/shared/currency/model/currency_model.dart:128` | `JMD` | `Currency('JMD', 'Jamaican Dollar', r'J$'),` |
| 255 | `lib/shared/currency/model/currency_model.dart:129` | `JOD` | `Currency('JOD', 'Jordanian Dinar', 'JOD', decimalDigits: 3),` |
| 256 | `lib/shared/currency/model/currency_model.dart:130` | `JPY` | `Currency('JPY', 'Japanese Yen', '¥', decimalDigits: 0),` |
| 257 | `lib/shared/currency/model/currency_model.dart:131` | `KES` | `Currency('KES', 'Kenyan Shilling', 'KSh'),` |
| 258 | `lib/shared/currency/model/currency_model.dart:132` | `KGS` | `Currency('KGS', 'Kyrgyzstani Som', 'KGS'),` |
| 259 | `lib/shared/currency/model/currency_model.dart:133` | `KHR` | `Currency('KHR', 'Cambodian Riel', '៛'),` |
| 260 | `lib/shared/currency/model/currency_model.dart:134` | `KMF` | `Currency('KMF', 'Comorian Franc', 'CF', decimalDigits: 0),` |
| 261 | `lib/shared/currency/model/currency_model.dart:135` | `KPW` | `Currency('KPW', 'North Korean Won', 'KPW'),` |
| 262 | `lib/shared/currency/model/currency_model.dart:136` | `KRW` | `Currency('KRW', 'South Korean Won', '₩', decimalDigits: 0),` |
| 263 | `lib/shared/currency/model/currency_model.dart:137` | `KWD` | `Currency('KWD', 'Kuwaiti Dinar', 'KWD', decimalDigits: 3),` |
| 264 | `lib/shared/currency/model/currency_model.dart:138` | `KYD` | `Currency('KYD', 'Cayman Islands Dollar', r'CI$'),` |
| 265 | `lib/shared/currency/model/currency_model.dart:139` | `KZT` | `Currency('KZT', 'Kazakhstani Tenge', '₸'),` |
| 266 | `lib/shared/currency/model/currency_model.dart:140` | `LAK` | `Currency('LAK', 'Lao Kip', '₭'),` |
| 267 | `lib/shared/currency/model/currency_model.dart:141` | `LBP` | `Currency('LBP', 'Lebanese Pound', 'LBP'),` |
| 268 | `lib/shared/currency/model/currency_model.dart:142` | `LKR` | `Currency('LKR', 'Sri Lankan Rupee', 'Rs', locale: 'en_IN'),` |
| 269 | `lib/shared/currency/model/currency_model.dart:143` | `LRD` | `Currency('LRD', 'Liberian Dollar', r'L$'),` |
| 270 | `lib/shared/currency/model/currency_model.dart:144` | `LSL` | `Currency('LSL', 'Lesotho Loti', 'LSL'),` |
| 271 | `lib/shared/currency/model/currency_model.dart:145` | `LYD` | `Currency('LYD', 'Libyan Dinar', 'LYD', decimalDigits: 3),` |
| 272 | `lib/shared/currency/model/currency_model.dart:146` | `MAD` | `Currency('MAD', 'Moroccan Dirham', 'MAD'),` |
| 273 | `lib/shared/currency/model/currency_model.dart:147` | `MDL` | `Currency('MDL', 'Moldovan Leu', 'MDL'),` |
| 274 | `lib/shared/currency/model/currency_model.dart:148` | `MGA` | `Currency('MGA', 'Malagasy Ariary', 'Ar'),` |
| 275 | `lib/shared/currency/model/currency_model.dart:149` | `MKD` | `Currency('MKD', 'Macedonian Denar', 'ден'),` |
| 276 | `lib/shared/currency/model/currency_model.dart:150` | `MMK` | `Currency('MMK', 'Myanmar Kyat', 'K'),` |
| 277 | `lib/shared/currency/model/currency_model.dart:151` | `MNT` | `Currency('MNT', 'Mongolian Tögrög', '₮'),` |
| 278 | `lib/shared/currency/model/currency_model.dart:152` | `MOP` | `Currency('MOP', 'Macanese Pataca', r'MOP$'),` |
| 279 | `lib/shared/currency/model/currency_model.dart:153` | `MRU` | `Currency('MRU', 'Mauritanian Ouguiya', 'UM'),` |
| 280 | `lib/shared/currency/model/currency_model.dart:154` | `MUR` | `Currency('MUR', 'Mauritian Rupee', 'MUR'),` |
| 281 | `lib/shared/currency/model/currency_model.dart:155` | `MVR` | `Currency('MVR', 'Maldivian Rufiyaa', 'MVR'),` |
| 282 | `lib/shared/currency/model/currency_model.dart:156` | `MWK` | `Currency('MWK', 'Malawian Kwacha', 'MK'),` |
| 283 | `lib/shared/currency/model/currency_model.dart:157` | `MXN` | `Currency('MXN', 'Mexican Peso', r'MX$'),` |
| 284 | `lib/shared/currency/model/currency_model.dart:158` | `MYR` | `Currency('MYR', 'Malaysian Ringgit', 'RM'),` |
| 285 | `lib/shared/currency/model/currency_model.dart:159` | `MZN` | `Currency('MZN', 'Mozambican Metical', 'MT'),` |
| 286 | `lib/shared/currency/model/currency_model.dart:160` | `NAD` | `Currency('NAD', 'Namibian Dollar', r'N$'),` |
| 287 | `lib/shared/currency/model/currency_model.dart:161` | `NGN` | `Currency('NGN', 'Nigerian Naira', '₦'),` |
| 288 | `lib/shared/currency/model/currency_model.dart:162` | `NIO` | `Currency('NIO', 'Nicaraguan Córdoba', 'NIO'),` |
| 289 | `lib/shared/currency/model/currency_model.dart:163` | `NOK` | `Currency('NOK', 'Norwegian Krone', 'kr'),` |
| 290 | `lib/shared/currency/model/currency_model.dart:164` | `NPR` | `Currency('NPR', 'Nepalese Rupee', 'NPR', locale: 'en_IN'),` |
| 291 | `lib/shared/currency/model/currency_model.dart:165` | `NZD` | `Currency('NZD', 'New Zealand Dollar', r'NZ$'),` |
| 292 | `lib/shared/currency/model/currency_model.dart:166` | `OMR` | `Currency('OMR', 'Omani Rial', 'OMR', decimalDigits: 3),` |
| 293 | `lib/shared/currency/model/currency_model.dart:167` | `PAB` | `Currency('PAB', 'Panamanian Balboa', r'B/.'),` |
| 294 | `lib/shared/currency/model/currency_model.dart:168` | `PEN` | `Currency('PEN', 'Peruvian Sol', r'S/'),` |
| 295 | `lib/shared/currency/model/currency_model.dart:169` | `PGK` | `Currency('PGK', 'Papua New Guinean Kina', 'PGK'),` |
| 296 | `lib/shared/currency/model/currency_model.dart:170` | `PHP` | `Currency('PHP', 'Philippine Peso', '₱'),` |
| 297 | `lib/shared/currency/model/currency_model.dart:171` | `PKR` | `Currency('PKR', 'Pakistani Rupee', 'Rs', locale: 'en_IN'),` |
| 298 | `lib/shared/currency/model/currency_model.dart:172` | `PLN` | `Currency('PLN', 'Polish Złoty', 'zł'),` |
| 299 | `lib/shared/currency/model/currency_model.dart:173` | `PYG` | `Currency('PYG', 'Paraguayan Guaraní', '₲', decimalDigits: 0),` |
| 300 | `lib/shared/currency/model/currency_model.dart:174` | `QAR` | `Currency('QAR', 'Qatari Riyal', 'QAR'),` |
| 301 | `lib/shared/currency/model/currency_model.dart:175` | `RON` | `Currency('RON', 'Romanian Leu', 'lei'),` |
| 302 | `lib/shared/currency/model/currency_model.dart:176` | `RSD` | `Currency('RSD', 'Serbian Dinar', 'RSD'),` |
| 303 | `lib/shared/currency/model/currency_model.dart:177` | `RUB` | `Currency('RUB', 'Russian Ruble', '₽'),` |
| 304 | `lib/shared/currency/model/currency_model.dart:178` | `RWF` | `Currency('RWF', 'Rwandan Franc', 'RF', decimalDigits: 0),` |
| 305 | `lib/shared/currency/model/currency_model.dart:179` | `SAR` | `Currency('SAR', 'Saudi Riyal', 'SAR'),` |
| 306 | `lib/shared/currency/model/currency_model.dart:180` | `SBD` | `Currency('SBD', 'Solomon Islands Dollar', r'SI$'),` |
| 307 | `lib/shared/currency/model/currency_model.dart:181` | `SCR` | `Currency('SCR', 'Seychellois Rupee', 'SCR'),` |
| 308 | `lib/shared/currency/model/currency_model.dart:182` | `SDG` | `Currency('SDG', 'Sudanese Pound', 'SDG'),` |
| 309 | `lib/shared/currency/model/currency_model.dart:183` | `SEK` | `Currency('SEK', 'Swedish Krona', 'kr'),` |
| 310 | `lib/shared/currency/model/currency_model.dart:184` | `SGD` | `Currency('SGD', 'Singapore Dollar', r'S$'),` |
| 311 | `lib/shared/currency/model/currency_model.dart:185` | `SHP` | `Currency('SHP', 'Saint Helena Pound', 'SH£'),` |
| 312 | `lib/shared/currency/model/currency_model.dart:186` | `SLE` | `Currency('SLE', 'Sierra Leonean Leone', 'Le'),` |
| 313 | `lib/shared/currency/model/currency_model.dart:187` | `SOS` | `Currency('SOS', 'Somali Shilling', 'Sh'),` |
| 314 | `lib/shared/currency/model/currency_model.dart:188` | `SRD` | `Currency('SRD', 'Surinamese Dollar', r'Sr$'),` |
| 315 | `lib/shared/currency/model/currency_model.dart:189` | `SSP` | `Currency('SSP', 'South Sudanese Pound', 'SSP'),` |
| 316 | `lib/shared/currency/model/currency_model.dart:190` | `STN` | `Currency('STN', 'São Tomé and Príncipe Dobra', 'Db'),` |
| 317 | `lib/shared/currency/model/currency_model.dart:191` | `SYP` | `Currency('SYP', 'Syrian Pound', 'SYP'),` |
| 318 | `lib/shared/currency/model/currency_model.dart:192` | `SZL` | `Currency('SZL', 'Eswatini Lilangeni', 'E'),` |
| 319 | `lib/shared/currency/model/currency_model.dart:193` | `THB` | `Currency('THB', 'Thai Baht', '฿'),` |
| 320 | `lib/shared/currency/model/currency_model.dart:194` | `TJS` | `Currency('TJS', 'Tajikistani Somoni', 'TJS'),` |
| 321 | `lib/shared/currency/model/currency_model.dart:195` | `TMT` | `Currency('TMT', 'Turkmenistani Manat', 'TMT'),` |
| 322 | `lib/shared/currency/model/currency_model.dart:196` | `TND` | `Currency('TND', 'Tunisian Dinar', 'TND', decimalDigits: 3),` |
| 323 | `lib/shared/currency/model/currency_model.dart:197` | `TOP` | `Currency('TOP', 'Tongan Paʻanga', r'T$'),` |
| 324 | `lib/shared/currency/model/currency_model.dart:198` | `TRY` | `Currency('TRY', 'Turkish Lira', '₺'),` |
| 325 | `lib/shared/currency/model/currency_model.dart:199` | `TTD` | `Currency('TTD', 'Trinidad and Tobago Dollar', r'TT$'),` |
| 326 | `lib/shared/currency/model/currency_model.dart:200` | `TWD` | `Currency('TWD', 'New Taiwan Dollar', r'NT$'),` |
| 327 | `lib/shared/currency/model/currency_model.dart:201` | `TZS` | `Currency('TZS', 'Tanzanian Shilling', 'TSh'),` |
| 328 | `lib/shared/currency/model/currency_model.dart:202` | `UAH` | `Currency('UAH', 'Ukrainian Hryvnia', '₴'),` |
| 329 | `lib/shared/currency/model/currency_model.dart:203` | `UGX` | `Currency('UGX', 'Ugandan Shilling', 'USh', decimalDigits: 0),` |
| 330 | `lib/shared/currency/model/currency_model.dart:205` | `UYU` | `Currency('UYU', 'Uruguayan Peso', r'UY$'),` |
| 331 | `lib/shared/currency/model/currency_model.dart:206` | `UZS` | `Currency('UZS', 'Uzbekistani Som', 'UZS'),` |
| 332 | `lib/shared/currency/model/currency_model.dart:207` | `VES` | `Currency('VES', 'Venezuelan Bolívar', 'VES'),` |
| 333 | `lib/shared/currency/model/currency_model.dart:208` | `VND` | `Currency('VND', 'Vietnamese Dong', '₫', decimalDigits: 0),` |
| 334 | `lib/shared/currency/model/currency_model.dart:209` | `VUV` | `Currency('VUV', 'Vanuatu Vatu', 'VT', decimalDigits: 0),` |
| 335 | `lib/shared/currency/model/currency_model.dart:210` | `WST` | `Currency('WST', 'Samoan Tala', r'WS$'),` |
| 336 | `lib/shared/currency/model/currency_model.dart:211` | `XAF` | `Currency('XAF', 'Central African CFA Franc', 'FCFA', decimalDigits: 0),` |
| 337 | `lib/shared/currency/model/currency_model.dart:212` | `XCD` | `Currency('XCD', 'East Caribbean Dollar', r'EC$'),` |
| 338 | `lib/shared/currency/model/currency_model.dart:213` | `XOF` | `Currency('XOF', 'West African CFA Franc', 'CFA', decimalDigits: 0),` |
| 339 | `lib/shared/currency/model/currency_model.dart:214` | `XPF` | `Currency('XPF', 'CFP Franc', 'CFP', decimalDigits: 0),` |
| 340 | `lib/shared/currency/model/currency_model.dart:215` | `YER` | `Currency('YER', 'Yemeni Rial', 'YER'),` |
| 341 | `lib/shared/currency/model/currency_model.dart:216` | `ZAR` | `Currency('ZAR', 'South African Rand', 'R'),` |
| 342 | `lib/shared/currency/model/currency_model.dart:217` | `ZMW` | `Currency('ZMW', 'Zambian Kwacha', 'ZK'),` |
| 343 | `lib/shared/currency/model/currency_model.dart:218` | `ZWG` | `Currency('ZWG', 'Zimbabwe Gold', 'ZiG'),` |
| 344 | `lib/shared/currency/model/currency_model.dart:222` | `USD` | `static const popularCodes = ['USD', 'EUR', 'GBP', 'INR', 'JPY', 'AUD', 'CAD'];` |
| 345 | `lib/shared/currency/utils/currency_amount.dart:62` | `${negative ?` | `return '${negative ? '-' : ''}$whole';` |
| 346 | `lib/shared/currency/utils/currency_amount.dart:68` | `${negative ?` | `return '${negative ? '-' : ''}$whole.$fraction';` |

### I.4 AppStrings usage by file (35 files)

| # | File | AppStrings references |
|---|---|---|
| 1 | `lib/features/transfers/presentation/pages/transfer_form_page.dart` | 74 |
| 2 | `lib/features/transactions/presentation/pages/transaction_form_page.dart` | 47 |
| 3 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 42 |
| 4 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 38 |
| 5 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart` | 31 |
| 6 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart` | 28 |
| 7 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart` | 20 |
| 8 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart` | 17 |
| 9 | `lib/features/overview/presentation/pages/overview_page.dart` | 13 |
| 10 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart` | 13 |
| 11 | `lib/shared/currency/widgets/currency_picker_dialog.dart` | 13 |
| 12 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart` | 12 |
| 13 | `lib/features/wallets/presentation/pages/wallets_page.dart` | 11 |
| 14 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart` | 10 |
| 15 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart` | 10 |
| 16 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart` | 9 |
| 17 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart` | 9 |
| 18 | `lib/core/constants/app_strings.dart` | 7 |
| 19 | `lib/features/onboarding/presentation/pages/onboarding_page.dart` | 6 |
| 20 | `lib/features/settings/presentation/pages/settings_page.dart` | 6 |
| 21 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 4 |
| 22 | `lib/features/shell/presentation/pages/main_screen.dart` | 4 |
| 23 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart` | 4 |
| 24 | `lib/features/transactions/presentation/pages/transactions_page.dart` | 4 |
| 25 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart` | 3 |
| 26 | `lib/features/wallets/presentation/widgets/credit_utilization.dart` | 3 |
| 27 | `lib/core/widgets/app_dialog.dart` | 2 |
| 28 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart` | 2 |
| 29 | `lib/app/app.dart` | 1 |
| 30 | `lib/core/widgets/app_state_view.dart` | 1 |
| 31 | `lib/core/widgets/placeholder_page.dart` | 1 |
| 32 | `lib/features/calculators/presentation/pages/calculators_page.dart` | 1 |
| 33 | `lib/features/insights/presentation/pages/insights_page.dart` | 1 |
| 34 | `lib/features/notifications/presentation/pages/notifications_page.dart` | 1 |
| 35 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart` | 1 |


---

## Appendix J: Error Handling

### J.1 Error-leak candidates (29 hits: 27 real + 2 false positives)

| # | File:line | Current code | Classification |
|---|---|---|---|
| 1 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:33` | `emit(BudgetError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 2 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:57` | `emit(BudgetError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 3 | `lib/features/categories/presentation/cubit/category_cubit.dart:32` | `emit(CategoryError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 4 | `lib/features/categories/presentation/cubit/category_cubit.dart:59` | `emit(CategoryError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 5 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:20` | `emit(NotificationError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 6 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:40` | `emit(NotificationError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 7 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:22` | `emit(RecurringError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 8 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:46` | `emit(RecurringError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 9 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:57` | `emit(RecurringError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 10 | `lib/features/savings/presentation/cubit/savings_cubit.dart:31` | `emit(SavingsError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 11 | `lib/features/savings/presentation/cubit/savings_cubit.dart:59` | `emit(SavingsError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 12 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:21` | `emit(AppSettingsError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 13 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:39` | `emit(AppSettingsError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 14 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:103` | `emit(TransactionError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 15 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:115` | `if (!isClosed) emit(TransactionError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 16 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:90` | `_error = error.toString();` | Real leak: raw exception text to error state / snackbar |
| 17 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:110` | `if (mounted) setState(() => _generalError = error.toString());` | Real leak: raw exception text to error state / snackbar |
| 18 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:61` | `emit(TransferError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 19 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:73` | `if (!isClosed) emit(TransferError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 20 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:83` | `_error = error.toString();` | Real leak: raw exception text to error state / snackbar |
| 21 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:129` | `if (mounted) setState(() => _generalError = error.toString());` | Real leak: raw exception text to error state / snackbar |
| 22 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:56` | `if (!isClosed) emit(WalletError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 23 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:85` | `emit(WalletError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 24 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:170` | `if (!isClosed) emit(WalletError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 25 | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:116` | `emit(WalletDetailsError(error.toString()));` | Real leak: raw exception text to error state / snackbar |
| 26 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:111` | `if (mounted) setState(() => _generalError = error.toString());` | Real leak: raw exception text to error state / snackbar |
| 27 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:235` | `key: ValueKey('wallet-icon-${entry.key}'),` | False positive (interpolation/key, not error leak) |
| 28 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:42` | `return '$start${AppStrings.rangeSeparator}$end';` | False positive (interpolation/key, not error leak) |
| 29 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:113` | `AppSnackBar.show(context, error.toString(), isError: true);` | Real leak: raw exception text to error state / snackbar |

### J.2 Try/catch lines (67 lines = 35 try + 32 catch)

| # | File:line | Current code | Classification |
|---|---|---|---|
| 1 | `lib/core/database/app_database.dart:41` | `try {` | try block |
| 2 | `lib/core/database/app_database.dart:45` | `} catch (_) {` | Swallow: catch (_) |
| 3 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:16` | `try {` | try block |
| 4 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:32` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 5 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:52` | `try {` | try block |
| 6 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:56` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 7 | `lib/features/categories/presentation/cubit/category_cubit.dart:24` | `try {` | try block |
| 8 | `lib/features/categories/presentation/cubit/category_cubit.dart:31` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 9 | `lib/features/categories/presentation/cubit/category_cubit.dart:50` | `try {` | try block |
| 10 | `lib/features/categories/presentation/cubit/category_cubit.dart:58` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 11 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:16` | `try {` | try block |
| 12 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:19` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 13 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:35` | `try {` | try block |
| 14 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:39` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 15 | `lib/features/overview/presentation/pages/overview_page.dart:50` | `try {` | try block |
| 16 | `lib/features/overview/presentation/pages/overview_page.dart:52` | `} catch (_) {` | Swallow: catch (_) |
| 17 | `lib/features/overview/presentation/pages/overview_page.dart:74` | `try {` | try block |
| 18 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:18` | `try {` | try block |
| 19 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:21` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 20 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:38` | `try {` | try block |
| 21 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:45` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 22 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:52` | `try {` | try block |
| 23 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:56` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 24 | `lib/features/savings/presentation/cubit/savings_cubit.dart:16` | `try {` | try block |
| 25 | `lib/features/savings/presentation/cubit/savings_cubit.dart:30` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 26 | `lib/features/savings/presentation/cubit/savings_cubit.dart:54` | `try {` | try block |
| 27 | `lib/features/savings/presentation/cubit/savings_cubit.dart:58` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 28 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:13` | `try {` | try block |
| 29 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:20` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 30 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:34` | `try {` | try block |
| 31 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:38` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 32 | `lib/features/shell/presentation/pages/main_screen.dart:45` | `try {` | try block |
| 33 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:82` | `try {` | try block |
| 34 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:101` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 35 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:109` | `try {` | try block |
| 36 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:114` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 37 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:59` | `try {` | try block |
| 38 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:74` | `try {` | try block |
| 39 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:76` | `} catch (_) {` | Swallow: catch (_) |
| 40 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:86` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 41 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:99` | `try {` | try block |
| 42 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:109` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 43 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:52` | `try {` | try block |
| 44 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:59` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 45 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:67` | `try {` | try block |
| 46 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:72` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 47 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:57` | `try {` | try block |
| 48 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:79` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 49 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:118` | `try {` | try block |
| 50 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:128` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 51 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:46` | `try {` | try block |
| 52 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:55` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 53 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:64` | `try {` | try block |
| 54 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:83` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 55 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:164` | `try {` | try block |
| 56 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:169` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 57 | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:81` | `try {` | try block |
| 58 | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:114` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 59 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:102` | `try {` | try block |
| 60 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:110` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 61 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:125` | `try {` | try block |
| 62 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:128` | `} catch (_) {` | Swallow: catch (_) |
| 63 | `lib/features/wallets/presentation/utils/financial_refresh.dart:11` | `try {` | try block |
| 64 | `lib/features/wallets/presentation/utils/financial_refresh.dart:13` | `} catch (_) {` | Swallow: catch (_) |
| 65 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:109` | `try {` | try block |
| 66 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:111` | `} catch (error) {` | Leak: catch (error) then error.toString() |
| 67 | `lib/shared/currency/widgets/currency_picker_dialog.dart:125` | `try {` | try block |


---

## Appendix K: Architecture, Dependencies, and Declarations

### K.1 Cross-feature import candidates (60 hits = 47 cross-feature + 13 same-feature)

| # | File:line | Current code | Classification |
|---|---|---|---|
| 1 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:12` | `import 'package:avenlo/features/onboarding/cubit/onboarding_cubit.dart';` | LOCAL (same feature) |
| 2 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:13` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_panel.dart';` | LOCAL (same feature) |
| 3 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:14` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';` | LOCAL (same feature) |
| 4 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:11` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';` | LOCAL (same feature) |
| 5 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:12` | `import 'package:avenlo/features/onboarding/presentation/widgets/page_dots.dart';` | LOCAL (same feature) |
| 6 | `lib/features/overview/presentation/pages/overview_page.dart:15` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 7 | `lib/features/overview/presentation/pages/overview_page.dart:16` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` | CROSS (feature -> feature) |
| 8 | `lib/features/overview/presentation/pages/overview_page.dart:17` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';` | CROSS (feature -> feature) |
| 9 | `lib/features/recurring/data/repositories/recurring_repository.dart:3` | `import 'package:avenlo/features/transactions/data/models/transaction_model.dart';` | CROSS (feature -> feature) |
| 10 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:3` | `import 'package:avenlo/features/transactions/data/models/transaction_model.dart';` | CROSS (feature -> feature) |
| 11 | `lib/features/settings/presentation/pages/settings_page.dart:9` | `import 'package:avenlo/features/settings/presentation/widgets/settings_group.dart';` | LOCAL (same feature) |
| 12 | `lib/features/settings/presentation/pages/settings_page.dart:10` | `import 'package:avenlo/features/settings/presentation/widgets/settings_section.dart';` | LOCAL (same feature) |
| 13 | `lib/features/settings/presentation/pages/settings_page.dart:11` | `import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';` | LOCAL (same feature) |
| 14 | `lib/features/settings/presentation/pages/settings_page.dart:12` | `import 'package:avenlo/features/settings/presentation/widgets/theme_selector.dart';` | LOCAL (same feature) |
| 15 | `lib/features/settings/presentation/widgets/settings_group.dart:6` | `import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';` | LOCAL (same feature) |
| 16 | `lib/features/shell/presentation/pages/main_screen.dart:7` | `import 'package:avenlo/features/insights/presentation/pages/insights_page.dart';` | CROSS (feature -> feature) |
| 17 | `lib/features/shell/presentation/pages/main_screen.dart:8` | `import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';` | CROSS (feature -> feature) |
| 18 | `lib/features/shell/presentation/pages/main_screen.dart:9` | `import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';` | CROSS (feature -> feature) |
| 19 | `lib/features/shell/presentation/pages/main_screen.dart:10` | `import 'package:avenlo/features/wallets/presentation/pages/wallets_page.dart';` | CROSS (feature -> feature) |
| 20 | `lib/features/shell/presentation/pages/main_screen.dart:11` | `import 'package:avenlo/features/shell/presentation/widgets/app_bottom_nav.dart';` | LOCAL (same feature) |
| 21 | `lib/features/splash/presentation/pages/splash_page.dart:10` | `import 'package:avenlo/features/splash/presentation/cubit/splash_cubit.dart';` | LOCAL (same feature) |
| 22 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:18` | `import 'package:avenlo/features/categories/data/models/category_model.dart';` | CROSS (feature -> feature) |
| 23 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:19` | `import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';` | CROSS (feature -> feature) |
| 24 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:20` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` | CROSS (feature -> feature) |
| 25 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 26 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:22` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` | CROSS (feature -> feature) |
| 27 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:23` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` | CROSS (feature -> feature) |
| 28 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:21` | `import 'package:avenlo/features/categories/data/models/category_model.dart';` | CROSS (feature -> feature) |
| 29 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:22` | `import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';` | CROSS (feature -> feature) |
| 30 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:23` | `import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';` | CROSS (feature -> feature) |
| 31 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:24` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` | CROSS (feature -> feature) |
| 32 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:25` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 33 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:26` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` | CROSS (feature -> feature) |
| 34 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:27` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` | CROSS (feature -> feature) |
| 35 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:28` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';` | CROSS (feature -> feature) |
| 36 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:29` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` | CROSS (feature -> feature) |
| 37 | `lib/features/transactions/presentation/pages/transactions_page.dart:13` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';` | CROSS (feature -> feature) |
| 38 | `lib/features/transactions/presentation/pages/transactions_page.dart:14` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';` | CROSS (feature -> feature) |
| 39 | `lib/features/transactions/presentation/pages/transactions_page.dart:15` | `import 'package:avenlo/features/wallets/data/models/wallet_activity.dart';` | CROSS (feature -> feature) |
| 40 | `lib/features/transactions/presentation/pages/transactions_page.dart:16` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` | CROSS (feature -> feature) |
| 41 | `lib/features/transactions/presentation/pages/transactions_page.dart:17` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 42 | `lib/features/transactions/presentation/pages/transactions_page.dart:18` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` | CROSS (feature -> feature) |
| 43 | `lib/features/transactions/presentation/pages/transactions_page.dart:19` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` | CROSS (feature -> feature) |
| 44 | `lib/features/transactions/presentation/pages/transactions_page.dart:20` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_filters.dart';` | CROSS (feature -> feature) |
| 45 | `lib/features/transactions/presentation/pages/transactions_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_list.dart';` | CROSS (feature -> feature) |
| 46 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:18` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` | CROSS (feature -> feature) |
| 47 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:19` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 48 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:20` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` | CROSS (feature -> feature) |
| 49 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` | CROSS (feature -> feature) |
| 50 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:20` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` | CROSS (feature -> feature) |
| 51 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | CROSS (feature -> feature) |
| 52 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:22` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` | CROSS (feature -> feature) |
| 53 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:23` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` | CROSS (feature -> feature) |
| 54 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:24` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';` | CROSS (feature -> feature) |
| 55 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:25` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` | CROSS (feature -> feature) |
| 56 | `lib/features/wallets/presentation/utils/financial_refresh.dart:4` | `import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';` | CROSS (feature -> feature) |
| 57 | `lib/features/wallets/presentation/utils/financial_refresh.dart:5` | `import 'package:avenlo/features/transactions/presentation/cubit/transaction_state.dart';` | CROSS (feature -> feature) |
| 58 | `lib/features/wallets/presentation/utils/financial_refresh.dart:6` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';` | CROSS (feature -> feature) |
| 59 | `lib/features/wallets/presentation/utils/financial_refresh.dart:7` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';` | CROSS (feature -> feature) |
| 60 | `lib/features/wallets/presentation/utils/financial_refresh.dart:8` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` | LOCAL (same feature) |

### K.2 Presentation layer imports (59 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:13` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_panel.dart';` |
| 2 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:14` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';` |
| 3 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:11` | `import 'package:avenlo/features/onboarding/presentation/widgets/onboarding_slide.dart';` |
| 4 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:12` | `import 'package:avenlo/features/onboarding/presentation/widgets/page_dots.dart';` |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart:15` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 6 | `lib/features/overview/presentation/pages/overview_page.dart:16` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` |
| 7 | `lib/features/overview/presentation/pages/overview_page.dart:17` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_summary_card.dart';` |
| 8 | `lib/features/recurring/data/repositories/recurring_repository.dart:3` | `import 'package:avenlo/features/transactions/data/models/transaction_model.dart';` |
| 9 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:3` | `import 'package:avenlo/features/transactions/data/models/transaction_model.dart';` |
| 10 | `lib/features/settings/presentation/pages/settings_page.dart:9` | `import 'package:avenlo/features/settings/presentation/widgets/settings_group.dart';` |
| 11 | `lib/features/settings/presentation/pages/settings_page.dart:10` | `import 'package:avenlo/features/settings/presentation/widgets/settings_section.dart';` |
| 12 | `lib/features/settings/presentation/pages/settings_page.dart:11` | `import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';` |
| 13 | `lib/features/settings/presentation/pages/settings_page.dart:12` | `import 'package:avenlo/features/settings/presentation/widgets/theme_selector.dart';` |
| 14 | `lib/features/settings/presentation/widgets/settings_group.dart:6` | `import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';` |
| 15 | `lib/features/shell/presentation/pages/main_screen.dart:7` | `import 'package:avenlo/features/insights/presentation/pages/insights_page.dart';` |
| 16 | `lib/features/shell/presentation/pages/main_screen.dart:8` | `import 'package:avenlo/features/overview/presentation/pages/overview_page.dart';` |
| 17 | `lib/features/shell/presentation/pages/main_screen.dart:9` | `import 'package:avenlo/features/transactions/presentation/pages/transactions_page.dart';` |
| 18 | `lib/features/shell/presentation/pages/main_screen.dart:10` | `import 'package:avenlo/features/wallets/presentation/pages/wallets_page.dart';` |
| 19 | `lib/features/shell/presentation/pages/main_screen.dart:11` | `import 'package:avenlo/features/shell/presentation/widgets/app_bottom_nav.dart';` |
| 20 | `lib/features/splash/presentation/pages/splash_page.dart:10` | `import 'package:avenlo/features/splash/presentation/cubit/splash_cubit.dart';` |
| 21 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:18` | `import 'package:avenlo/features/categories/data/models/category_model.dart';` |
| 22 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:19` | `import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';` |
| 23 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:20` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` |
| 24 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 25 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:22` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` |
| 26 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:23` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` |
| 27 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:21` | `import 'package:avenlo/features/categories/data/models/category_model.dart';` |
| 28 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:22` | `import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';` |
| 29 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:23` | `import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';` |
| 30 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:24` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` |
| 31 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:25` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 32 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:26` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` |
| 33 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:27` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` |
| 34 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:28` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';` |
| 35 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:29` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` |
| 36 | `lib/features/transactions/presentation/pages/transactions_page.dart:13` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';` |
| 37 | `lib/features/transactions/presentation/pages/transactions_page.dart:14` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';` |
| 38 | `lib/features/transactions/presentation/pages/transactions_page.dart:15` | `import 'package:avenlo/features/wallets/data/models/wallet_activity.dart';` |
| 39 | `lib/features/transactions/presentation/pages/transactions_page.dart:16` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` |
| 40 | `lib/features/transactions/presentation/pages/transactions_page.dart:17` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 41 | `lib/features/transactions/presentation/pages/transactions_page.dart:18` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` |
| 42 | `lib/features/transactions/presentation/pages/transactions_page.dart:19` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` |
| 43 | `lib/features/transactions/presentation/pages/transactions_page.dart:20` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_filters.dart';` |
| 44 | `lib/features/transactions/presentation/pages/transactions_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_activity_list.dart';` |
| 45 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:18` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` |
| 46 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:19` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 47 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:20` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` |
| 48 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` |
| 49 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:20` | `import 'package:avenlo/features/wallets/data/models/wallet_model.dart';` |
| 50 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:21` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |
| 51 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:22` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';` |
| 52 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:23` | `import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';` |
| 53 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:24` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';` |
| 54 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:25` | `import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';` |
| 55 | `lib/features/wallets/presentation/utils/financial_refresh.dart:4` | `import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';` |
| 56 | `lib/features/wallets/presentation/utils/financial_refresh.dart:5` | `import 'package:avenlo/features/transactions/presentation/cubit/transaction_state.dart';` |
| 57 | `lib/features/wallets/presentation/utils/financial_refresh.dart:6` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';` |
| 58 | `lib/features/wallets/presentation/utils/financial_refresh.dart:7` | `import 'package:avenlo/features/transfers/presentation/cubit/transfer_state.dart';` |
| 59 | `lib/features/wallets/presentation/utils/financial_refresh.dart:8` | `import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';` |

### K.3 Dynamic provider reads (context.read / watch / Provider.of) (94 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:60` | `context.read<OnboardingCubit>().complete();` |
| 2 | `lib/features/overview/presentation/pages/overview_page.dart:51` | `cubit = context.read<WalletCubit>();` |
| 3 | `lib/features/overview/presentation/pages/overview_page.dart:71` | `if (context.read<CurrencyCubit>().state != null) return;` |
| 4 | `lib/features/overview/presentation/pages/overview_page.dart:81` | `if (context.read<CurrencyCubit>().state == null) {` |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart:112` | `return BlocListener<CurrencyCubit, Currency?>(` |
| 6 | `lib/features/overview/presentation/pages/overview_page.dart:309` | `final selectedCurrency = context.watch<CurrencyCubit>().state;` |
| 7 | `lib/features/overview/presentation/pages/overview_page.dart:310` | `return BlocBuilder<WalletCubit, WalletState>(` |
| 8 | `lib/features/settings/presentation/pages/settings_page.dart:47` | `BlocBuilder<CurrencyCubit, Currency?>(` |
| 9 | `lib/features/settings/presentation/widgets/theme_selector.dart:26` | `return BlocBuilder<ThemeCubit, ThemeMode>(` |
| 10 | `lib/features/settings/presentation/widgets/theme_selector.dart:41` | `context.read<ThemeCubit>().setTheme(_options[i].$1);` |
| 11 | `lib/features/splash/presentation/pages/splash_page.dart:21` | `child: BlocListener<SplashCubit, SplashStatus>(` |
| 12 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:60` | `final transactionCubit = context.read<TransactionCubit>();` |
| 13 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:61` | `final walletCubit = context.read<WalletCubit>();` |
| 14 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:62` | `final categoryCubit = context.read<CategoryCubit>();` |
| 15 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:120` | `final cubit = context.read<TransactionCubit>();` |
| 16 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:91` | `final walletCubit = context.read<WalletCubit>();` |
| 17 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:100` | `final record = await context.read<TransactionCubit>().fetchById(` |
| 18 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:117` | `await context.read<CategoryCubit>().load(` |
| 19 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:185` | `final walletCubit = context.read<WalletCubit>();` |
| 20 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:201` | `final walletCubit = context.read<WalletCubit>();` |
| 21 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:237` | `final selectedWallet = _selectedWallet(context.read<WalletCubit>().state);` |
| 22 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:247` | `context.read<CategoryCubit>().load(` |
| 23 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:257` | `final walletCubit = context.read<WalletCubit>();` |
| 24 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:261` | `? (context.read<CurrencyCubit>().state ?? Currency.usd)` |
| 25 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:331` | `final cubit = context.read<TransactionCubit>();` |
| 26 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:444` | `: BlocBuilder<WalletCubit, WalletState>(` |
| 27 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:453` | `? (context.watch<CurrencyCubit>().state ?? Currency.usd)` |
| 28 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:630` | `BlocBuilder<CategoryCubit, CategoryState>(` |
| 29 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:658` | `if ((context.watch<CategoryCubit>().state` |
| 30 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:660` | `(context.watch<CategoryCubit>().state as CategoryLoaded)` |
| 31 | `lib/features/transactions/presentation/pages/transactions_page.dart:65` | `final walletCubit = context.read<WalletCubit>();` |
| 32 | `lib/features/transactions/presentation/pages/transactions_page.dart:66` | `final transactionCubit = context.read<TransactionCubit>();` |
| 33 | `lib/features/transactions/presentation/pages/transactions_page.dart:67` | `final transferCubit = context.read<TransferCubit>();` |
| 34 | `lib/features/transactions/presentation/pages/transactions_page.dart:211` | `body: BlocBuilder<WalletCubit, WalletState>(` |
| 35 | `lib/features/transactions/presentation/pages/transactions_page.dart:213` | `BlocBuilder<TransactionCubit, TransactionState>(` |
| 36 | `lib/features/transactions/presentation/pages/transactions_page.dart:215` | `BlocBuilder<TransferCubit, TransferState>(` |
| 37 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:58` | `final record = await context.read<TransferCubit>().fetchById(` |
| 38 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:69` | `final walletCubit = context.read<WalletCubit>();` |
| 39 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:113` | `final cubit = context.read<TransferCubit>();` |
| 40 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:110` | `final walletCubit = context.read<WalletCubit>();` |
| 41 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:119` | `final record = await context.read<TransferCubit>().fetchById(` |
| 42 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:171` | `final state = context.read<WalletCubit>().state;` |
| 43 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:254` | `final state = context.read<WalletCubit>().state;` |
| 44 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:324` | `final state = context.read<WalletCubit>().state;` |
| 45 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:395` | `final state = context.read<WalletCubit>().state;` |
| 46 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:421` | `final state = context.read<WalletCubit>().state;` |
| 47 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:463` | `final walletCubit = context.read<WalletCubit>();` |
| 48 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:464` | `final transferCubit = context.read<TransferCubit>();` |
| 49 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:848` | `final toIsCreditCard = context.select<WalletCubit, bool>((cubit) {` |
| 50 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:864` | `: BlocBuilder<WalletCubit, WalletState>(` |
| 51 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:41` | `WalletDetailsCubit(context.read<WalletRepository>())..load(walletId),` |
| 52 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:42` | `child: BlocListener<WalletCubit, WalletState>(` |
| 53 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:46` | `context.read<WalletDetailsCubit>().refresh();` |
| 54 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:60` | `await context.read<WalletDetailsCubit>().refresh();` |
| 55 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:62` | `final walletCubit = context.read<WalletCubit>();` |
| 56 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:89` | `await context.read<WalletDetailsCubit>().refresh();` |
| 57 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:100` | `await context.read<WalletDetailsCubit>().refresh();` |
| 58 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:110` | `await context.read<WalletDetailsCubit>().refresh();` |
| 59 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:146` | `await context.read<WalletDetailsCubit>().setDateRange(` |
| 60 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:169` | `body: BlocBuilder<WalletDetailsCubit, WalletDetailsState>(` |
| 61 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:202` | `onRetry: () => context.read<WalletDetailsCubit>().refresh(),` |
| 62 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:293` | `context.read<WalletDetailsCubit>().setFilter(filter),` |
| 63 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:296` | `context.read<WalletDetailsCubit>().clearDateRange(),` |
| 64 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:98` | `final cubit = context.read<WalletCubit>();` |
| 65 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:119` | `context.read<CurrencyCubit>().state ??` |
| 66 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:400` | `final cubit = context.read<WalletCubit>();` |
| 67 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:31` | `WalletDetailsCubit(context.read<WalletRepository>())..load(walletId),` |
| 68 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:32` | `child: BlocListener<WalletCubit, WalletState>(` |
| 69 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:36` | `context.read<WalletDetailsCubit>().refresh();` |
| 70 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:81` | `await context.read<WalletDetailsCubit>().setDateRange(` |
| 71 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:94` | `final detailsCubit = context.read<WalletDetailsCubit>();` |
| 72 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:95` | `final walletCubit = context.read<WalletCubit>();` |
| 73 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:109` | `title: BlocBuilder<WalletDetailsCubit, WalletDetailsState>(` |
| 74 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:119` | `body: BlocBuilder<WalletDetailsCubit, WalletDetailsState>(` |
| 75 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:148` | `onRefresh: () => context.read<WalletDetailsCubit>().refresh(),` |
| 76 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:164` | `context.read<WalletDetailsCubit>().setFilter(filter),` |
| 77 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:167` | `context.read<WalletDetailsCubit>().clearDateRange(),` |
| 78 | `lib/features/wallets/presentation/pages/wallets_page.dart:52` | `final cubit = context.read<WalletCubit>();` |
| 79 | `lib/features/wallets/presentation/pages/wallets_page.dart:76` | `final cubit = context.read<WalletCubit>();` |
| 80 | `lib/features/wallets/presentation/pages/wallets_page.dart:128` | `context.read<WalletCubit>().clearFilters();` |
| 81 | `lib/features/wallets/presentation/pages/wallets_page.dart:132` | `final cubit = context.read<WalletCubit>();` |
| 82 | `lib/features/wallets/presentation/pages/wallets_page.dart:163` | `body: BlocBuilder<WalletCubit, WalletState>(` |
| 83 | `lib/features/wallets/presentation/pages/wallets_page.dart:177` | `context.read<WalletCubit>().load(includeInactive: true),` |
| 84 | `lib/features/wallets/presentation/pages/wallets_page.dart:184` | `onRefresh: () => context.read<WalletCubit>().refresh(),` |
| 85 | `lib/features/wallets/presentation/pages/wallets_page.dart:193` | `final cubit = context.read<WalletCubit>();` |
| 86 | `lib/features/wallets/presentation/pages/wallets_page.dart:196` | `final selectedCurrency = context.watch<CurrencyCubit>().state;` |
| 87 | `lib/features/wallets/presentation/pages/wallets_page.dart:337` | `final selected = context.watch<CurrencyCubit>().state;` |
| 88 | `lib/features/wallets/presentation/pages/wallets_page.dart:338` | `return BlocBuilder<WalletCubit, WalletState>(` |
| 89 | `lib/features/wallets/presentation/utils/financial_refresh.dart:12` | `return context.read<T>();` |
| 90 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:39` | `final cubit = context.read<WalletCubit>();` |
| 91 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:80` | `final cubit = context.read<WalletCubit>();` |
| 92 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:107` | `final cubit = context.read<WalletCubit>();` |
| 93 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:49` | `await context.read<WalletCubit>().refresh();` |
| 94 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:246` | `child: BlocBuilder<WalletCubit, WalletState>(` |

### K.4 Declarations (classes, mixins, enums, typedefs, extensions) (233 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/app/app.dart:40` | `class AvenloApp` |
| 2 | `lib/app/router/app_router.dart:24` | `abstract class AppRouter` |
| 3 | `lib/app/router/app_routes.dart:1` | `abstract class AppRoutes` |
| 4 | `lib/app/router/app_transitions.dart:11` | `abstract class AppTransitions` |
| 5 | `lib/app/router/app_transitions.dart:46` | `class _PageTransition` |
| 6 | `lib/app/router/app_transitions.dart:63` | `class _PageTransitionState` |
| 7 | `lib/core/constants/app_assets.dart:1` | `abstract class AppAssets` |
| 8 | `lib/core/constants/app_dimensions.dart:8` | `abstract class AppDim` |
| 9 | `lib/core/constants/app_insets.dart:6` | `abstract class AppInsets` |
| 10 | `lib/core/constants/app_insets.dart:51` | `abstract class AppGap` |
| 11 | `lib/core/constants/app_motion.dart:7` | `abstract class AppMotion` |
| 12 | `lib/core/constants/app_strings.dart:1` | `abstract class AppStrings` |
| 13 | `lib/core/database/app_database.dart:15` | `class AppDatabase` |
| 14 | `lib/core/database/database_migrations.dart:7` | `class DatabaseMigrations` |
| 15 | `lib/core/finance/finance_math.dart:5` | `class FinanceMath` |
| 16 | `lib/core/theme/app_colors.dart:6` | `abstract class AppColors` |
| 17 | `lib/core/theme/app_palette.dart:8` | `class AppPalette` |
| 18 | `lib/core/theme/app_text_style.dart:10` | `abstract class AppTextStyle` |
| 19 | `lib/core/theme/app_theme.dart:7` | `abstract class AppTheme` |
| 20 | `lib/core/utils/app_date_formats.dart:7` | `class AppDateFormats` |
| 21 | `lib/core/utils/app_focus.dart:4` | `abstract class AppFocus` |
| 22 | `lib/core/utils/app_size.dart:8` | `abstract class AppSize` |
| 23 | `lib/core/utils/id_generator.dart:4` | `class IdGenerator` |
| 24 | `lib/core/utils/id_generator.dart:13` | `class AppClock` |
| 25 | `lib/core/widgets/app_button.dart:9` | `enum AppButtonType` |
| 26 | `lib/core/widgets/app_button.dart:16` | `enum AppButtonVariant` |
| 27 | `lib/core/widgets/app_button.dart:22` | `enum AppButtonSize` |
| 28 | `lib/core/widgets/app_button.dart:25` | `enum AppIconPosition` |
| 29 | `lib/core/widgets/app_button.dart:27` | `class AppButton` |
| 30 | `lib/core/widgets/app_card.dart:14` | `class AppCard` |
| 31 | `lib/core/widgets/app_dialog.dart:122` | `class AppDialog` |
| 32 | `lib/core/widgets/app_dropdown_field.dart:17` | `class AppDropdownField` |
| 33 | `lib/core/widgets/app_dropdown_field.dart:52` | `class _AppDropdownFieldState` |
| 34 | `lib/core/widgets/app_dropdown_field.dart:170` | `class _DropdownMenuOverlay` |
| 35 | `lib/core/widgets/app_dropdown_field.dart:242` | `class _DropdownMenuOption` |
| 36 | `lib/core/widgets/app_field_action_button.dart:11` | `class AppFieldActionButton` |
| 37 | `lib/core/widgets/app_field_error.dart:9` | `class AppFieldError` |
| 38 | `lib/core/widgets/app_field_error.dart:44` | `class AppFormError` |
| 39 | `lib/core/widgets/app_field_shell.dart:13` | `class AppFieldShell` |
| 40 | `lib/core/widgets/app_field_shell.dart:43` | `class _AppFieldShellState` |
| 41 | `lib/core/widgets/app_filter_pills.dart:10` | `class AppFilterOption` |
| 42 | `lib/core/widgets/app_filter_pills.dart:27` | `class AppFilterChipGroup` |
| 43 | `lib/core/widgets/app_filter_pills.dart:71` | `class _AppFilterChip` |
| 44 | `lib/core/widgets/app_icon_badge.dart:11` | `class AppIconBadge` |
| 45 | `lib/core/widgets/app_label_value_row.dart:12` | `class AppLabelValueRow` |
| 46 | `lib/core/widgets/app_overlay.dart:45` | `class _AppOverlayHost` |
| 47 | `lib/core/widgets/app_page_app_bar.dart:11` | `class AppPageAppBar` |
| 48 | `lib/core/widgets/app_section_label.dart:7` | `class AppSectionLabel` |
| 49 | `lib/core/widgets/app_select_field.dart:7` | `class AppSelectField` |
| 50 | `lib/core/widgets/app_snack_bar.dart:8` | `abstract class AppSnackBar` |
| 51 | `lib/core/widgets/app_state_view.dart:9` | `enum AppStateViewType` |
| 52 | `lib/core/widgets/app_state_view.dart:16` | `class AppStateView` |
| 53 | `lib/core/widgets/app_text_field.dart:14` | `class AppTextField` |
| 54 | `lib/core/widgets/placeholder_page.dart:10` | `class PlaceholderPage` |
| 55 | `lib/features/attachments/data/models/attachment_model.dart:6` | `class Attachment` |
| 56 | `lib/features/attachments/data/repositories/attachment_repository.dart:5` | `class AttachmentRepository` |
| 57 | `lib/features/audit/data/models/audit_log_model.dart:5` | `enum AuditAction` |
| 58 | `lib/features/audit/data/models/audit_log_model.dart:19` | `class AuditLog` |
| 59 | `lib/features/audit/data/repositories/audit_log_repository.dart:7` | `class AuditLogRepository` |
| 60 | `lib/features/backup/data/models/backup_history_model.dart:5` | `enum BackupType` |
| 61 | `lib/features/backup/data/models/backup_history_model.dart:16` | `enum BackupStatus` |
| 62 | `lib/features/backup/data/models/backup_history_model.dart:29` | `class BackupHistory` |
| 63 | `lib/features/backup/data/repositories/backup_repository.dart:5` | `class BackupRepository` |
| 64 | `lib/features/budgets/data/models/budget_model.dart:5` | `enum BudgetPeriodType` |
| 65 | `lib/features/budgets/data/models/budget_model.dart:19` | `class Budget` |
| 66 | `lib/features/budgets/data/models/budget_model.dart:78` | `class BudgetCategory` |
| 67 | `lib/features/budgets/data/models/budget_model.dart:112` | `class BudgetSpending` |
| 68 | `lib/features/budgets/data/repositories/budget_repository.dart:6` | `class BudgetRepository` |
| 69 | `lib/features/budgets/presentation/cubit/budget_cubit.dart:7` | `class BudgetCubit` |
| 70 | `lib/features/calculators/data/models/calculator_history_model.dart:7` | `enum CalculatorType` |
| 71 | `lib/features/calculators/data/models/calculator_history_model.dart:27` | `class CalculatorHistory` |
| 72 | `lib/features/calculators/data/repositories/calculator_history_repository.dart:5` | `class CalculatorHistoryRepository` |
| 73 | `lib/features/calculators/presentation/pages/calculators_page.dart:6` | `class CalculatorsPage` |
| 74 | `lib/features/categories/data/models/category_model.dart:5` | `enum CategoryType` |
| 75 | `lib/features/categories/data/models/category_model.dart:17` | `class Category` |
| 76 | `lib/features/categories/data/repositories/category_repository.dart:6` | `class CategoryRepository` |
| 77 | `lib/features/categories/presentation/cubit/category_cubit.dart:7` | `class CategoryCubit` |
| 78 | `lib/features/insights/presentation/pages/insights_page.dart:6` | `class InsightsPage` |
| 79 | `lib/features/notifications/data/models/notification_model.dart:5` | `enum NotificationType` |
| 80 | `lib/features/notifications/data/models/notification_model.dart:19` | `class AppNotification` |
| 81 | `lib/features/notifications/data/repositories/notification_repository.dart:5` | `class NotificationRepository` |
| 82 | `lib/features/notifications/presentation/cubit/notification_cubit.dart:7` | `class NotificationCubit` |
| 83 | `lib/features/notifications/presentation/pages/notifications_page.dart:6` | `class NotificationsPage` |
| 84 | `lib/features/onboarding/cubit/onboarding_cubit.dart:4` | `class OnboardingCubit` |
| 85 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:16` | `class OnboardingPage` |
| 86 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:23` | `class _OnboardingPageState` |
| 87 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:14` | `class OnboardingPanel` |
| 88 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:138` | `class _SlideTextSlot` |
| 89 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:9` | `class OnboardingItem` |
| 90 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:21` | `class OnboardingHero` |
| 91 | `lib/features/onboarding/presentation/widgets/page_dots.dart:7` | `class PageDots` |
| 92 | `lib/features/overview/presentation/pages/overview_page.dart:24` | `class OverviewPage` |
| 93 | `lib/features/overview/presentation/pages/overview_page.dart:34` | `class _OverviewPageState` |
| 94 | `lib/features/overview/presentation/pages/overview_page.dart:290` | `enum TransactionLaunchType` |
| 95 | `lib/features/overview/presentation/pages/overview_page.dart:292` | `class _OverviewWalletSection` |
| 96 | `lib/features/recurring/data/models/recurring_model.dart:5` | `enum RecurringFrequency` |
| 97 | `lib/features/recurring/data/models/recurring_model.dart:19` | `class RecurringTransaction` |
| 98 | `lib/features/recurring/data/models/recurring_model.dart:95` | `enum TransactionRecurringType` |
| 99 | `lib/features/recurring/data/repositories/recurring_repository.dart:8` | `class RecurringRepository` |
| 100 | `lib/features/recurring/domain/recurrence_calculator.dart:7` | `class RecurrenceCalculator` |
| 101 | `lib/features/recurring/presentation/cubit/recurring_cubit.dart:9` | `class RecurringCubit` |
| 102 | `lib/features/reports/data/models/saved_report_model.dart:7` | `enum ReportType` |
| 103 | `lib/features/reports/data/models/saved_report_model.dart:24` | `class SavedReport` |
| 104 | `lib/features/reports/data/repositories/saved_report_repository.dart:5` | `class SavedReportRepository` |
| 105 | `lib/features/savings/data/models/savings_model.dart:5` | `enum SavingsGoalStatus` |
| 106 | `lib/features/savings/data/models/savings_model.dart:18` | `enum SavingsContributionType` |
| 107 | `lib/features/savings/data/models/savings_model.dart:31` | `class SavingsGoal` |
| 108 | `lib/features/savings/data/models/savings_model.dart:86` | `class SavingsContribution` |
| 109 | `lib/features/savings/data/models/savings_model.dart:138` | `class SavingsGoalProgress` |
| 110 | `lib/features/savings/data/repositories/savings_repository.dart:6` | `class SavingsRepository` |
| 111 | `lib/features/savings/presentation/cubit/savings_cubit.dart:7` | `class SavingsCubit` |
| 112 | `lib/features/settings/data/models/app_setting_model.dart:6` | `class AppSetting` |
| 113 | `lib/features/settings/data/repositories/settings_repository.dart:8` | `class SettingsRepository` |
| 114 | `lib/features/settings/presentation/cubit/app_settings_cubit.dart:6` | `class AppSettingsCubit` |
| 115 | `lib/features/settings/presentation/pages/settings_page.dart:17` | `class SettingsPage` |
| 116 | `lib/features/settings/presentation/widgets/settings_group.dart:10` | `class SettingsGroup` |
| 117 | `lib/features/settings/presentation/widgets/settings_section.dart:9` | `class SettingsSection` |
| 118 | `lib/features/settings/presentation/widgets/settings_tile.dart:11` | `class SettingsTile` |
| 119 | `lib/features/settings/presentation/widgets/theme_selector.dart:15` | `class ThemeSelector` |
| 120 | `lib/features/settings/presentation/widgets/theme_selector.dart:53` | `class _ThemeCard` |
| 121 | `lib/features/settings/presentation/widgets/theme_selector.dart:125` | `class _Preview` |
| 122 | `lib/features/settings/presentation/widgets/theme_selector.dart:167` | `class _MiniScreen` |
| 123 | `lib/features/settings/presentation/widgets/theme_selector.dart:287` | `class _MiniTile` |
| 124 | `lib/features/shell/presentation/pages/main_screen.dart:15` | `class MainScreen` |
| 125 | `lib/features/shell/presentation/pages/main_screen.dart:22` | `class _MainScreenState` |
| 126 | `lib/features/shell/presentation/pages/main_screen.dart:168` | `class KeepAlivePage` |
| 127 | `lib/features/shell/presentation/pages/main_screen.dart:177` | `class _KeepAlivePageState` |
| 128 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:12` | `class AppBottomNavItem` |
| 129 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:30` | `abstract class AppNavItems` |
| 130 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:69` | `class AppBottomNav` |
| 131 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:169` | `class _NavItem` |
| 132 | `lib/features/splash/presentation/cubit/splash_cubit.dart:5` | `enum SplashStatus` |
| 133 | `lib/features/splash/presentation/cubit/splash_cubit.dart:7` | `class SplashCubit` |
| 134 | `lib/features/splash/presentation/pages/splash_page.dart:12` | `class SplashPage` |
| 135 | `lib/features/splash/presentation/pages/splash_page.dart:31` | `class _SplashView` |
| 136 | `lib/features/tags/data/models/tag_model.dart:6` | `class Tag` |
| 137 | `lib/features/tags/data/repositories/tag_repository.dart:7` | `class TagRepository` |
| 138 | `lib/features/transactions/data/models/transaction_model.dart:5` | `enum TransactionType` |
| 139 | `lib/features/transactions/data/models/transaction_model.dart:16` | `enum PaymentMethod` |
| 140 | `lib/features/transactions/data/models/transaction_model.dart:33` | `class TransactionRecord` |
| 141 | `lib/features/transactions/data/models/transaction_model.dart:115` | `class TransactionTotals` |
| 142 | `lib/features/transactions/data/repositories/transaction_repository.dart:7` | `class TransactionRepository` |
| 143 | `lib/features/transactions/presentation/cubit/transaction_cubit.dart:7` | `class TransactionCubit` |
| 144 | `lib/features/transactions/presentation/pages/transactions_page.dart:31` | `class TransactionsPage` |
| 145 | `lib/features/transactions/presentation/pages/transactions_page.dart:42` | `class _TransactionsPageState` |
| 146 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:30` | `class TransactionDetailPage` |
| 147 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:39` | `class _TransactionDetailPageState` |
| 148 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:38` | `class TransactionFormPage` |
| 149 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:56` | `class _TransactionFormPageState` |
| 150 | `lib/features/transfers/data/models/transfer_model.dart:6` | `class TransferRecord` |
| 151 | `lib/features/transfers/data/repositories/transfer_repository.dart:8` | `class InsufficientBalanceException` |
| 152 | `lib/features/transfers/data/repositories/transfer_repository.dart:25` | `class CreditCardPaymentExceededException` |
| 153 | `lib/features/transfers/data/repositories/transfer_repository.dart:42` | `class InvalidTransferException` |
| 154 | `lib/features/transfers/data/repositories/transfer_repository.dart:51` | `class DuplicateTransferException` |
| 155 | `lib/features/transfers/data/repositories/transfer_repository.dart:60` | `class _WalletInfo` |
| 156 | `lib/features/transfers/data/repositories/transfer_repository.dart:76` | `class TransferRepository` |
| 157 | `lib/features/transfers/presentation/cubit/transfer_cubit.dart:7` | `class TransferCubit` |
| 158 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:28` | `class TransferDetailPage` |
| 159 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:37` | `class _TransferDetailPageState` |
| 160 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:33` | `enum _TransferField` |
| 161 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:35` | `class _CurrencyClearNotice` |
| 162 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:53` | `class TransferFormPage` |
| 163 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:76` | `class _TransferFormPageState` |
| 164 | `lib/features/wallets/data/models/wallet_activity.dart:3` | `enum WalletActivityType` |
| 165 | `lib/features/wallets/data/models/wallet_activity.dart:36` | `enum WalletActivityFilter` |
| 166 | `lib/features/wallets/data/models/wallet_activity.dart:39` | `class WalletActivity` |
| 167 | `lib/features/wallets/data/models/wallet_history.dart:5` | `class WalletHistoryInfo` |
| 168 | `lib/features/wallets/data/models/wallet_history.dart:62` | `class WalletValidationException` |
| 169 | `lib/features/wallets/data/models/wallet_history.dart:71` | `class WalletNotFoundException` |
| 170 | `lib/features/wallets/data/models/wallet_history.dart:80` | `class WalletDeletionNotAllowedException` |
| 171 | `lib/features/wallets/data/models/wallet_model.dart:6` | `enum WalletType` |
| 172 | `lib/features/wallets/data/models/wallet_model.dart:28` | `class Wallet` |
| 173 | `lib/features/wallets/data/models/wallet_model.dart:142` | `class WalletBalance` |
| 174 | `lib/features/wallets/data/models/wallet_query.dart:5` | `enum WalletStatusFilter` |
| 175 | `lib/features/wallets/data/models/wallet_query.dart:7` | `enum WalletInclusionFilter` |
| 176 | `lib/features/wallets/data/models/wallet_query.dart:9` | `enum WalletSortOrder` |
| 177 | `lib/features/wallets/data/models/wallet_query.dart:19` | `class WalletFilter` |
| 178 | `lib/features/wallets/data/models/wallet_summary.dart:9` | `class WalletSummary` |
| 179 | `lib/features/wallets/data/models/wallet_summary.dart:149` | `class WalletFinancialSummary` |
| 180 | `lib/features/wallets/data/repositories/wallet_repository.dart:11` | `class WalletRepository` |
| 181 | `lib/features/wallets/presentation/cubit/wallet_cubit.dart:10` | `class WalletCubit` |
| 182 | `lib/features/wallets/presentation/cubit/wallet_details_cubit.dart:7` | `class WalletDetailsCubit` |
| 183 | `lib/features/wallets/presentation/pages/wallets_page.dart:30` | `class WalletListPage` |
| 184 | `lib/features/wallets/presentation/pages/wallets_page.dart:44` | `class _WalletListPageState` |
| 185 | `lib/features/wallets/presentation/pages/wallets_page.dart:331` | `class _WalletCurrencyTrigger` |
| 186 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:32` | `class WalletDetailsPage` |
| 187 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:54` | `class _WalletDetailsView` |
| 188 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:312` | `class _WalletInfoCard` |
| 189 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:322` | `class _WalletInfoCardState` |
| 190 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:410` | `class _WalletHeader` |
| 191 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:546` | `class _HeaderPill` |
| 192 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:589` | `class _CreditDetails` |
| 193 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:713` | `class _WalletInlineStat` |
| 194 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:748` | `class _CashDetails` |
| 195 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:771` | `class _WalletDescription` |
| 196 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:830` | `class _WalletStateNote` |
| 197 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:868` | `class _WalletActionGrid` |
| 198 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:962` | `class _FinancialSummaryCard` |
| 199 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1089` | `class _SummaryTotal` |
| 200 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1147` | `class _MoneySplitBar` |
| 201 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1199` | `class _SummaryTile` |
| 202 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:30` | `class WalletFormPage` |
| 203 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:52` | `class _WalletFormPageState` |
| 204 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:670` | `class _IconPreview` |
| 205 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:700` | `class _SelectableIcon` |
| 206 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:771` | `class _SelectableColor` |
| 207 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:22` | `class WalletTransactionsPage` |
| 208 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:44` | `class _WalletTransactionsView` |
| 209 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:59` | `class CreditUtilizationIndicator` |
| 210 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:12` | `class WalletActivityFiltersBar` |
| 211 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:15` | `class WalletActivityList` |
| 212 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:76` | `class _ActivityTile` |
| 213 | `lib/features/wallets/presentation/widgets/wallet_dialogs.dart:14` | `enum WalletDeleteOutcome` |
| 214 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:20` | `class WalletFiltersSheet` |
| 215 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:38` | `class _WalletFiltersSheetState` |
| 216 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:15` | `enum WalletTileAction` |
| 217 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:21` | `class WalletListTile` |
| 218 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:127` | `class _WalletPickerSheet` |
| 219 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:160` | `class _WalletPickerSheetState` |
| 220 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:444` | `class _CurrencySectionHeader` |
| 221 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:501` | `class _WalletOptionTile` |
| 222 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:19` | `class WalletSummaryCard` |
| 223 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:177` | `class _CreditSummaryBlock` |
| 224 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:215` | `class WalletIconBadge` |
| 225 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:283` | `class _WalletChip` |
| 226 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:331` | `class WalletCard` |
| 227 | `lib/shared/appearance/cubit/theme_cubit.dart:5` | `class ThemeCubit` |
| 228 | `lib/shared/currency/cubit/currency_cubit.dart:9` | `class CurrencyCubit` |
| 229 | `lib/shared/currency/model/currency_model.dart:5` | `class Currency` |
| 230 | `lib/shared/currency/widgets/currency_picker_dialog.dart:57` | `class CurrencyPickerDialog` |
| 231 | `lib/shared/currency/widgets/currency_picker_dialog.dart:80` | `class _CurrencyPickerDialogState` |
| 232 | `lib/shared/currency/widgets/currency_picker_dialog.dart:352` | `class _CurrencyTile` |
| 233 | `lib/shared/currency/widgets/currency_symbol_chip.dart:8` | `class CurrencySymbolChip` |


---

## Appendix L: Responsive and Layout Scan Occurrences

### L.1 Responsive/MediaQuery/LayoutBuilder/constraint lines (149 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:85` | `final topInset = MediaQuery.paddingOf(context).top;` |
| 2 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:109` | `body: LayoutBuilder(` |
| 3 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:120` | `Expanded(` |
| 4 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:130` | `ConstrainedBox(` |
| 5 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:36` | `final bottomInset = MediaQuery.paddingOf(context).bottom;` |
| 6 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:61` | `Flexible(` |
| 7 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:62` | `child: SingleChildScrollView(` |
| 8 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:41` | `final topInset = MediaQuery.paddingOf(context).top;` |
| 9 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:75` | `Expanded(` |
| 10 | `lib/features/overview/presentation/pages/overview_page.dart:127` | `flexibleSpace: LayoutBuilder(` |
| 11 | `lib/features/overview/presentation/pages/overview_page.dart:129` | `final topInset = MediaQuery.paddingOf(context).top;` |
| 12 | `lib/features/overview/presentation/pages/overview_page.dart:158` | `Expanded(` |
| 13 | `lib/features/overview/presentation/pages/overview_page.dart:159` | `child: MediaQuery.withClampedTextScaling(` |
| 14 | `lib/features/overview/presentation/pages/overview_page.dart:230` | `MediaQuery.viewPaddingOf(context).bottom,` |
| 15 | `lib/features/overview/presentation/pages/overview_page.dart:235` | `Expanded(` |
| 16 | `lib/features/overview/presentation/pages/overview_page.dart:245` | `Expanded(` |
| 17 | `lib/features/settings/presentation/pages/settings_page.dart:32` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 18 | `lib/features/settings/presentation/widgets/settings_section.dart:48` | `Expanded(child: AppSectionLabel(title)),` |
| 19 | `lib/features/settings/presentation/widgets/settings_tile.dart:46` | `child: LayoutBuilder(` |
| 20 | `lib/features/settings/presentation/widgets/settings_tile.dart:60` | `Expanded(` |
| 21 | `lib/features/settings/presentation/widgets/settings_tile.dart:87` | `ConstrainedBox(` |
| 22 | `lib/features/settings/presentation/widgets/theme_selector.dart:33` | `Expanded(` |
| 23 | `lib/features/settings/presentation/widgets/theme_selector.dart:103` | `Flexible(` |
| 24 | `lib/features/settings/presentation/widgets/theme_selector.dart:142` | `return LayoutBuilder(` |
| 25 | `lib/features/settings/presentation/widgets/theme_selector.dart:195` | `Expanded(` |
| 26 | `lib/features/settings/presentation/widgets/theme_selector.dart:257` | `Expanded(` |
| 27 | `lib/features/settings/presentation/widgets/theme_selector.dart:261` | `Expanded(` |
| 28 | `lib/features/settings/presentation/widgets/theme_selector.dart:270` | `Expanded(` |
| 29 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:88` | `return MediaQuery.withClampedTextScaling(` |
| 30 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:99` | `child: ConstrainedBox(` |
| 31 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:106` | `child: LayoutBuilder(` |
| 32 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:140` | `Expanded(` |
| 33 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:215` | `child: FittedBox(` |
| 34 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:177` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 35 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:196` | `Expanded(` |
| 36 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:310` | `return LayoutBuilder(` |
| 37 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:314` | `MediaQuery.textScalerOf(context).scale(1) >` |
| 38 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:321` | `Expanded(child: editButton),` |
| 39 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:323` | `Expanded(child: deleteButton),` |
| 40 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:387` | `Expanded(` |
| 41 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:467` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 42 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:536` | `Expanded(` |
| 43 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:553` | `Expanded(` |
| 44 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:673` | `LayoutBuilder(` |
| 45 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:678` | `MediaQuery.textScalerOf(context).scale(1) >` |
| 46 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:713` | `Expanded(child: dateField),` |
| 47 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:715` | `Expanded(child: paymentField),` |
| 48 | `lib/features/transactions/presentation/pages/transactions_page.dart:273` | `MediaQuery.viewPaddingOf(context).bottom,` |
| 49 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:167` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 50 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:184` | `Expanded(` |
| 51 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:273` | `return LayoutBuilder(` |
| 52 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:277` | `MediaQuery.textScalerOf(context).scale(1) >` |
| 53 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:284` | `Expanded(child: editButton),` |
| 54 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:286` | `Expanded(child: deleteButton),` |
| 55 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:635` | `Expanded(` |
| 56 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:648` | `Wrap(` |
| 57 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:733` | `Expanded(` |
| 58 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:747` | `Expanded(` |
| 59 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:801` | `Expanded(` |
| 60 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:880` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 61 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:231` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 62 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:272` | `Expanded(` |
| 63 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:434` | `LayoutBuilder(` |
| 64 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:452` | `Expanded(` |
| 65 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:484` | `ConstrainedBox(` |
| 66 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:502` | `FittedBox(` |
| 67 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:521` | `Wrap(` |
| 68 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:572` | `Flexible(` |
| 69 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:639` | `Flexible(` |
| 70 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:640` | `child: FittedBox(` |
| 71 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:656` | `Flexible(` |
| 72 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:686` | `Flexible(` |
| 73 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:696` | `Flexible(` |
| 74 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:731` | `return FittedBox(` |
| 75 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:787` | `return LayoutBuilder(` |
| 76 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:793` | `textScaler: MediaQuery.textScalerOf(context),` |
| 77 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:905` | `Expanded(` |
| 78 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:914` | `Expanded(` |
| 79 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:931` | `Expanded(` |
| 80 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:944` | `Expanded(` |
| 81 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:991` | `Expanded(` |
| 82 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1000` | `Expanded(` |
| 83 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1029` | `Expanded(` |
| 84 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1039` | `Expanded(` |
| 85 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1056` | `Expanded(` |
| 86 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1069` | `Expanded(` |
| 87 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1113` | `Flexible(` |
| 88 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1133` | `FittedBox(` |
| 89 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1173` | `Expanded(` |
| 90 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1181` | `Expanded(` |
| 91 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1247` | `FittedBox(` |
| 92 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:209` | `child: SingleChildScrollView(` |
| 93 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:222` | `Wrap(` |
| 94 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:276` | `child: SingleChildScrollView(` |
| 95 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:289` | `Wrap(` |
| 96 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:450` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 97 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:582` | `Expanded(` |
| 98 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:623` | `Expanded(` |
| 99 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart:156` | `AppDim.l + MediaQuery.viewPaddingOf(context).bottom,` |
| 100 | `lib/features/wallets/presentation/pages/wallets_page.dart:100` | `final bottomInset = MediaQuery.viewPaddingOf(context).bottom;` |
| 101 | `lib/features/wallets/presentation/pages/wallets_page.dart:216` | `Expanded(` |
| 102 | `lib/features/wallets/presentation/pages/wallets_page.dart:225` | `Expanded(` |
| 103 | `lib/features/wallets/presentation/pages/wallets_page.dart:240` | `Expanded(` |
| 104 | `lib/features/wallets/presentation/pages/wallets_page.dart:348` | `child: MediaQuery.withClampedTextScaling(` |
| 105 | `lib/features/wallets/presentation/pages/wallets_page.dart:374` | `child: ConstrainedBox(` |
| 106 | `lib/features/wallets/presentation/pages/wallets_page.dart:395` | `child: FittedBox(` |
| 107 | `lib/features/wallets/presentation/pages/wallets_page.dart:407` | `ConstrainedBox(` |
| 108 | `lib/features/wallets/presentation/pages/wallets_page.dart:425` | `FittedBox(` |
| 109 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:147` | `Expanded(` |
| 110 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:52` | `SingleChildScrollView(` |
| 111 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:77` | `Expanded(` |
| 112 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:151` | `child: LayoutBuilder(` |
| 113 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:153` | `final textScaler = MediaQuery.textScalerOf(context);` |
| 114 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:215` | `Expanded(child: details),` |
| 115 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:81` | `child: ConstrainedBox(` |
| 116 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:98` | `Expanded(` |
| 117 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:118` | `Flexible(` |
| 118 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:119` | `child: SingleChildScrollView(` |
| 119 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:247` | `Expanded(` |
| 120 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:256` | `Expanded(` |
| 121 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:68` | `Expanded(` |
| 122 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:120` | `return FittedBox(` |
| 123 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:185` | `return ConstrainedBox(` |
| 124 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:187` | `child: FittedBox(` |
| 125 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:238` | `Expanded(` |
| 126 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:259` | `FittedBox(` |
| 127 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:279` | `Flexible(` |
| 128 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:300` | `Flexible(` |
| 129 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:178` | `final media = MediaQuery.of(context);` |
| 130 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:190` | `child: ConstrainedBox(` |
| 131 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:214` | `Expanded(` |
| 132 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:245` | `Flexible(` |
| 133 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:466` | `Expanded(` |
| 134 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:478` | `Flexible(` |
| 135 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:553` | `Expanded(` |
| 136 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:560` | `Flexible(` |
| 137 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:587` | `Expanded(` |
| 138 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:593` | `FittedBox(` |
| 139 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:603` | `FittedBox(` |
| 140 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:612` | `FittedBox(` |
| 141 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:47` | `final header = LayoutBuilder(` |
| 142 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:51` | `Expanded(` |
| 143 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:63` | `FittedBox(` |
| 144 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:89` | `ConstrainedBox(` |
| 145 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:98` | `FittedBox(` |
| 146 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:222` | `Expanded(` |
| 147 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:265` | `FittedBox(` |
| 148 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:297` | `Expanded(` |
| 149 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:315` | `Flexible(` |

### L.2 Column/Row/Expanded/Flexible/Stack layout lines (139 hits)

| # | File:line | Current code |
|---|---|---|
| 1 | `lib/features/onboarding/presentation/pages/onboarding_page.dart:118` | `return Column(` |
| 2 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:57` | `Column(` |
| 3 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:69` | `child: Column(` |
| 4 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart:97` | `child: Column(` |
| 5 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:46` | `child: Column(` |
| 6 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart:55` | `child: Row(` |
| 7 | `lib/features/onboarding/presentation/widgets/page_dots.dart:18` | `return Row(` |
| 8 | `lib/features/overview/presentation/pages/overview_page.dart:141` | `child: Row(` |
| 9 | `lib/features/overview/presentation/pages/overview_page.dart:162` | `child: Column(` |
| 10 | `lib/features/overview/presentation/pages/overview_page.dart:233` | `Row(` |
| 11 | `lib/features/overview/presentation/pages/overview_page.dart:313` | `return Column(` |
| 12 | `lib/features/settings/presentation/widgets/settings_group.dart:22` | `child: Column(` |
| 13 | `lib/features/settings/presentation/widgets/settings_section.dart:25` | `return Column(` |
| 14 | `lib/features/settings/presentation/widgets/settings_section.dart:30` | `child: Row(` |
| 15 | `lib/features/settings/presentation/widgets/settings_tile.dart:50` | `return Row(` |
| 16 | `lib/features/settings/presentation/widgets/settings_tile.dart:61` | `child: Column(` |
| 17 | `lib/features/settings/presentation/widgets/theme_selector.dart:28` | `child: Row(` |
| 18 | `lib/features/settings/presentation/widgets/theme_selector.dart:80` | `child: Column(` |
| 19 | `lib/features/settings/presentation/widgets/theme_selector.dart:88` | `Row(` |
| 20 | `lib/features/settings/presentation/widgets/theme_selector.dart:181` | `child: Column(` |
| 21 | `lib/features/settings/presentation/widgets/theme_selector.dart:184` | `Row(` |
| 22 | `lib/features/settings/presentation/widgets/theme_selector.dart:230` | `child: Row(` |
| 23 | `lib/features/settings/presentation/widgets/theme_selector.dart:258` | `child: Row(` |
| 24 | `lib/features/settings/presentation/widgets/theme_selector.dart:309` | `child: Column(` |
| 25 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:137` | `Row(` |
| 26 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart:200` | `builder: (context, color, child) => Column(` |
| 27 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:182` | `child: Column(` |
| 28 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:185` | `Row(` |
| 29 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:236` | `AppLabelValueRow(` |
| 30 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:246` | `AppLabelValueRow(` |
| 31 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:251` | `AppLabelValueRow(` |
| 32 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:260` | `AppLabelValueRow(` |
| 33 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:265` | `AppLabelValueRow(` |
| 34 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:272` | `AppLabelValueRow(` |
| 35 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:279` | `AppLabelValueRow(` |
| 36 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:317` | `return Column(children: [editButton, AppGap.vS, deleteButton]);` |
| 37 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart:319` | `return Row(` |
| 38 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:376` | `child: Column(` |
| 39 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:379` | `Row(` |
| 40 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:398` | `AppLabelValueRow(` |
| 41 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:408` | `AppLabelValueRow(` |
| 42 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:417` | `AppLabelValueRow(` |
| 43 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:528` | `? Row(` |
| 44 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:546` | `: Row(` |
| 45 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:554` | `child: Column(` |
| 46 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:598` | `child: Column(` |
| 47 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:707` | `return Column(` |
| 48 | `lib/features/transactions/presentation/pages/transaction_form_page.dart:711` | `return Row(` |
| 49 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:172` | `child: Column(` |
| 50 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:175` | `Row(` |
| 51 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:208` | `AppLabelValueRow(` |
| 52 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:218` | `AppLabelValueRow(` |
| 53 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:228` | `AppLabelValueRow(` |
| 54 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:237` | `AppLabelValueRow(` |
| 55 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:243` | `AppLabelValueRow(` |
| 56 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:280` | `return Column(children: [editButton, AppGap.vS, deleteButton]);` |
| 57 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart:282` | `return Row(` |
| 58 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:626` | `child: Row(` |
| 59 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:636` | `child: Column(` |
| 60 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:702` | `return Column(` |
| 61 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:725` | `? Row(` |
| 62 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:743` | `: Row(` |
| 63 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:748` | `child: Column(` |
| 64 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:790` | `child: Column(` |
| 65 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:793` | `Row(` |
| 66 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:812` | `AppLabelValueRow(` |
| 67 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:822` | `AppLabelValueRow(` |
| 68 | `lib/features/transfers/presentation/pages/transfer_form_page.dart:831` | `AppLabelValueRow(` |
| 69 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:270` | `Row(` |
| 70 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:355` | `child: Column(` |
| 71 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:431` | `return Column(` |
| 72 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:438` | `return Row(` |
| 73 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:453` | `child: Column(` |
| 74 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:486` | `child: Column(` |
| 75 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:567` | `child: Row(` |
| 76 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:632` | `return Column(` |
| 77 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:635` | `Row(` |
| 78 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:643` | `child: Row(` |
| 79 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:682` | `Row(` |
| 80 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:734` | `child: Row(` |
| 81 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:802` | `return Column(` |
| 82 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:849` | `child: Column(` |
| 83 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:901` | `return Column(` |
| 84 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:903` | `Row(` |
| 85 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:929` | `Row(` |
| 86 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:985` | `child: Column(` |
| 87 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:988` | `Row(` |
| 88 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1027` | `Row(` |
| 89 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1054` | `Row(` |
| 90 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1105` | `return Column(` |
| 91 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1108` | `Row(` |
| 92 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1170` | `? Row(` |
| 93 | `lib/features/wallets/presentation/pages/wallet_details_page.dart:1222` | `child: Column(` |
| 94 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:211` | `child: Column(` |
| 95 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:278` | `child: Column(` |
| 96 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:572` | `Row(` |
| 97 | `lib/features/wallets/presentation/pages/wallet_form_page.dart:606` | `Row(` |
| 98 | `lib/features/wallets/presentation/pages/wallets_page.dart:214` | `Row(` |
| 99 | `lib/features/wallets/presentation/pages/wallets_page.dart:237` | `Row(` |
| 100 | `lib/features/wallets/presentation/pages/wallets_page.dart:383` | `child: Row(` |
| 101 | `lib/features/wallets/presentation/pages/wallets_page.dart:411` | `child: Column(` |
| 102 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:125` | `return Column(` |
| 103 | `lib/features/wallets/presentation/widgets/credit_utilization.dart:131` | `Row(` |
| 104 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:49` | `return Column(` |
| 105 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:54` | `child: Row(` |
| 106 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart:75` | `Row(` |
| 107 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:51` | `return Column(` |
| 108 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:166` | `final details = Column(` |
| 109 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart:202` | `return Row(` |
| 110 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:92` | `child: Column(` |
| 111 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:96` | `Row(` |
| 112 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:120` | `child: Column(` |
| 113 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart:245` | `Row(` |
| 114 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:50` | `child: Column(` |
| 115 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:64` | `return Row(` |
| 116 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:69` | `child: Column(` |
| 117 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:123` | `child: Row(` |
| 118 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:153` | `Row(` |
| 119 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:232` | `return Column(` |
| 120 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:236` | `Row(` |
| 121 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart:276` | `Row(` |
| 122 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:194` | `child: Column(` |
| 123 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:212` | `child: Row(` |
| 124 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:461` | `child: Row(` |
| 125 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:467` | `child: Row(` |
| 126 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:549` | `child: Row(` |
| 127 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:555` | `child: Column(` |
| 128 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:558` | `Row(` |
| 129 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart:589` | `child: Column(` |
| 130 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:48` | `builder: (context, constraints) => Row(` |
| 131 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:52` | `child: Column(` |
| 132 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:94` | `child: Column(` |
| 133 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:146` | `child: Column(` |
| 134 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:162` | `child: Column(` |
| 135 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:216` | `return Column(` |
| 136 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:219` | `Row(` |
| 137 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:233` | `Column(` |
| 138 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart:295` | `Row(` |
| 139 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart:303` | `child: Row(` |


---

## Appendix M: Build Methods (90 methods, sorted by length)

| # | File | Build lines | Length |
|---|---|---|---|
| 1 | `lib/features/transactions/presentation/pages/transaction_form_page.dart` | 432-749 | 318 |
| 2 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart` | 176-441 | 266 |
| 3 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 431-667 | 237 |
| 4 | `lib/features/wallets/presentation/widgets/wallet_filters_sheet.dart` | 76-272 | 197 |
| 5 | `lib/features/overview/presentation/pages/overview_page.dart` | 110-287 | 178 |
| 6 | `lib/features/transactions/presentation/pages/transaction_detail_page.dart` | 147-292 | 146 |
| 7 | `lib/features/transfers/presentation/pages/transfer_form_page.dart` | 846-991 | 146 |
| 8 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 165-309 | 145 |
| 9 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart` | 83-225 | 143 |
| 10 | `lib/core/widgets/app_button.dart` | 350-491 | 142 |
| 11 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart` | 32-170 | 139 |
| 12 | `lib/shared/currency/widgets/currency_picker_dialog.dart` | 213-349 | 137 |
| 13 | `lib/core/widgets/app_dialog.dart` | 161-292 | 132 |
| 14 | `lib/features/wallets/presentation/widgets/wallet_summary_card.dart` | 191-319 | 129 |
| 15 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart` | 515-642 | 128 |
| 16 | `lib/features/transfers/presentation/pages/transfer_detail_page.dart` | 130-256 | 127 |
| 17 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 422-543 | 122 |
| 18 | `lib/features/wallets/presentation/pages/wallets_page.dart` | 335-456 | 122 |
| 19 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 969-1086 | 118 |
| 20 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 173-284 | 112 |
| 21 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 601-710 | 110 |
| 22 | `lib/features/transactions/presentation/pages/transactions_page.dart` | 205-311 | 107 |
| 23 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart` | 33-133 | 101 |
| 24 | `lib/app/app.dart` | 44-140 | 97 |
| 25 | `lib/features/wallets/presentation/widgets/credit_utilization.dart` | 81-164 | 84 |
| 26 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart` | 85-166 | 82 |
| 27 | `lib/features/overview/presentation/pages/overview_page.dart` | 304-381 | 78 |
| 28 | `lib/core/widgets/app_label_value_row.dart` | 89-165 | 77 |
| 29 | `lib/core/widgets/app_state_view.dart` | 69-145 | 77 |
| 30 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 884-959 | 76 |
| 31 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart` | 105-180 | 76 |
| 32 | `lib/shared/currency/widgets/currency_picker_dialog.dart` | 368-443 | 76 |
| 33 | `lib/features/settings/presentation/widgets/settings_tile.dart` | 34-107 | 74 |
| 34 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 335-407 | 73 |
| 35 | `lib/features/settings/presentation/pages/settings_page.dart` | 21-91 | 71 |
| 36 | `lib/features/onboarding/presentation/pages/onboarding_page.dart` | 83-152 | 70 |
| 37 | `lib/features/onboarding/presentation/widgets/onboarding_slide.dart` | 40-102 | 63 |
| 38 | `lib/core/widgets/app_field_action_button.dart` | 30-88 | 59 |
| 39 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 784-842 | 59 |
| 40 | `lib/core/widgets/app_dropdown_field.dart` | 256-309 | 54 |
| 41 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 715-768 | 54 |
| 42 | `lib/features/wallets/presentation/widgets/wallet_activity_filters.dart` | 46-99 | 54 |
| 43 | `lib/features/shell/presentation/widgets/app_bottom_nav.dart` | 183-235 | 53 |
| 44 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 68-119 | 52 |
| 45 | `lib/features/shell/presentation/pages/main_screen.dart` | 115-163 | 49 |
| 46 | `lib/core/widgets/app_icon_badge.dart` | 39-86 | 48 |
| 47 | `lib/core/widgets/app_filter_pills.dart` | 86-132 | 47 |
| 48 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 1214-1259 | 46 |
| 49 | `lib/features/wallets/presentation/widgets/wallet_activity_list.dart` | 28-73 | 46 |
| 50 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 783-827 | 45 |
| 51 | `lib/core/widgets/app_dropdown_field.dart` | 196-239 | 44 |
| 52 | `lib/core/widgets/app_page_app_bar.dart` | 27-70 | 44 |
| 53 | `lib/core/widgets/app_overlay.dart` | 57-99 | 43 |
| 54 | `lib/core/widgets/app_card.dart` | 66-107 | 42 |
| 55 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 1103-1144 | 42 |
| 56 | `lib/features/wallets/presentation/widgets/wallet_picker_sheet.dart` | 457-498 | 42 |
| 57 | `lib/core/widgets/app_dropdown_field.dart` | 128-167 | 40 |
| 58 | `lib/features/splash/presentation/pages/splash_page.dart` | 35-73 | 39 |
| 59 | `lib/core/widgets/app_field_shell.dart` | 47-83 | 37 |
| 60 | `lib/features/settings/presentation/widgets/settings_section.dart` | 22-56 | 35 |
| 61 | `lib/features/wallets/presentation/pages/wallets_page.dart` | 156-190 | 35 |
| 62 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 1163-1196 | 34 |
| 63 | `lib/core/widgets/app_text_field.dart` | 267-299 | 33 |
| 64 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 301-332 | 32 |
| 65 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart` | 295-326 | 32 |
| 66 | `lib/core/widgets/app_field_error.dart` | 50-80 | 31 |
| 67 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 134-164 | 31 |
| 68 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 836-865 | 30 |
| 69 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 558-586 | 29 |
| 70 | `lib/core/widgets/app_filter_pills.dart` | 42-68 | 27 |
| 71 | `lib/features/onboarding/presentation/widgets/onboarding_panel.dart` | 150-176 | 27 |
| 72 | `lib/features/settings/presentation/widgets/settings_group.dart` | 16-42 | 27 |
| 73 | `lib/core/widgets/app_field_error.dart` | 15-40 | 26 |
| 74 | `lib/features/settings/presentation/widgets/theme_selector.dart` | 25-50 | 26 |
| 75 | `lib/shared/currency/widgets/currency_symbol_chip.dart` | 21-46 | 26 |
| 76 | `lib/app/router/app_transitions.dart` | 83-107 | 25 |
| 77 | `lib/features/onboarding/presentation/widgets/page_dots.dart` | 14-36 | 23 |
| 78 | `lib/core/widgets/placeholder_page.dart` | 29-50 | 22 |
| 79 | `lib/features/wallets/presentation/widgets/wallet_list_tile.dart` | 41-59 | 19 |
| 80 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 730-745 | 16 |
| 81 | `lib/features/wallets/presentation/pages/wallet_form_page.dart` | 682-697 | 16 |
| 82 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart` | 360-375 | 16 |
| 83 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 754-768 | 15 |
| 84 | `lib/core/widgets/app_select_field.dart` | 34-47 | 14 |
| 85 | `lib/features/wallets/presentation/pages/wallet_details_page.dart` | 38-51 | 14 |
| 86 | `lib/features/wallets/presentation/pages/wallet_transactions_page.dart` | 28-41 | 14 |
| 87 | `lib/features/splash/presentation/pages/splash_page.dart` | 18-28 | 11 |
| 88 | `lib/features/wallets/presentation/widgets/wallet_visuals.dart` | 228-238 | 11 |
| 89 | `lib/core/widgets/app_section_label.dart` | 14-21 | 8 |
| 90 | `lib/features/shell/presentation/pages/main_screen.dart` | 183-186 | 4 |


---

## Appendix N: Token Usage Counts (`token_usage.txt`)

```text
== AppDim total 95 unused 1
UNUSED: rTopCard
COUNTS: xxs:29, xs:38, xs15:10, s:54, m:63, l:32, xl:5, xxl:7, borderWidth:20, softBorderWidth:3, emphasisBorderWidth:9, spinnerStrokeWidth:1, shadowBlur:1, shadowOffset:1, shadowKeyBlur:2, shadowKeyOffset:2, shadowAmbientBlur:1, shadowAmbientSpread:2, shadowAmbientOffset:1, rS:8, rM:44, rAction:3, rL:2, rTopCard:0, rXL:3, rFull:8, miniIconSize:5, smallIconSize:34, compactIconSize:2, mediumIconSize:10, largeIconSize:3, extraLargeIconSize:4, cardIconSize:1, smallLogoSize:2, extraLargeLogoSize:3, smallBadgeSize:2, mediumBadgeSize:3, largeBadgeSize:2, extraLargeBadgeSize:5, badgeGlyphRatio:1, badgePaddingRatio:1, smallButtonHeight:4, mediumButtonHeight:9, largeButtonHeight:1, smallIconButtonSize:2, mediumIconButtonSize:1, chipHeight:1, chipHorizontalPadding:1, statusChipHeight:1, cardGap:2, inputHeight:2, inputVerticalPadding:1, inputHorizontalPadding:1, inputIconSlot:1, navBarHeight:5, navIndicatorHeight:2, navIndicatorInset:1, navIndicatorMinWidth:1, appBarHeight:4, expandedAppBarHeight:2, menuMinWidth:1, labelColumnWidth:12, compactLabelMaxWidth:1, compactAmountMaxWidth:1, listRowVerticalPadding:1, listRowContentGap:1, activeIndicatorWidth:1, progressBarHeight:3, walletDetailBarHeight:2, walletDescriptionPadding:1, previewHeight:1, previewHeaderHeight:1, previewLineWidth:2, snackBarElevation:1, overlayElevation:2, maxContentWidth:2, dialogMinHeight:1, dialogMaxHeight:2, dialogHeightPercent:1, pickerHeightPercent:2, sheetHeightPercent:1, overlayWidthPercent:1, overlaySideInsetPercent:1, compactWidthBreakpoint:3, compactActivityWidthBreakpoint:1, largeTextScaleThreshold:4, compactAmountMaxWidthRatio:1, trailingMaxWidthRatio:1, primaryAmountMaxWidthRatio:2, previewSplitRatio:1, previewLineWidthFactor:1, textScaleMin:4, textScaleMax:3, textScaleCompactMin:1, textScaleCompactMax:2
== AppInsets total 17 unused 9
UNUSED: screen, hS, hL, vS, vM, vL, custom, symmetric, all
COUNTS: screen:0, allXS:3, allS:6, allM:17, allL:10, hXS:1, hS:0, hM:5, hL:0, vS:0, vM:0, vL:0, dialog:1, overlay:1, custom:0, symmetric:0, all:0
== AppGap total 12 unused 4
UNUSED: vXS15, vXL, hXXS, hL
COUNTS: vXXS:12, vXS:12, vXS15:0, vS:46, vM:48, vL:10, vXL:0, hXXS:0, hXS:17, hS:57, hM:3, hL:0
== AppMotion total 19 unused 4
UNUSED: expand, ambientLoop, ambientCurve, progressCurve
COUNTS: fast:3, quick:1, expand:0, pageSwitch:2, standard:9, pageTransition:3, contentSwitch:1, splashReveal:1, splashHold:1, ambientLoop:0, standardCurve:18, reverseCurve:2, ambientCurve:0, progressCurve:0, overlayScaleStart:1, overlayScaleRange:1, splashScaleStart:1, splashScaleRange:1, pageSlideFraction:1
== AppTextStyle total 27 unused 1
UNUSED: xxl
COUNTS: xxs:21, xs:9, s:8, m:1, l:3, xl:1, xxl:0, xxxl:1, sectionLabel:3, bodyLarge:2, bodyCompact:3, captionLabel:7, fieldLabel:2, bodyStrong:18, headerStrong:1, buttonLabel:2, numericAmount:4, amountMedium:2, amountSmall:5, filterGroupLabel:1, fieldError:1, formError:1, countBadge:1, navBarLabel:1, captionStrong:1, compactCaption:1, compactAmount:1
== AppColors total 140 unused 1
UNUSED: amberWallet
COUNTS: transparent:1, black:3, white:2, primary:2, onPrimary:2, gradientStart:1, gradientEnd:1, onGradientMuted:1, lightBackground:1, lightSurface:2, lightSurfaceElevated:1, lightSurfaceVariant:1, lightBorder:1, lightDivider:1, lightTextPrimary:1, lightTextSecondary:1, lightTextDisabled:1, lightPrimaryText:1, lightPrimaryContainer:1, lightOnPrimaryContainer:1, lightShadowKey:1, lightShadowAmbient:1, lightOnError:1, darkBackground:2, darkSurface:1, darkSurfaceElevated:1, darkSurfaceVariant:1, darkBorder:1, darkDivider:1, darkTextPrimary:1, darkTextSecondary:1, darkTextDisabled:1, darkPrimaryText:1, darkPrimaryContainer:1, darkOnPrimaryContainer:1, darkShadowKey:1, darkShadowAmbient:1, darkOnError:1, lightSuccess:1, lightSuccessBar:1, lightError:1, lightInfo:1, darkSuccess:1, darkSuccessBar:1, darkError:1, darkInfo:1, lightWarning:1, lightWarningBar:1, darkWarning:1, darkWarningBar:1, lightCreditDanger:1, darkCreditDanger:1, lightProgressTrack:1, darkProgressTrack:1, lightWalletCard:1, darkWalletCard:1, lightWalletInactiveCard:1, darkWalletInactiveCard:1, lightWalletInactiveTextPrimary:1, darkWalletInactiveTextPrimary:1, lightWalletInactiveTextSecondary:1, darkWalletInactiveTextSecondary:1, lightWalletInactiveIcon:1, darkWalletInactiveIcon:1, lightWalletInactiveTile:1, darkWalletInactiveTile:1, lightWalletInactiveBar:1, darkWalletInactiveBar:1, lightWalletInactivePillBackground:1, darkWalletInactivePillBackground:1, lightWalletInactivePillText:1, darkWalletInactivePillText:1, amberWallet:0, walletDisplayColors:1, walletGradients:1, inactiveWalletGradientStart:1, inactiveWalletGradientEnd:1, lightWalletNoteBackground:1, lightWalletNoteText:1, darkWalletNoteBackground:1, darkWalletNoteText:1, lightWalletDescriptionBackground:1, darkWalletDescriptionBackground:1, lightIconPrimary:1, darkIconPrimary:1, lightIconSecondary:1, darkIconSecondary:1, lightIconDisabled:1, darkIconDisabled:1, lightIconBrand:1, darkIconBrand:1, lightIconOnPrimary:1, darkIconOnPrimary:1, lightIconOnPrimaryContainer:1, darkIconOnPrimaryContainer:1, lightIconError:1, darkIconError:1, lightIconOnError:1, darkIconOnError:1, lightButtonFilledBackground:1, lightButtonFilledText:1, lightButtonFilledIcon:1, lightButtonPrimaryBorder:1, darkButtonFilledBackground:1, darkButtonFilledText:1, darkButtonFilledIcon:1, darkButtonPrimaryBorder:1, lightButtonOutlinedBackground:1, lightButtonOutlinedText:1, lightButtonOutlinedIcon:1, darkButtonOutlinedBackground:1, darkButtonOutlinedText:1, darkButtonOutlinedIcon:1, lightButtonSecondaryBackground:1, lightButtonSecondaryText:1, lightButtonSecondaryIcon:1, lightButtonSecondaryBorder:1, darkButtonSecondaryBackground:1, darkButtonSecondaryText:1, darkButtonSecondaryIcon:1, darkButtonSecondaryBorder:1, lightButtonDestructiveBackground:1, lightButtonDestructiveText:1, lightButtonDestructiveIcon:1, darkButtonDestructiveBackground:1, darkButtonDestructiveText:1, darkButtonDestructiveIcon:1, lightButtonInverseBackground:1, lightButtonInverseText:1, lightButtonInverseIcon:1, darkButtonInverseBackground:1, darkButtonInverseText:1, darkButtonInverseIcon:1, lightButtonDisabledBackground:1, lightButtonDisabledText:1, lightButtonDisabledIcon:1, darkButtonDisabledBackground:1, darkButtonDisabledText:1, darkButtonDisabledIcon:1, chart:1
== AppAssets total 6 unused 2
UNUSED: logoLight, logoDark
COUNTS: logoLight:0, logoDark:0, logo:2, onboarding1:1, onboarding2:1, onboarding3:1
== AppPalette total 23 unused 4
UNUSED: alphaTintDark, alphaWalletIconTint, alphaBadgeTintLight, alphaBadgeTintDark
COUNTS: alphaTint:9, alphaTintDark:0, alphaWalletIconTint:0, alphaBadgeTintLight:0, alphaBadgeTintDark:0, alphaHover:5, alphaSplash:1, alphaSelection:1, alphaBarrier:2, alphaScrim:1, alphaShadow:1, alphaDisabledStrong:2, alphaDisabledMedium:1, alphaDisabled:5, alphaDisabledSubtle:4, alphaDisabledBorder:4, alphaPreviewMuted:1, alphaPreviewStrong:1, alphaPreviewLine:1, alphaWalletHeaderTile:1, alphaWalletHeaderPill:1, alphaFinancialTile:1, alphaFinancialTileIcon:1
== AppStrings total 270 unused 10
UNUSED: creditCardOutstanding, currentBalance, balance, totalIncome, totalExpenses, incomingTransfers, outgoingTransfers, outstandingLiability, availableAmount, openingBalanceAmount
COUNTS: appName:2, edit:1, delete:6, save:3, cancel:1, close:2, apply:1, back:3, continueAction:1, skip:1, getStarted:1, noValue:1, retry:1, metaSeparator:1, rangeSeparator:1, rangeOpen:2, meta:1, optional:4, route:1, currencyPrefix:4, signedAmount:3, percent:1, income:4, expense:4, transactions:3, overview:2, analytics:2, calculators:1, addIncome:2, addExpense:2, totalBalance:2, allWalletsOnePlace:2, notifications:2, cash:3, upi:3, bank:1, bankTransfer:2, debitCard:3, creditCard:3, netBanking:2, other:2, savings:1, investment:1, custom:1, settings:2, appearance:1, general:1, currency:4, themeSystem:1, themeLight:1, themeDark:1, themeSemantics:1, onboardingTitle1:1, onboardingSubtitle1:1, onboardingSubtitle2:1, onboardingTitle3:1, onboardingSubtitle3:1, comingSoon:2, currencyPopular:1, currencyAll:1, selectCurrency:1, currencyRequiredMessage:1, searchCurrencyHint:1, noCurrencyFound:1, noCurrencyBalance:1, currencyCount:1, applyCurrency:1, currencySubtitle:1, currencyTrailing:1, exitAppTitle:2, exitAppMessage:2, no:2, exit:2, wallets:1, addWallet:3, walletActions:1, editWallet:2, deleteWallet:1, walletDetails:1, walletName:1, walletType:1, openingBalance:3, description:3, icon:1, color:1, selectIcon:1, selectColor:1, includeInTotal:1, includeInTotalSubtitle:1, include:2, exclude:2, includeInTotalTitle:1, includeInTotalBody:1, excludeFromTotalTitle:1, excludeFromTotalBody:1, active:4, inactive:4, includedInTotalPill:1, excludedFromTotalPill:1, walletExcludedNote:1, walletInactiveNote:1, walletInactiveCreditNote:1, activate:3, deactivate:4, searchWalletsHint:2, noWalletsFound:1, noWalletsTitle:2, noWalletsMessage:2, noMatchingWallets:1, clearFilters:1, clear:1, filters:2, reset:1, myWallet:4, walletsActive:1, walletActivityCount:1, outstanding:5, balanceLabel:1, available:1, creditCardOutstanding:0, creditLimit:3, limit:2, availableCredit:4, overLimit:4, creditCardPayment:4, editCreditCardPayment:1, payCreditCardBill:1, creditCardPurchase:1, creditLimitRequired:1, creditLimitInvalid:1, paymentExceedsOutstanding:2, insufficientSourceBalance:2, currentBalance:0, balance:0, financialSummary:1, moneyIn:1, moneyOut:1, incomeTile:1, expensesTile:1, transfersIn:1, transfersOut:1, noActivityYet:1, readMore:1, showLess:1, totalIncome:0, totalExpenses:0, incomingTransfers:0, outgoingTransfers:0, outstandingLiability:0, transactionHistory:1, viewAllTransactions:1, all:4, transfers:1, dateRange:1, walletTypeFilter:1, statusFilter:1, sortByBalance:1, filterIncluded:2, filterExcluded:2, sortBalanceHigh:1, sortBalanceLow:1, noTransactionsYet:1, noWalletTransactions:1, addFirstWallet:1, cannotDeleteWallet:1, notNow:1, deleteWalletTitle:1, walletHasHistoryBody:1, walletHasHistoryInactiveBody:1, deleteWalletBody:1, deactivateWalletTitle:1, deactivateWalletBody:1, activateWalletTitle:1, activateWalletBody:1, titleRequired:2, walletNameRequired:1, walletNameTooLong:1, openingBalanceInvalid:1, openingBalanceNegative:1, amountInvalid:3, titleHint:1, amountHint:4, selectCategory:1, noCategoriesForType:1, transferNoteHint:1, walletNameHint:1, walletDescriptionHint:1, defaultOption:2, defaultIconLabel:1, defaultWalletIconHelp:1, creditCardOpeningBalanceHelp:1, availableCreditFormula:1, currencyCodeName:1, walletCurrencySemantics:1, walletMeta:3, walletNameType:3, walletTransactionsTitle:1, walletSelectorSubtitle:2, creditCardPaymentActivityTitle:1, transferActivityTitle:1, transactionNotFound:2, transferNotFound:2, walletNotFound:2, couldNotSaveWallet:1, couldNotSaveTransaction:1, couldNotSaveTransfer:1, couldNotDeleteWallet:1, couldNotDeleteTransaction:1, couldNotDeleteTransfer:1, couldNotDeactivateWallet:1, couldNotUpdateWalletStatus:1, couldNotUpdateInclusion:1, walletActivated:1, walletDeactivated:2, walletIncludedInTotal:1, walletExcludedFromTotal:1, walletDeleted:1, linkedRecords:1, creditUsed:4, outstandingAmount:1, limitAmount:1, availableCreditAmount:1, availableAmount:0, openingBalanceAmount:0, categoryRequired:2, walletRequired:10, transferSameWallet:6, transferCurrencyMismatch:2, transferToClearedCurrencyMismatch:1, transferFromClearedCurrencyMismatch:1, creditCardSourceNotSupported:6, transferWalletInactive:9, insufficientBalanceFragment:1, paymentExceedsFragment:1, bothWalletsActiveFragment:1, duplicateNameFragment:1, transferSaved:1, creditCardPaymentSaved:1, noActiveWallets:3, noCompatibleAlternatives:1, undo:1, chooseWallet:1, pickerMatchesWallet:1, pickerClearsWallet:1, currencyPrefilledForTransfer:1, addNewWallet:3, selectWallet:4, fromWallet:5, toWallet:5, paymentMethod:2, category:2, title:1, amount:2, date:4, notes:4, transfer:4, newTransfer:1, transferDetails:1, editTransfer:2, transactionDetails:1, editTransaction:2, deleteTransactionTitle:1, deleteTransactionBody:1, deleteTransferTitle:1, deleteTransferBody:1, openingBalanceHistoryNote:1, currencyLockedByHistory:1, currencyLockedForTransfer:1, toWalletLockedForPayment:1, typeLockedByHistory:1
```

