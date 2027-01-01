# Wallet Creation — Testing and Validation Audit Report

**Project:** `D:\AVENLO\App\avenlo`  
**Audit date:** 2027-01-01  
**Audit type:** Read-only implementation audit, existing-test execution, manual code inspection  
**Baseline commit:** `537e8ab` (`Worked on filter and button UI designs`)

> **Scope and non-modification statement:** No application code, test code, schema, UI, validation, or database records were modified by this audit. The only artifact created by the auditor is this report. A temporary Dart arithmetic probe outside the repository was used to confirm 64-bit integer wrap behavior and was deleted immediately after use.  
>
> **Workspace note:** During the session, unrelated uncommitted changes appeared in the working tree for `wallet_strings.dart`, `financial_summary_card.dart`, and `wallet_management_widget_test.dart` (credit-card summary labels "Payments" and "Spending", plus tests). Those changes were not made by this audit and were left untouched. They do not change wallet creation behavior.

---

## 1. Executive summary

| Area | Outcome |
|---|---|
| Existing wallet-related tests (clean targeted set) | **188 / 188 passed** |
| Existing amount-parser and finance-math lock tests | **21 / 21 passed** |
| Combined wallet-folder run including `wallet_balance_consistency_test.dart` | 192 passed, **4 failed**; all 4 failures are pre-existing test-setup collisions with seeded default categories (`A category with this name already exists at this level.`), not wallet creation failures |
| Core wallet-creation happy path | **Pass** |
| Frontend creation validations | **Mostly pass**; name required, opening-balance parsing/precision, credit-card limit required/positive, description cap, duplicate-name message mapping all present |
| Backend/repository validations | **Partial**; required name/currency/opening/card-limit >= 0/safe integer checks exist, but length and card-limit-positive rules are not consistently enforced |
| Database protections | **Partial**; UUID, non-empty name, type enum, ISO currency, asset opening non-negative, credit limit non-negative, boolean checks exist; no DB uniqueness, name/description length, or credit-card-positive-limit constraints |
| Confirmed defects / gaps | 9 failed test records across 5 underlying gaps: parser overflow/wrap, name/description length enforcement, DB uniqueness, and credit-card zero-limit policy mismatch |
| Overall creation readiness | **Functional happy path and common validations work**, but there are defense-in-depth gaps and one real numeric overflow defect that should be addressed before considering creation fully hardened |

### Key findings

1. **Numeric overflow defect in `parseAmountToMinorUnits` (confirmed by arithmetic probe + code inspection):** `whole * factor` wraps 64-bit integers before `WalletLedgerEngine.safeInt` runs. For example, a credit-card input `9223372036854775807.00` in a 2-decimal currency parses to `-100` minor units and can be saved as a different amount. For an asset wallet, the same wrap is rejected with the misleading error "Opening balance cannot be negative for this wallet type".
2. **UI-only name and description limits:** the form limits names to 30 and descriptions to 200 characters, but `WalletRepository._prepareWallet` and SQLite do not enforce those maximums. Direct repository or DB writes can store longer values.
3. **No database-level wallet-name uniqueness:** uniqueness is only checked by `_ensureUniqueName` inside repository `create`/`update`. Direct inserts can create duplicate active names, and there is no unique/partial index.
4. **Credit-card limit rule mismatch:** the UI requires a credit limit greater than zero. The repository only rejects values below zero, and SQLite allows `credit_limit = 0` for a credit card. A card with zero limit is accepted via repository/DB.
5. **Minor UX inconsistency for negative asset opening balances:** the parser disallows `-` for asset wallets, so the generic "Enter a valid amount" message is shown; the dedicated "Opening balance cannot be negative for this wallet type" branch in `_save` is effectively unreachable from normal text entry (but can be reached via the overflow wrap path).
6. **No dirty-state guard on cancel/back:** leaving the form discards entered values without confirmation; this is existing behavior, not a save failure.
7. **Currency changes re-parse text under the new precision and do not perform FX conversion.** If the existing text is invalid for the new currency precision, the text is left in place and only fails on Save.

---

## 2. Evidence and test method

### Existing tests executed

All execution used isolated in-memory SQLite via `AppDatabase.forTesting(factory: databaseFactoryFfi, path: inMemoryDatabasePath)`, matching the project's own test setup. No production database or existing app data was touched.

| Run | Command / scope | Result |
|---|---|---|
| Clean targeted wallet suite | `wallet_management_repository_test.dart`, `wallet_management_widget_test.dart`, `wallet_management_cubit_test.dart`, `wallet_currency_selector_test.dart`, `wallet_summary_card_test.dart`, `credit_card_repository_test.dart`, `currency_amount_test.dart`, `database_schema_test.dart` | **188 passed, 0 failed** |
| Safety lock tests | `test/safety/amount_format_lock_test.dart`, `test/safety/finance_math_lock_test.dart` | **21 passed, 0 failed** |
| Combined wallet folder run | `flutter test test/features/wallets ...` including `wallet_balance_consistency_test.dart` | **192 passed, 4 failed**; all 4 failures were `CategoryRepository._validateAndPrepare` errors caused by test setup trying to create categories such as `Food` when seeded default categories already exist. Unrelated to wallet creation. |
| Dart arithmetic probe | Verified same expression pattern `whole * factor + fraction` for values near `int` max; file immediately removed | Confirmed wrap behavior used for finding #1 |

### Evidence labels used in the matrix

- **Executed:** behavior is asserted by an existing test that was actually run during this audit.
- **Executed + Code Inspection:** some part was executed and related paths were verified by reading the implementation.
- **Code Inspection Only:** not covered by an existing executable test; verified by reading code and schema. Used where creating additional test code would violate the read-only constraint.
- **Not Tested:** cannot be safely or meaningfully verified without a real device/disk database or without modifying project files.
- **Not applicable:** scenario does not apply to wallet creation.

### Behavior classification

- **Existing behavior:** what the current implementation actually does.
- **Expected (existing rule):** behavior derived from the current implementation's own constants, UI strings, schema, and documented comments. No new product requirements are invented in the matrix.
- **Recommended:** suggestions are separate in Section 7 and were **not** applied.

### Implementation location key

| Short name | Full path |
|---|---|
| `Form` | `lib/features/wallets/presentation/pages/wallet_form_page.dart` |
| `Repo` | `lib/features/wallets/data/repositories/wallet_repository.dart` |
| `Model` | `lib/features/wallets/data/models/wallet_model.dart` |
| `Strings` | `lib/features/wallets/presentation/constants/wallet_strings.dart` |
| `Amount` | `lib/shared/currency/utils/currency_amount.dart` |
| `Currency` | `lib/shared/currency/model/currency_model.dart` |
| `CurrencyPicker` | `lib/shared/currency/widgets/currency_picker_dialog.dart` |
| `Cubit` | `lib/features/wallets/presentation/cubit/wallet_cubit.dart` |
| `Math` | `lib/core/finance/finance_math.dart` |
| `Schema` | `lib/core/database/schema/database_schema_v1.dart` |
| `Router` | `lib/app/router/app_router.dart` |
| `Picker` | `lib/shared/finance/wallet_picker_sheet.dart` |
| `WalletsPage` | `lib/features/wallets/presentation/pages/wallets_page.dart` |
| `OverviewPage` | `lib/features/overview/presentation/pages/overview_page.dart` |

---

## 3. Existing wallet creation flow

1. **Entry points**
   - Wallet tab add button and empty-state "Add first wallet": `WalletsPage._openAddWallet` pushes `AppRoutes.walletNew`, then refreshes wallets (`WalletsPage:83-85, 240-270`).
   - Overview add wallet: `OverviewPage._openAddWallet` pushes `AppRoutes.walletNew`, then refreshes (`OverviewPage:96-99, 260`).
   - Transaction/transfer wallet picker quick-add: `openNewWalletPage` builds `/wallets/new` with optional `currency` and `lockCurrency=true` query parameters (`Picker:32-46, 129-133`).
2. **Routing**
   - `/wallets/new` parses `currency` and `lockCurrency`; when locked, passes `lockedCurrencyCode`, otherwise `initialCurrencyCode` (`Router:66-78`).
3. **Form initialization**
   - Defaults: type `cash`, currency = locked currency, then initial currency, then `CurrencyCubit.state`, then `Currency.usd`; `includeInTotal = true`; icon/color `null`; name/opening/credit-limit/description empty (`Form:64-70, 84-129`).
   - New wallets are created with `isActive: true`; there is no activation toggle on creation (`Form:400`).
4. **Form fields**
   - Wallet name (required, max length 30, counter hidden), wallet type dropdown (8 types), currency selector (locked if locked by flow; no history exists on create), opening balance, credit limit only when type is liability (credit card), description (optional, max length 200, 3 lines), icon picker, color picker, include-in-total switch, save button (`Form:474-695`).
5. **Frontend validation on Save**
   - Trim name and description; name empty or length > 30; description length > 200.
   - Opening blank/whitespace => `0`; otherwise `parseAmountToMinorUnits` with current currency decimal digits and `allowNegative: _type.isLiability`.
   - Invalid/overflowing parse => `Enter a valid amount`; asset negative => `Opening balance cannot be negative for this wallet type`.
   - For credit cards, credit limit required; parse with currency precision; `null` or `<= 0` => `Enter a valid credit limit greater than zero`.
   - Errors are placed on fields and return before creating a `Wallet` (`Form:326-387`).
6. **Submission**
   - Build `Wallet` with `id` generated by `Wallet` constructor, `createdAt`/`updatedAt` from `AppClock`, `isActive` true for new, optional description normalized to null when empty (`Form:389-404`; `Model:28-46`).
   - Set `_saving = true` and clear prior errors; call `WalletCubit.create` (`Form:406-419`).
   - `WalletCubit.create` calls `_mutate`, which runs repository create, reloads wallets/balances/summary on success, or emits `WalletError(error.toString(), cause: error)` on failure (`Cubit:89-90, 162-173`).
7. **Repository create**
   - `_prepareWallet` trims name, validates non-empty; trims/uppercases currency and validates against ISO 4217 list; rejects negative opening for non-liability; checks opening via `safeInt`; rejects negative credit limit; checks credit limit via `safeInt`; trims description and converts empty to null; normalizes non-liability `credit_limit` to `0` (`Repo:709-746`).
   - Transaction: `_ensureUniqueName` (active/non-deleted, `lower(trim(name)) = lower(?)`, excluding same id), `_validateOpeningBalance` (ledger totals, safe range; credit cards allow negative/over-limit but check available credit range; assets must remain non-negative), then `txn.insert('wallets', prepared.toMap())` (`Repo:119-127, 186-220, 748-761`).
8. **Result handling**
   - Success: `_saving = false`, `context.pop(wallet.id)`; calling page refreshes wallets (`Form:422-425`; `WalletsPage:84-85`; `OverviewPage:97-98`).
   - Failure: message from `walletStateError` or fallback `Could not save wallet.`; duplicate names containing fragment `already exists` map to name field; `WalletOpeningBalanceException` maps to opening-balance field with formatted minimum; everything else goes to general form error; then refreshes if state is `WalletError` (`Form:428-451`).
9. **Database**
   - `wallets` table has checks for UUID pattern, trimmed non-empty name, type enum, asset opening balance non-negative, currency in ISO list, `credit_limit >= 0`, booleans 0/1, required created/updated timestamps (`Schema:43-64`).
   - It has no name uniqueness constraint/index, no name/description length checks, and no credit-card-positive-limit check (`Schema:43-64`, index list `Schema:986-1032`).
   - `v_wallet_balances` derives asset and liability balances and credit-card available credit (`Schema:1038-1104`).

---

## 4. Wallet types, fields, and validation rules

### Wallet types

| Type | DB value | Classification | Opening-balance rule | Credit-limit field | Default icon | Notes |
|---|---|---|---|---|---|---|
| Cash | `cash` | Asset | `>= 0` | Hidden | `Icons.payments_outlined` | Form default type |
| Bank | `bank` | Asset | `>= 0` | Hidden | `Icons.account_balance_outlined` | Existing tests use frequently |
| UPI | `upi` | Asset | `>= 0` | Hidden | `Icons.qr_code_2_rounded` | |
| Debit card | `debit_card` | Asset | `>= 0` | Hidden | `Icons.credit_card_rounded` | Not a liability |
| Savings | `savings` | Asset | `>= 0` | Hidden | `Icons.savings_outlined` | |
| Investment | `investment` | Asset | `>= 0` | Hidden | `Icons.trending_up_rounded` | |
| Custom | `custom` | Asset | `>= 0` | Hidden | `Icons.account_balance_wallet_outlined` | |
| Credit card | `credit_card` | Liability (outstanding balance) | Negative or positive allowed | Shown and required `> 0` in UI | `Icons.credit_card_outlined` | Only `WalletType.isLiability` |

Source: `Model:6-23`, `wallet_visuals.dart:21-50`, `Form:488-583`.

### Field and persistence summary

| Field | UI behavior on create | Default | Stored representation | Validation summary |
|---|---|---|---|---|
| `id` | Not editable | Generated UUID | TEXT | Model-generated; DB checks 36-char UUID GLOB |
| `name` | Text field, `maxLength=30`, counter hidden | Empty | Trimmed TEXT | UI: required, 1–30; Repo: trimmed non-empty + unique active name; DB: trimmed non-empty only |
| `type` | Dropdown all 8 types | `cash` | Enum DB string | UI enum; DB `CHECK IN (...)` |
| `currency_code` | Currency picker; locked when flow requires | Locked / initial / app state / USD | Uppercase 3-char TEXT | Picker from `Currency.all` (153 codes, equal to ISO list); Repo trims/uppercases + ISO check; DB CHECK in ISO list |
| `opening_balance` | Numeric field; signed keyboard only for credit card | Empty => 0 | Integer minor units | Parser + precision check; liability allows negative; asset negative rejected by UI/repo/DB; repo `safeInt`; DB asset CHECK `>= 0` (credit card unrestricted) |
| `credit_limit` | Only rendered for credit card | 0; empty for card until entered | Integer minor units | UI requires card limit `> 0`; Repo/DB only require `>= 0`; non-card normalized to 0 |
| `icon` | Optional icon picker | `null` | TEXT nullable | UI choices only; no repo/DB validation |
| `color` | Optional color picker | `null` | TEXT nullable | UI choices only; no repo/DB validation |
| `description` | Optional, `maxLength=200`, `maxLines=3` | `null` | Trimmed TEXT or NULL | UI truncates/validates 200; Repo trims empty to null; no max in Repo/DB |
| `include_in_total` | Switch | `true` | INTEGER 0/1 | DB `CHECK IN (0,1)` |
| `is_active` | Not editable on create | `true` | INTEGER 0/1 | DB `CHECK IN (0,1)` |
| `created_at` / `updated_at` | Automatic | Current ms | INTEGER | DB NOT NULL |
| `deleted_at` | Automatic | `null` | INTEGER nullable | Used by soft delete; no creation input |

### Validation layering

| Rule | Frontend/UI | Repository | SQLite schema |
|---|---|---|---|
| Name required/trimmed non-empty | Yes; error `Wallet name cannot be empty` | Yes; throws `WalletValidationException` with period | Yes; `length(trim(name)) > 0` |
| Name max 30 | Yes, `maxLength` truncation + `_save` check | **No** | **No** |
| Name unique active, case-insensitive, trimmed | No proactive check; error displayed after repo failure | Yes, inside create/update transaction; `deleted_at IS NULL AND lower(trim(name)) = lower(?)` | **No** |
| Currency valid ISO 4217 | Picker only offers valid codes | Yes; trims/uppercases, exact error | Yes; CHECK against same 153-code list |
| Opening parse and currency precision | Yes; integer minor units | Receives minor units; checks non-negative asset and `safeInt` | Stores integer; asset CHECK `type = 'credit_card' OR opening_balance >= 0` |
| Asset opening negative | Rejected at parse/`_save` (message inconsistency noted) | Rejected with `Opening balance cannot be negative for this wallet type.` | Rejected by CHECK |
| Credit-card opening signed/over-limit | Allowed; helper explains negative/positive | Allowed; only safe range checks | Allowed (no negative check for `credit_card`) |
| Credit-card limit required and `> 0` | Yes | **No** (`< 0` rejected only) | **No** (`>= 0` only) |
| Credit limit negative | Parser rejects / UI generic invalid | Yes; `Credit limit cannot be negative.` | Yes; `CHECK (credit_limit >= 0)` |
| Non-credit limit normalized to 0 | Hidden field not submitted | Yes | No direct enforcement, DB default 0 |
| Description max 200 | Yes (`maxLength` + `_save` check) | **No** | **No** |
| Icon/color allowed values | UI picker restricts | **No** | **No** |
| Boolean values | UI switches | Model converts bool to 0/1 | CHECK 0/1 |
| UUID/timestamps | Model generated | Model generated | UUID GLOB + NOT NULL timestamps |

---

## 5. Complete test case matrix (Steps 2A–2H)

> All error messages are quoted exactly as implemented unless noted. A period at the end indicates the repository sentence; UI messages generally omit the period.

### 2A — Basic wallet creation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2A-01 | Open new wallet form from wallet list empty state | No wallets; tap "Add first wallet" | Opens "Add Wallet" form with defaults and Save button | Form opens, title and Save button visible, empty name save shows required error | Pass | Executed | `Wallet name cannot be empty` after empty Save | Blocks save on empty name | N/A until save | `WalletsPage:267-270`; `Form:64-70, 454-466` | Existing widget test confirms entry and required validation |
| 2A-02 | Open from wallet list add action | Existing wallet; tap add | Opens same create route; returns and refreshes list after save | Route is `AppRoutes.walletNew`; list refreshes after pop | Pass | Code Inspection Only | N/A | N/A | N/A | `WalletsPage:83-85, 240-247` | Same form as empty-state entry |
| 2A-03 | Open from overview add wallet | Tap add wallet on overview | Opens create form; after save overview refreshes | Route push then refresh; existing widget test confirms wallet appears after creation | Pass | Executed | N/A | N/A | N/A | `OverviewPage:96-99, 260`; widget test "overview adds a wallet and shows My Wallet section" | Covered by existing suite |
| 2A-04 | Open from transaction/transfer picker quick-add | Tap add inside wallet picker | Opens create form; optional currency may be preselected or locked | `openNewWalletPage` builds `/wallets/new` with `currency` and optional `lockCurrency=true`; new wallet is selected after save in transaction quick-add | Pass | Executed + Code Inspection | N/A | N/A | N/A | `Picker:32-46, 129-133`; `Router:66-78`; `Form:84-129` | Lock/initial currency variants are further checked in 2D |
| 2A-05 | Create minimal wallet using defaults | Name only, e.g. `Wallet`; leave type/currency/opening empty and save | Saves type Cash, current currency, opening 0, include-in-total true, active true, no description/icon/color | `Wallet` constructor defaults opening 0/icon/color/description null/include true/active true; form defaults type cash and currency fallback; repository stores | Pass | Code Inspection Only | None | No required error for blank opening (defaults to 0) | Valid insert passes constraints | `Form:64-70, 124-128, 343-345, 389-404`; `Model:29-46`; `Repo:119-127` | Exact minimal-only UI save not directly asserted, but defaults are explicit |
| 2A-06 | Create with common optional fields | Name, bank type, opening `120.50`, currency `INR`, description, icon, color, include-in-total off | All provided values persisted; trimmed strings; minor units correct; booleans persisted | Mapping builds all fields; repository trims/normalizes; DB stores columns | Pass | Code Inspection Only | None | All valid | DB booleans and types accepted | `Form:389-404, 488-695`; `Repo:709-746`; `Schema:43-64` | Icon/color not validated by repo/DB beyond storage |
| 2A-07 | Successful save returns to caller and shows new wallet | Name `  Cash  `, opening `120.50`, save | Wallet stored as `Cash` with 12050 minor units; form pops; list shows tile/balance | Existing widget test verifies stored name `Cash`, opening `12050`, tile and formatted amount visible | Pass | Executed | None | Save succeeds | Insert succeeds | `Form:417-425`; widget test `wallet_management_widget_test.dart:479-510` | Core happy path verified |
| 2A-08 | Cancel/back with unsaved changes | Enter values, press system/app back without Save | Nothing saved; navigation returns without creating record | No dirty-state guard or `PopScope`; controllers disposed on dispose; no repository call | Pass (existing behavior) | Code Inspection Only | None | Discards input silently | No insert | `Form:159-166, 465-466` | Potential data-loss UX concern, not a validation bug |
| 2A-09 | Reopen create form after cancel/success | Open new form again | Fresh empty controllers/default state | New `State` instance created by route; controllers initialized empty; defaults re-applied | Pass | Code Inspection Only | N/A | N/A | N/A | `Form:58-70, 84-101` | No shared draft state |
| 2A-10 | Rapid double-tap Save | Fill valid form; tap Save twice quickly | Only one wallet created | `_saving` set before await and guarded at start of `_save`; button disabled and shows loading while saving | Pass | Code Inspection Only | None | Second invocation returns early | Single insert | `Form:326-327, 406-407, 691-695` | No wallet-form-specific double-tab test found |
| 2A-11 | Creation via repository with defaults | Construct `Wallet(name: ..., type: ..., currencyCode: ...)` and call `create` | Generates UUID/timestamps and persists default booleans/amounts | Existing repository tests create multiple wallets; model generates id/timestamps | Pass | Executed + Code Inspection | None | N/A | UUID/booleans accepted | `Model:28-46, 124-139`; `Repo:119-127` | Supports non-UI callers |

### 2B — Wallet name validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2B-01 | Empty name on Save | Name `""` | Reject with required message | Save stops before wallet creation | Pass | Executed | `Wallet name cannot be empty` | Rejects | No insert reached | `Form:328-339, 375-387`; `Strings:165`; widget test `:496-499` | Verified in widget test |
| 2B-02 | Whitespace-only name | Name `"   "` or `"  \t  "` | Trim to empty and reject | Repository test `name: '   '` throws; UI trims before check and shows same required message | Pass | Executed + Code Inspection | `Wallet name cannot be empty`; repo throws `Wallet name cannot be empty.` | Rejects after trim | DB also rejects via `length(trim(name)) > 0` | `Form:328, 335-336`; `Repo:710-713`; `Schema:45` | Existing repo test verifies whitespace rejection |
| 2B-03 | Valid name with surrounding whitespace | `"  Main Wallet  "` / `"  Cash  "` | Store trimmed, original case preserved | Stores `Main Wallet` / `Cash` | Pass | Executed | None | Accepts | Stores trimmed | `Form:328, 391`; `Repo:710, 740-741`; widget test `:501-508`; repo test `:114-119` | Verified both UI and repo |
| 2B-04 | Exact duplicate active name | Existing `Main Wallet`; create `Main Wallet` | Reject with duplicate message; map under name field | Repository query finds row and throws; form maps message containing `already exists` to `_nameError` | Pass | Executed + Code Inspection | `A wallet named "Main Wallet" already exists.` | Blocks save via `_save`; server error shown on name field | No DB constraint | `Repo:748-761`; `Form:431-443`; `Strings:240`; repo test `:125-128`; cubit test `:245-258` | Repo/cubit duplicate rejection executed; form mapping inspected |
| 2B-05 | Duplicate differing only by case/whitespace | Existing `Main Wallet`; create `" main wallet "` | Reject because comparison is `lower(trim(name))` | Repository throws duplicate error | Pass | Executed | `A wallet named "main wallet" already exists.` | Blocks save | No DB constraint | `Repo:748-761`; repo test `:125-128` | Duplicate check is case-insensitive |
| 2B-06 | Reuse a deleted wallet's name | Delete unused `Main Wallet`, create `Main Wallet` again | Allowed because uniqueness query excludes `deleted_at IS NOT NULL` | Repository test deletes then creates same name successfully | Pass | Executed | None | Accepts | Soft-deleted/absent row does not conflict | `Repo:748-761`; repo test `:147-150` | Matches intended reuse behavior |
| 2B-07 | Minimum name length boundary | One-character name `"A"` | Accepted | No minimum beyond non-empty; accepted by UI/repo/DB | Pass | Code Inspection Only | None | Accepts | Non-empty passes | `Model:80`; `Form:335-339`; `Repo:710-713` | Exact 1-char test not present |
| 2B-08 | Maximum name length boundary | Exactly 30 ASCII characters | Accepted and stored intact | `maxLength=30`, length check `> 30` only | Pass | Code Inspection Only | None | Accepts | Stores up to any length | `Model:81`; `Form:337-339, 479-480` | Exact boundary test not present |
| 2B-09 | Name over 30 characters typed/pasted in UI | 31 or more characters | Input capped at 30 so Save cannot submit over-limit value | `AppTextField` has `maxLength: 30`; controller text truncates; `_save` also checks `> 30` | Pass | Code Inspection Only | Would show `Wallet name cannot exceed 30 characters` if validation branch reached | Truncates to 30 before save | No DB check | `Form:337-339, 479-480`; `Strings:167` | User never sees an over-limit save error from normal typing |
| 2B-10 | Name over 30 characters sent directly to repository | 31-character name to `WalletRepository.create` | Expected per shared `Wallet.maxNameLength`: reject | Repository does not check maximum; inserts 31-character name | Fail | Code Inspection Only | None | N/A (bypasses form) | No DB check | `Model:81`; `Repo:709-746`; `Schema:45` | **Missing backend validation**; inconsistent with UI rule |
| 2B-11 | Name over 30 characters inserted directly into SQLite | 31+ char non-empty name with valid other columns | Expected consistent maximum enforcement | SQLite accepts because only non-empty check exists | Fail | Code Inspection Only | None | N/A | Only `length(trim(name)) > 0` | `Schema:43-64` | **Missing DB constraint**; defense-in-depth/API/bypass gap |
| 2B-12 | Empty/whitespace name inserted directly into SQLite | Name `"   "` | Reject | Existing schema test expects `DatabaseException` and passes | Pass | Executed | SQLite CHECK failure | N/A | `CHECK (length(trim(name)) > 0)` | `Schema:45`; `database_schema_test.dart:141-153` | Executed DB protection |
| 2B-13 | Duplicate active name inserted directly into SQLite | Two rows with same name, different UUIDs | Expected uniqueness invariant at DB level | SQLite accepts both; there is no unique index/constraint on name | Fail | Code Inspection Only | None | N/A | **No uniqueness protection** | `Schema:43-64, 986-1032`; `Repo:748-761` | **Missing DB uniqueness**; repository transaction check is the only protection |
| 2B-14 | Same name in different currencies | Existing `Cash` INR; create `Cash` USD via repository/UI | Existing rule is global active-name uniqueness; no currency scoping | Repository rejects `Cash` even across currencies | Needs clarification | Code Inspection Only | `A wallet named "Cash" already exists.` | UI displays duplicate error | No DB constraint | `Repo:748-755` | Existing behavior blocks same name across currencies; product intent should be confirmed |
| 2B-15 | Special characters/unicode in name | E.g. `"मेरा बैंक 🏦"` or punctuation | Accepted; no character whitelist in code | Parser/validation do not restrict characters; stored as text; length uses Dart `String.length` (UTF-16 code units) | Pass (existing behavior) | Code Inspection Only | None | Accepts if length <= 30 code units | Stores arbitrary text | `Form:335-339`; `Repo:709-713`; `Schema:45` | Emoji may count as 2 toward 30; optional UX note |
| 2B-16 | Name error clears when editing | Trigger required/duplicate error; type in name field | Error clears on change | `onChanged` sets `_nameError = null` when non-null | Pass | Code Inspection Only | Error disappears | Clears inline error | N/A | `Form:483-485` | Simple inline feedback |

### 2C — Opening balance validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2C-01 | Blank opening balance | Field left empty | Treated as 0 and accepted | `_save` trims to empty and assigns 0 | Pass | Code Inspection Only | None | Accepts | Stores 0 | `Form:343-345, 393` | Default 0 behavior; minimal creation |
| 2C-02 | Whitespace-only opening balance | `"   "` | Trimmed to empty and treated as 0 | Saves 0 silently, no error | Pass (existing behavior) | Code Inspection Only | None | Accepts as 0 | Stores 0 | `Form:343-345` | Edge case: user might expect invalid input; document/confirm desired UX |
| 2C-03 | Valid positive decimal in 2-decimal currency | `120.50` USD/INR | Parse to 12050 minor units; store and display | Existing widget test stores 12050; parser locks same | Pass | Executed | None | Accepts | Integer 12050 stored | `Amount:7-44`; `Form:346-350, 393`; widget test `:501-508` | Core decimal path |
| 2C-04 | Explicit zero | `0` or `0.00` (2-decimal) | Parse to 0; accepted | Parser tests assert 0 | Pass | Executed | None | Accepts | Stores 0 | `Amount:25-43`; amount lock test `:24` | Executed parser test |
| 2C-05 | Leading/trailing spaces and leading plus | `" 12.34 "`, `"+12.34"` | Accepted and parsed to 1234 | Parser test asserts both | Pass | Executed | None | Accepts | Stores 1234 | `Amount:12-24, 31-43`; amount lock test `:26-27` | Positive sign accepted |
| 2C-06 | Malformed amount formats | `abc`, `.5`, `1.`, `1,234.00`, `1 234`, `--1`, `+`, `12.34.56` | Reject with invalid amount message; no save | Parser returns null; form shows invalid error | Pass | Executed + Code Inspection | `Enter a valid amount` | Blocks save | No insert | `Amount:25-32`; `Form:346-352`; amount lock test `:35-45`; `Strings:169` | Parser cases executed; form mapping inspected |
| 2C-07 | Too many fractional digits for 2-decimal currency | `12.345` USD/INR | Reject; fraction longer than `decimalDigits` | Parser returns null | Pass | Executed + Code Inspection | `Enter a valid amount` | Blocks save | No insert | `Amount:27-29`; `Form:346-352`; amount lock test `:40` | Precision enforcement verified |
| 2C-08 | Zero-decimal currency | JPY `1234`; `1234.5`; `1234.` | Integer only accepted; fractional forms rejected | Parser tests assert `1234` accepted and fractional forms null | Pass | Executed + Code Inspection | `Enter a valid amount` for rejected forms | Accepts integer; rejects decimals | Stores integer minor units | `Amount:27-43`; `Currency:129-130`; amount lock test `:69-71` | Currency decimals used by form |
| 2C-09 | Three-decimal currency | KWD/BHD/OMR `1.234`, `1.2`, `1.2345` | `1.234 -> 1234`, `1.2 -> 1200`, `1.2345 -> invalid` | Parser tests assert exact results | Pass | Executed + Code Inspection | `Enter a valid amount` for excess digits | Accepts up to 3 decimals | Stores integer minor units | `Amount:27-43`; `Currency:79, 125, 137, 166, 196`; amount lock test `:72-74` | 3-decimal support verified |
| 2C-10 | Negative opening balance for asset wallet in UI | E.g. Cash with `-100` | Reject; expected message per UI constant is "Opening balance cannot be negative for this wallet type" | Parser with `allowNegative: false` returns null, so `_save` shows generic invalid error; dedicated negative branch is not reached for normal typed negative | Pass (rejection) with UX inconsistency | Executed + Code Inspection | `Enter a valid amount` (not the dedicated negative message) | Blocks save | DB also rejects asset negative | `Amount:17-19`; `Form:346-355`; `Strings:169-172` | **Behavioral UX inconsistency:** dedicated negative message exists but is practically unreachable for typed negative input |
| 2C-11 | Negative opening balance sent directly to repository for asset | `openingBalance: -100`, type cash/bank/etc. | Reject with explicit negative-asset message and roll back | Existing repo test expects `WalletValidationException`; code rejects before insert | Pass | Executed | `Opening balance cannot be negative for this wallet type.` | N/A (bypasses form) | DB also rejects | `Repo:720-724`; repo test `:133-136`; `Schema:50-51` | Backend validation verified |
| 2C-12 | Negative asset opening inserted directly into SQLite | Cash row with `opening_balance = -1` | Reject | Schema test expects `DatabaseException` | Pass | Executed | SQLite CHECK failure | N/A | `CHECK (type = 'credit_card' OR opening_balance >= 0)` | `Schema:50-51`; database schema test `:155-166` | Executed DB protection |
| 2C-13 | Negative opening balance for credit card | Credit card opening `-250.00` (2-decimal) or `-10000` minor units | Allowed; stored negative (credit/overpaid card) | Parser allows negative for liability; repo test saves `-25000`; DB schema test saves `-10000` | Pass | Executed | None | Accepts | Allowed because type is `credit_card` | `Form:346-350`; `Repo:720-724`; `Schema:50-51`; repo test `:138-145`; schema test `:179-194` | Intended signed outstanding balance |
| 2C-14 | Positive opening balance for credit card | Credit card opening `9000.00` with limit `7000.00` | Allowed and treated as outstanding; may exceed limit | Existing credit card test creates over-limit opening and verifies liability/utilization/over-limit | Pass | Executed | None | Accepts | Allowed | `Form:550-554`; `Repo:198-206`; `Math:63-78, 159-166`; credit card repository test `:152-177` | Over-limit is intentionally allowed, not a validation error |
| 2C-15 | Blank opening balance for credit card | Credit card, opening empty, limit `1000` | Opening defaults to 0; card limit still required | `_save` assigns opening 0; credit-limit validation still runs because type is liability | Pass | Executed + Code Inspection | None unless credit limit invalid | Accepts opening 0; requires limit | Stores 0 | `Form:343-345, 357-373`; credit card test `:116-128` | Default zero outstanding verified in card tests |
| 2C-16 | Opening balance safe integer range at repository | Very large in-range integer / outside 64-bit construction | Repository enforces SQLite signed 64-bit range via `safeInt` | `WalletLedgerEngine.safeInt` checks opening and later derived balance | Pass (inspection) | Code Inspection Only | `Opening balance is outside the supported range.` | N/A | SQLite INTEGER range | `Repo:725-728`; `Math:19-32`; `wallet_repository.dart:201-211` | Protection exists, but parser runs before it (see 2C-17) |
| 2C-17 | Very large decimal amount exceeds 64-bit range during parsing | Credit card with 2-decimal currency, input `9223372036854775807.00` | Expected: reject as invalid/out-of-range (or store exact valid range only) | `int.tryParse` accepts whole, then `whole * 100` wraps to `-100`; parser returns `-100` (`-$1.00`), UI accepts because negative allowed for liability, repository `safeInt(-100)` passes; wallet can be saved with `-100` instead of the entered value. For asset type, same wrap returns `-100` and UI shows the negative-asset error instead of range error. | Fail | Code Inspection Only + arithmetic probe (confirmed Dart 64-bit wrap) | Credit card: none on Save; asset: `Opening balance cannot be negative for this wallet type` | Accepts wrapped negative value on credit card | Stores wrapped integer if range check passes | `Amount:31-43`; `Form:346-355`; `Repo:720-728` | **Confirmed numeric overflow defect**; parser must use BigInt/range check before multiplication/`toInt` |
| 2C-18 | Huge whole number beyond `int` parse range | E.g. `9223372036854775808` (no fraction) | Reject invalid/out-of-range | `int.tryParse` returns null; parser returns null; form shows invalid | Pass | Code Inspection Only | `Enter a valid amount` | Blocks save | No insert | `Amount:31-32`; `Form:351-352` | Only values that parse as int proceed to multiplication risk in 2C-17 |
| 2C-19 | Negative zero `-0` for credit card | `-0` or `-0.00` | Parse to 0; no negative balance | Parser test asserts `-0` -> 0 | Pass | Executed | None | Accepts as 0 | Stores 0 | `Amount:15-43`; amount lock test `:63` | Existing parser lock test |
| 2C-20 | Very large valid balance display formatting | Stored value beyond double exact range | Expected display to preserve minor units exactly if supported | `formatMinorUnits` divides int by factor to double before formatting; values above about 2^53 can lose precision in display | Needs clarification | Code Inspection Only | None | Save may succeed if repo safe range passes | SQLite stores exact integer | `Amount:47-50`; `Currency:28-51` | Potential display precision issue; may be acceptable if product caps amounts, but no cap exists |

### 2D — Currency validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2D-01 | Default currency when opening create form normally | App currency state e.g. INR; no query param | Preselect current app currency; fallback USD if unavailable | `_loadInitial` uses locked/initial else `CurrencyCubit.state` else `Currency.usd` | Pass | Code Inspection Only | None | No validation needed; picker selection valid | N/A | `Form:123-128, 168-176` | App default currency is not changed by wallet creation |
| 2D-02 | Select currency via picker and Apply | Open selector, search by code/name/symbol, choose e.g. KWD, tap Apply | Picker returns selected currency; form updates; cancel leaves current | `showCurrencySelectionDialog` filters `Currency.all` by name/code/symbol and returns `_pending` on Apply; form updates on non-null result | Pass | Code Inspection Only | None | Only valid catalog currencies selectable | N/A | `CurrencyPicker:47-55, 170-194, 206-211, 239-241`; `Form:178-204` | Existing wallet-currency-selector tests passed; picker dialog itself inspected |
| 2D-03 | Currency selection does not change app-wide default | Form selection Apply while app default is INR | Only new wallet's currency changes; app `CurrencyCubit` remains INR | Dialog created with `applyToCubit: false`; only returns selected value | Pass | Code Inspection Only | N/A | N/A | N/A | `CurrencyPicker:47-54, 63, 206-211`; `Form:178-204` | Correct separation for per-wallet selection |
| 2D-04 | Repository trims and uppercases currency | `currencyCode: " usd "` | Store `USD` | Existing repo test creates with `" usd "` and expects `USD` | Pass | Executed | None | N/A | Stores uppercase | `Repo:714, 742`; repo test `:114-119` | Verified |
| 2D-05 | Invalid currency code via repository | `currencyCode: "ZZZ"` | Reject before insert with exact error | Existing repo test expects `WalletValidationException`; code checks ISO list | Pass | Executed | `Currency "ZZZ" is not a valid ISO 4217 code.` | N/A (picker cannot produce this) | DB would also reject | `Repo:714-719`; repo test `:129-132`; `Schema:52` | Executed repo rejection |
| 2D-06 | Invalid currency code inserted directly into SQLite | `currency_code = 'ZZZ'` | Reject | Existing schema test expects `DatabaseException` | Pass | Executed | SQLite CHECK failure | N/A | `CHECK (currency_code IN (<153 codes>))` | `Schema:15-19, 52`; schema test `:168-178` | Executed DB protection |
| 2D-07 | Catalog and ISO validation list consistency | Compare `Currency.all` codes with `iso4217CurrencyCodes` | Every picker currency valid for repository/DB and no extra invalid code | Script comparison: 153 codes each, difference empty in both directions | Pass | Executed (comparison script) | None | Picker/catalog aligned | DB list generated from same ISO list | `Currency:54-219`; `Schema:15-19`; `iso_currency_codes.dart` | Verified |
| 2D-08 | Store currencies with 0/2/3 decimal digits | JPY/KRW (0), USD/INR/EUR (2), KWD/BHD/OMR (3) | Currency code stored; parse uses matching precision | Parser lock tests cover 0/2/3 digits; repository stores code; model/currency supplies decimalDigits | Pass | Executed + Code Inspection | None | Precision enforced during parse | Stores code + integer minor units | `Currency:19-20, 79-208`; `Amount:7-44`; `Form:346-350`; `Repo:714, 742` | Covered by parser and schema tests |
| 2D-09 | Change currency while amounts are entered | Enter `100.50` USD, switch to JPY (0 decimals) | Existing implementation re-parses text under new precision; if invalid leaves text and validates on Save; no FX conversion | `_pickCurrency` re-parses opening with selected decimals; `100.50` returns null for JPY so text remains `100.50`; Save then shows `Enter a valid amount`. Valid values are rewritten via `minorUnitsToInput` (e.g. `12.3` USD -> KWD reformats `12.300`). | Pass (existing behavior) | Code Inspection Only | `Enter a valid amount` at Save for incompatible precision | No immediate error during currency change; blocks at Save | N/A | `Form:178-204, 343-352`; `Amount:56-69` | No currency conversion is performed; reinterprets same numeric text as new currency |
| 2D-10 | Currency change invalidates entered precision silently | Enter `1.234` in KWD then switch to USD (2 decimals) | Expected UX: immediate guidance or clear invalid state | Parser null leaves `1.234` untouched; error only appears after tapping Save; also credit-limit field behaves similarly | Needs clarification | Code Inspection Only | `Enter a valid amount` / invalid credit limit after Save | Text retained; Save blocked later | N/A | `Form:178-204` | Product decision whether to auto-round, clear, or show immediate field error |
| 2D-11 | Currency locked from flow | Route `/wallets/new?currency=USD&lockCurrency=true` | Selector disabled, USD preselected, lock icon, lock helper shown; cannot change | `_lockedCurrency` parsed; `currencyLocked` true; `enabled: false`; helper `Currency locked for this transfer`; lock icon | Pass | Code Inspection Only | None | Cannot open picker | N/A | `Router:66-78`; `Form:168-176, 460-462, 514-541`; `Picker:32-46` | Locked creation path |
| 2D-12 | Currency prefilled but editable | Route with `currency=EUR` and lock false | EUR preselected; helper indicates prefilled for transfer; selector enabled | `_initialCurrency` used; `currencyLocked` false; helper `Currency prefilled for this transfer` | Pass | Code Inspection Only | None | User can change | N/A | `Router:66-78`; `Form:171-176, 514-541`; `Picker:129-133` | Initial-currency flow |
| 2D-13 | Invalid currency query parameter | `/wallets/new?currency=ZZZ&lockCurrency=true` | Expected likely invalid-query handling or safe fallback with clear state | Both `_lockedCurrency` and `_initialCurrency` return null; form falls back to app currency and lock is not applied (`lockedForFlow` false) | Needs clarification | Code Inspection Only | None | Silently editable fallback currency | N/A | `Router:66-78`; `Form:168-176, 123-128, 461-462` | Edge case; query params are not user-facing normally but deep links could trigger |
| 2D-14 | Invalid currency error mapping in form | Repository rejects currency error | Error should be visible to user; `_currencyError` exists | `_currencyError` state exists and is rendered, but `_pickCurrency` only clears it; `_save` failure general/duplicate/opening mapping does not set `_currencyError`; invalid currency impossible from picker, so normally unreachable | Pass (unreachable normal UI) | Code Inspection Only | If direct failure: general error fallback `Could not save wallet.` (not currency field) | Picker prevents invalid selection | Repo/DB reject bypass | `Form:75, 409, 428-447, 514-517`; `Repo:714-719` | Observation only; normal UI cannot submit invalid currency |
| 2D-15 | Currency selection retains decimal precision when switched back | Enter valid `12.34` USD -> KWD -> USD | Valid amount remains equivalent numeric value with exact minor units | KWD reparse produces 12340 -> input `12.340`; switching back USD parser accepts 2 fractional? `12.340` has 3 digits and fails USD parser, leaving `12.340`, then Save invalid | Needs clarification | Code Inspection Only | `Enter a valid amount` after switching back | Could reject previously valid value due trailing zero precision | N/A | `Form:188-195`; `Amount:27-29` | Edge case from 3-decimal -> 2-decimal round-trip; `minorUnitsToInput` always emits full 3 decimals for KWD, which exceeds 2-decimal parser limit when kept as text |

### 2E — Wallet type validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2E-01 | Default wallet type | Open create form | Preselect Cash | `_type = WalletType.cash` initialized; dropdown value cash | Pass | Code Inspection Only | None | Accepts | DB accepts `cash` | `Form:66, 488-512`; widget test default created wallet uses cash | No explicit assertion on stored type in creation widget test |
| 2E-02 | All wallet types listed | Open type dropdown | All 8 types shown: Cash, Bank, UPI, Credit card, Debit card, Savings, Investment, Custom | Dropdown builds from `WalletType.values` with labels; enum has 8 values | Pass | Code Inspection Only | None | Selection constrained | DB CHECK allows all 8 | `Model:6-23`; `Form:488-496`; `wallet_visuals.dart:22-31`; `Schema:46-49` | Labels from `FinanceStrings` |
| 2E-03 | Cash asset type | Type Cash, opening >= 0 | Asset classification; stored `cash`; nonnegative opening | `isLiability` false; UI hides credit limit; repo normalizes credit limit to 0; DB accepts | Pass | Executed + Code Inspection | None | Valid | DB type check and asset opening check | `Model:6-23, 19`; `Form:357-373, 565-584`; `Repo:720-724, 744`; `Schema:46-51` | Cash path exercised by default creation |
| 2E-04 | Bank asset type | Type Bank, opening `100000` minor units | Asset classification; stored `bank` | `isLiability` false; existing tests create bank frequently; repo/UI treat as asset | Pass | Executed + Code Inspection | None | Valid | DB checks apply | `Model:19`; repo test `:113-151`; credit card test helper default bank | Executed via repo tests |
| 2E-05 | UPI asset type | Type UPI, opening >= 0 | Stored `upi`, asset | Enum mapped to `upi`; only credit card is liability | Pass | Code Inspection Only | None | Valid | DB allows `upi` | `Model:9, 19`; `Schema:46-49`; `Form:488-512` | No type-specific validation beyond liability |
| 2E-06 | Debit card asset type | Type Debit card, opening >= 0 | Stored `debit_card`, asset (no credit limit) | Only `creditCard` is liability; debit card hides credit limit | Pass | Code Inspection Only | None | Valid | DB allows `debit_card` | `Model:13, 19`; `Schema:46-49`; `Form:565-584` | Correctly not treated as liability |
| 2E-07 | Savings asset type | Type Savings, opening >= 0 | Stored `savings`, asset | Existing credit card test creates savings and checks credit limit normalized to 0 | Pass | Executed + Code Inspection | None | Valid | DB allows `savings` | `Model:10, 19`; credit card test `:236-244` | Executed normalization check |
| 2E-08 | Investment asset type | Type Investment, opening >= 0 | Stored `investment`, asset | Enum mapping and asset logic | Pass | Code Inspection Only | None | Valid | DB allows `investment` | `Model:11, 19`; `Schema:46-49` | Same path as other assets |
| 2E-09 | Custom asset type | Type Custom, opening >= 0 | Stored `custom`, asset | Enum mapping and asset logic | Pass | Code Inspection Only | None | Valid | DB allows `custom` | `Model:14, 19`; `Schema:46-49` | Same path as other assets |
| 2E-10 | Credit card type classification | Select Credit card | Liability treatment; credit-limit field appears; negative opening allowed; credit_limit >0 required in UI | `WalletType.creditCard.isLiability` true; only type showing limit field and allowing signed opening | Pass | Executed + Code Inspection | None | Fields switch correctly | DB `credit_card` permits negative opening | `Model:12, 19`; `Form:357-373, 550-584`; `Schema:46-51` | Detailed cases in 2F |
| 2E-11 | Switch credit card to asset type | Enter credit limit, change type to Cash/Bank | Hide credit-limit field and clear its value; clear errors | Handler sets `_type`, clears opening/credit-limit errors, and calls `_creditLimitController.clear()` when `!isLiability` | Pass | Code Inspection Only | Error cleared | Credit limit removed from payload | N/A | `Form:501-510` | Opening balance text is not cleared or rewritten |
| 2E-12 | Asset type to credit card switch | Enter opening `-100` rejected as asset, then switch to credit card | Type changes; credit limit appears; opening validation re-evaluated on Save as liability | Handler sets type and clears errors; opening controller text remains; parser allows negative on next Save | Pass | Code Inspection Only | Previous errors cleared; next Save revalidates | User must enter credit limit | N/A | `Form:501-510, 357-373` | No automatic submit |
| 2E-13 | Non-credit card sent with a positive credit limit | `type: savings`, `creditLimit: 50000` | Limit normalized to 0 for non-liability | Existing credit card repository test expects `creditLimit == 0` | Pass | Executed | None | Field not shown in UI | Stores 0 | `Repo:744`; credit card test `:236-244` | Executed |
| 2E-14 | Non-credit card sent with negative opening | `type: bank`, `openingBalance: -100` | Reject | Repository rejects; DB CHECK also rejects | Pass | Executed | `Opening balance cannot be negative for this wallet type.` | N/A (repo call) | DB CHECK rejects | `Repo:720-724`; `Schema:50-51`; repo test `:133-136`; schema test `:155-166` | Executed at repo and DB |
| 2E-15 | Invalid wallet type inserted directly into DB | `type = 'crypto'` | Reject | DB enum CHECK rejects unknown values | Pass | Code Inspection Only | SQLite CHECK failure | N/A | `CHECK (type IN (...8 values...))` | `Schema:46-49` | Existing schema test may not explicitly cover invalid type; constraint inspected |
| 2E-16 | Include-in-total toggle | Default; toggle off before save | Stored `include_in_total = 0`; summary excludes asset wallet if not included | Switch binds `_includeInTotal`; model maps bool to 1/0; summary uses flag for assets | Pass | Executed + Code Inspection | None | Toggle works | DB CHECK 0/1 | `Form:667-685`; `Model:58, 134`; `wallet_summary.dart`; finance math/summary tests | Summary behavior tested; create-form switch test not present |
| 2E-17 | New wallet activation state | Create new wallet | `is_active = 1`; no active toggle on create | `_save` passes `isActive: _existing?.isActive ?? true`; only existing edit preserves value | Pass | Code Inspection Only | None | No control to deactivate during creation | DB CHECK 0/1 | `Form:400`; `Model:40, 135`; `Schema:59` | Deactivation is available after creation |

### 2F — Credit card validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2F-01 | Credit-limit field visibility | Select Credit card vs any asset type | Field present only for liability/credit card | `if (_type.isLiability)` renders field with key `wallet-credit-limit-field`; hidden for all others | Pass | Code Inspection Only | N/A | N/A | N/A | `Form:565-584`; `Model:19` | Exact visibility mirrored in code |
| 2F-02 | Empty credit limit on credit card | Opening `0`, credit limit empty, save | Reject with required message | `creditLimitText.isEmpty` sets required error and returns before repository | Pass | Code Inspection Only | `Enter a credit limit for the credit card` | Blocks save | No insert | `Form:357-373, 375-387`; `Strings:235` | No existing widget test found for empty card limit |
| 2F-03 | Whitespace-only credit limit | Credit limit `"   "`, save | Trim to empty and reject as required | `.trim()` before empty check | Pass | Code Inspection Only | `Enter a credit limit for the credit card` | Blocks save | No insert | `Form:359-361` | Same as empty |
| 2F-04 | Zero credit limit in UI | Credit limit `0` or `0.00`, save | Reject with greater-than-zero message | Parser returns 0; condition `parsedLimit == null` or `parsedLimit <= 0` triggers | Pass | Code Inspection Only | `Enter a valid credit limit greater than zero` | Blocks save | UI prevents insert | `Form:363-369`; `Strings:237-238` | Matches UI requirement |
| 2F-05 | Negative credit limit in UI | Credit limit `-100`, save | Reject; must be greater than zero | Parser called without `allowNegative` returns null -> invalid greater-than-zero message | Pass | Executed + Code Inspection | `Enter a valid credit limit greater than zero` | Blocks save | UI prevents insert | `Form:363-369`; `Amount:17-19`; parser negative test | Parser negative behavior executed |
| 2F-06 | Malformed credit limit in UI | `abc`, `.5`, `1.234` in 2-decimal currency | Reject invalid | Parser returns null; `<= 0` validation fails | Pass | Executed + Code Inspection | `Enter a valid credit limit greater than zero` | Blocks save | UI prevents insert | `Form:363-369`; `Amount:25-32`; amount lock tests | Parser malformed/precision cases executed |
| 2F-07 | Credit limit decimal precision matches wallet currency | Limit `12.34` INR -> 1234; `1.2345` KWD -> invalid (4 digits >3) | Parse exactly per currency decimals; no float rounding | Same parser/currency precision as opening balance; valid values format in minor units | Pass | Executed + Code Inspection | `Enter a valid credit limit greater than zero` when invalid | Valid limits accepted; excess fraction rejected | Stores integer minor units | `Form:363-370`; `Amount:7-44`; parser lock tests `:69-74` | Formatting helper uses currency decimals |
| 2F-08 | Valid positive credit limit | Credit card limit `100000` minor units | Accepted and stored | Existing credit card test creates card with limit and checks available credit | Pass | Executed | None | Accepts | `credit_limit >= 0` passes | `Form:363-370, 394`; `Repo:729-735`; credit card test `:116-135` | Executed |
| 2F-09 | Credit card default/zero opening with limit | Opening `0`, limit `1000` | Outstanding 0; available = limit | Existing card test verifies liability balance 0 and available 100000 | Pass | Executed | None | Accepts | Stores opening 0 | `Form:343-345`; `Math:103-109`; credit card test `:130-137` | Executed calculation |
| 2F-10 | Negative credit-card opening balance | Opening `-25000` micro/minor units | Allowed as credit/negative outstanding; available can exceed limit | Repository test stores `-25000`; finance math supports negative outstanding; UI note explains negative/positive allowed | Pass | Executed + Code Inspection | None | Accepts | DB allows negative for `credit_card` | `Form:346-350, 550-554`; `Repo:198-206`; repo test `:138-145`; math lock test `:106-121` | Intended behavior |
| 2F-11 | Over-limit credit card opening balance | Limit `700000`, opening `900000` | Allowed; outstanding 900000, available negative -200000, over-limit true; utilization > 100% | Existing credit card test asserts available `-200000`, utilization ~128.57%, `isCreditOverLimit` true | Pass | Executed | None | Accepts (no over-limit block) | Allowed | `Repo:198-206`; `Math:103-166`; credit card test `:152-177` | Intentional per repo comment; not validation failure |
| 2F-12 | Credit card with zero limit sent directly to repository | `type: credit_card`, `creditLimit: 0` | Expected consistent with UI: reject because card limit must be greater than zero | Repository only rejects `< 0`; existing repo test creates credit card without limit (default 0) successfully; repo create card in other tests with limit too | Fail | Executed (repo test creates card with default 0) + Code Inspection | None | N/A (bypasses form) | DB also allows 0 | `Repo:729-735, 744`; `Form:367-368`; repo test `:138-145`; credit card tests helper defaults but explicit limits mostly used | **Validation mismatch:** UI requires >0, backend/DB allow 0 |
| 2F-13 | Credit card with zero limit inserted directly into SQLite | `type='credit_card'`, `credit_limit=0` | Expected consistent with UI requirement: reject | SQLite `CHECK (credit_limit >= 0)` allows 0 | Fail | Code Inspection Only | None | N/A | **No positive-limit check** | `Schema:56` | **Missing DB constraint / business-rule mismatch** |
| 2F-14 | Negative credit limit sent directly to repository | `type: credit_card`, `creditLimit: -1` | Reject with explicit negative-limit error | Existing credit card test expects `WalletValidationException`; `_prepareWallet` rejects | Pass | Executed | `Credit limit cannot be negative.` | N/A | DB would also reject | `Repo:729-731`; credit card test `:226-232` | Executed backend protection |
| 2F-15 | Negative credit limit inserted directly into SQLite | `credit_limit = -1` | Reject | `CHECK (credit_limit >= 0)` exists | Pass | Code Inspection Only | SQLite CHECK failure | N/A | `CHECK (credit_limit >= 0)` | `Schema:56` | Constraint exists; no explicit wallet negative-limit schema test found |
| 2F-16 | Non-credit-card limit normalization | Savings with `creditLimit: 50000` | Store 0 and hide field | Existing repo test expects normalized 0 | Pass | Executed | None | UI hides field | Stores 0 | `Repo:744`; credit card test `:236-244` | Executed |
| 2F-17 | Credit card available-credit overflow safety | Extreme limit/opening near 64-bit bounds | Reject overflow rather than wrap derived available credit | `_validateOpeningBalance` calls `safeInt(resulting)` and `safeInt(BigInt.from(creditLimit) - resulting, label: 'Available credit')`; throws `FinancialOverflowException` and transaction rolls back | Pass | Code Inspection Only | E.g. `Available credit is outside the supported range.` shown as general form error | N/A after repository failure | No insert | `Repo:198-206`; `Math:19-32, 103-109`; `Form:428-447` | Good derived-value guard; parser overflow bug still occurs earlier (2C-17) |
| 2F-18 | Credit card summary aggregation with active cards | Active cards limit 700000/600000, inactive card 1000000 | Active cards once; inactive excluded; liability/limit totals per currency; over-limit flags correct | Existing credit card test asserts active totals, utilization, over-limit false across aggregate | Pass | Executed | None | N/A | N/A (derived view/summary) | `currency_summary` repo/view; credit card test `:152-214`; `Math:16-166` | Executed |
| 2F-19 | Credit card minimum limit rounding | Small positive decimal below 1 minor unit (e.g. `0.001` in USD) | Reject because fraction exceeds currency precision / not representable | Parser fraction length > 2 returns null -> invalid greater-than-zero message | Pass | Executed + Code Inspection | `Enter a valid credit limit greater than zero` | Blocks save | No insert | `Form:363-369`; `Amount:27-29`; parser precision test | Prevented by parser |
| 2F-20 | Credit card zero/negative limit summary behavior if bypassed | Backend-created card with limit 0 and positive outstanding | Expected? Should be impossible under UI rule, but backend allows it | `creditCardUtilization` returns 0 if limit <= 0; `creditCardOverLimit` returns outstanding > 0; summary may show 0% utilization and over-limit true | Needs clarification | Code Inspection Only | None | N/A | Allowed | `Math:111-119, 159-166`; `Repo:729-735`; `Schema:56` | Consequence of 2F-12/13 mismatch; confirm policy or enforce >0 everywhere |

### 2G — Description validation

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2G-01 | Omit description | Empty description | Optional; stored NULL | `_save` sends null when trimmed description empty; column nullable | Pass | Code Inspection Only | None | Accepts | `description TEXT` nullable | `Form:329, 340, 398`; `Repo:736-739`; `Schema:55` | Optional field label `Optional (Description)` |
| 2G-02 | Whitespace-only description | `"   "` | Trim to empty and store NULL | Form trims -> `description.isEmpty ? null`; repository also trims and maps empty to null | Pass | Code Inspection Only | None | Accepts | Nullable | `Form:329, 398`; `Repo:736-739` | Consistent both layers |
| 2G-03 | Valid description with surrounding whitespace | `"  Primary account  "` | Trim and store `Primary account` | Same `_prepareWallet` used by create/update trims description; repo update test asserts trimmed value | Pass | Executed + Code Inspection | None | Accepts | Stores trimmed text | `Form:329, 398`; `Repo:736-739`; repo test `:157, 167, 178` | Trimming path exercised via update; create shares method |
| 2G-04 | Description at 200-character boundary | Exactly 200 chars | Accepted and stored | Widget test enters 201 chars -> capped at 200, saves, asserts stored 200 chars | Pass | Executed | None | Accepts 200; truncates 201st | No length check; stores 200 | `Model:82`; `Form:340-341, 591-592`; widget test `:512-535` | Executed boundary effectively |
| 2G-05 | Description over 200 characters typed/pasted in UI | 201+ chars | Capped at 200 by maxLength | Existing widget test verifies controller length becomes 200 | Pass | Executed | None | Truncates input | Stores truncated 200 | `Form:591-592`; widget test `:521-530` | Executed |
| 2G-06 | Description over 200 reaching `_save` validation | Controller text length > 200 programmatically | Reject with description-too-long message | `_save` checks `description.length > 200` and sets `_descriptionError`; field displays it | Pass | Code Inspection Only | `Description cannot exceed 200 characters` | Blocks save | No DB check | `Form:340-341, 375-385, 590`; `Strings` via `AppStrings:90` | Normal UI cannot reach due maxLength; branch exists |
| 2G-07 | Description over 200 sent directly to repository | 201-character description to `WalletRepository.create` | Expected per shared `Wallet.maxDescriptionLength`: reject | Repository only trims and stores; no max length check | Fail | Code Inspection Only | None | N/A (bypasses form) | No DB check | `Model:82`; `Repo:736-744`; `Schema:55` | **Missing backend validation**; inconsistent with UI rule |
| 2G-08 | Description over 200 inserted directly into SQLite | 201+ char description | Expected consistent maximum enforcement | SQLite accepts arbitrary TEXT; unlike some other tables, `wallets.description` has no length CHECK | Fail | Code Inspection Only | None | N/A | **No description length constraint** | `Schema:43-64` | **Missing DB constraint** |
| 2G-09 | Multiline description | Text with line breaks up to 200 chars | Preserved as multiline up to 3 visible lines; trimmed outer whitespace | TextField `maxLines: 3`; no sanitization beyond trim; `length` counts newlines; stored text preserved | Pass | Code Inspection Only | None | Accepts | Stores text | `Form:586-599`; `Repo:736-739` | Multiline allowed |
| 2G-10 | Description error clears on editing | Trigger >200 validation, then modify text | Error clears on change | `onChanged` sets `_descriptionError = null` when non-null | Pass | Code Inspection Only | Error disappears | Clears inline error | N/A | `Form:595-598` | Same inline pattern as other fields |
| 2G-11 | Description does not affect balances/totals | Any description value | Pure metadata; not used in balance/summary formulas | Description not referenced in balance, summary, or ledger calculations | Pass | Code Inspection Only | None | N/A | Column only | `Model`; `Repo` balance/summary methods; `Schema:1038-1104` | Correct metadata separation |

### 2H — Submission, error handling, and database behavior

| ID | Scenario | Input data | Expected behavior (existing rule) | Actual behavior | Status | Evidence | Error message | Frontend validation result | Database protection | Implementation location | Observations |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2H-01 | Build wallet model with generated id/timestamps | Valid form fields, save | UUID id, current timestamps, `deleted_at` null, `is_active` true, booleans mapped 0/1 | Form builds `Wallet` with id/timestamps auto; model `toMap` converts booleans; repository returns prepared wallet | Pass | Executed + Code Inspection | None | Valid | UUID GLOB/NOT NULL fields | `Form:389-404`; `Model:28-46, 124-139`; `Repo:119-127` | Model generation inspected; repo tests persist created wallet |
| 2H-02 | Successful save transaction and UI refresh | Valid new wallet | Insert committed; cubit reloads; form pops id; caller refreshes | Repository transaction inserts; cubit `_mutate` reloads; `_save` pops id; list/overview refresh | Pass | Executed | None | Save succeeds | Insert committed | `Repo:119-127`; `Cubit:89-90, 162-168`; `Form:417-425`; widget tests `:479-510` and overview add test | Executed end-to-end in widget tests |
| 2H-03 | Duplicate-name repository failure rollback and UI mapping | Existing name; submit duplicate | Repository throws; transaction leaves no new row; form shows error under name field | Repository query throws before insert; transaction rolls back; form checks `already exists` fragment and sets `_nameError` | Pass | Executed + Code Inspection | `A wallet named "<name>" already exists.` | Save blocked; inline name error | No DB uniqueness constraint | `Repo:748-761`; `Form:428-444`; repo/cubit duplicate tests | Backend failure and mapping inspected; direct DB duplicate gap is 2B-13 |
| 2H-04 | Invalid currency repository failure rollback | Invalid `ZZZ` code | Throws before insert; no wallet persisted | `_prepareWallet` throws before transaction; none inserted | Pass | Executed | `Currency "ZZZ" is not a valid ISO 4217 code.` | Form normally prevents; general error if bypassed | DB also rejects | `Repo:119-124, 714-719`; repo test `:129-132` | Atomic pre-insert validation |
| 2H-05 | Negative asset opening repository failure rollback | Asset negative opening | Throws before insert; no wallet persisted | `_prepareWallet` throws before transaction; existing repo test passes | Pass | Executed | `Opening balance cannot be negative for this wallet type.` | Form normally prevents | DB also rejects | `Repo:119-124, 720-724`; repo test `:133-136` | Atomic pre-insert validation |
| 2H-06 | Frontend validation blocks repository call | Invalid name/opening/limit/description | No `WalletCubit.create` call when field errors exist | `_save` checks errors and returns before constructing/calling cubit | Pass | Executed + Code Inspection | Field-specific messages | Blocks save | No insert | `Form:326-387` | Empty-name widget test verifies block; general path inspected |
| 2H-07 | Save button disabled/loading during in-flight request | Tap Save once; wait for async create | Button shows loading, disabled; duplicate tap ignored | `_saving=true` set before await; button `onPressed: _saving ? null : _save`; `_save` guards at top | Pass | Code Inspection Only | None | Prevents double submit | Single insert expected | `Form:326-327, 406-407, 691-695` | No wallet creation double-tap test found |
| 2H-08 | Unexpected repository error shown as general error | Repository/cubit failure not duplicate/opening | Save fails; form displays message in `AppFormError`, stays on form, `_saving` reset | `message` from state or fallback; sets `_generalError`; `_saving=false`; then refreshes cubit on `WalletError` | Pass | Executed + Code Inspection | Actual message or `Could not save wallet.` | Save blocked; general error shown | No insert if failure pre-insert | `Cubit:162-172`; `Form:428-451`; `Strings:210`; cubit error test `:144-158` | Cubit error transacted; form rendering inspected |
| 2H-09 | Duplicate error mapped specifically to name field | Repository throws error containing `already exists` | `_nameError` set instead of general error | `isDuplicate = message.toLowerCase().contains('already exists')`; sets `_nameError` | Pass | Executed + Code Inspection | Duplicate message under name field | Server error displayed at field | N/A | `Form:431-443`; `Strings:240` | Logic inspected; cubit error message verified |
| 2H-10 | Opening-balance-too-low exception mapping | Repository throws `WalletOpeningBalanceException` during edit with history | Dedicated opening error with formatted minimum | Code maps cause to `Opening balance is too low. Minimum permitted opening balance is <amount>.`; unreachable on create because no history exists yet | Not applicable (for creation) | Code Inspection Only | Formatted minimum message | Dedicated field error on edit | Not creation path | `Form:434-444`; `Strings:174-176`; `Repo:212-218`; `wallet_history.dart:71-89` | Included for completeness of submission error mapping; edit is out of scope |
| 2H-11 | Cubit recovery after failed create | Repository failure emits `WalletError`; form calls refresh | Cubit reloads cleanly; form retains entered values/errors | `_save` awaits `cubit.refresh()` when state is `WalletError`; form remains mounted with controllers/errors | Pass | Code Inspection Only | Field/general error remains | User can correct and retry | No insert | `Form:449-451`; `Cubit:33-39, 62-86` | Refresh can emit loaded state; form still shows local error |
| 2H-12 | Invalid UUID direct DB insert | Non-UUID id, e.g. `bad-id` | Reject | DB check requires length 36 and UUID GLOB | Pass | Code Inspection Only | SQLite CHECK failure | N/A | `_uuidCheck('id')` on PK | `Schema:8-11, 44` | Constraint inspected |
| 2H-13 | Missing required timestamps direct DB insert | Omit `created_at` or `updated_at` | Reject | Both columns `NOT NULL` with no default | Pass | Code Inspection Only | SQLite NOT NULL failure | N/A | `NOT NULL` on timestamps | `Schema:60-61` | Constraint inspected |
| 2H-14 | Nullable optional metadata direct insert | Omit icon/color/description/deleted_at | Accepted; stored NULL | Columns nullable, no NOT NULL | Pass | Code Inspection Only | None | N/A | Nullable columns | `Schema:53-55, 62` | Required only for optional metadata |
| 2H-15 | Boolean columns with invalid integer | `include_in_total = 2` or `is_active = -1` | Reject | CHECK `IN (0,1)` on both | Pass | Code Inspection Only | SQLite CHECK failure | N/A | Boolean checks | `Schema:57-59` | Constraint inspected |
| 2H-16 | Transaction rollback if insert constraint fails | Valid pre-checks but insert fails (e.g. direct weird data/constraint race) | No partial wallet row persists | Repository wraps check+insert in one transaction; exception aborts/rolls back transaction | Pass | Code Inspection Only | Error propagates to cubit/form | Save fails | Single table insert; transaction atomic | `Repo:119-127`; `Cubit:162-172` | Atomic repository operation |
| 2H-17 | Real device/disk persistence and native keyboard paste behavior | Create wallet on physical Android/iOS device backed by on-disk SQLite | Persist across app restart; native paste/keyboard behaves as modeled | Not tested; audit intentionally used isolated in-memory SQLite and did not touch production data | Not Tested | Not Tested | N/A | N/A | Same schema expected | `AppDatabase` production path not exercised | Not tested because a real persistent DB write is outside the isolated read-only audit scope |
| 2H-18 | Concurrent duplicate-name submissions across separate DB connections/processes | Two clients bypass single app connection and insert same name simultaneously | Expected DB-level guarantee prevents duplicates | Repository `_ensureUniqueName` is check-then-insert; no DB unique index, so separate connections/processes could both succeed | Fail | Code Inspection Only | None | N/A | **No DB unique constraint/index** | `Repo:119-127, 748-761`; `Schema:43-64, 986-1032` | Related to 2B-13; single-connection app typically serializes transactions, but DB does not guarantee invariant |
| 2H-19 | Existing wallet balance consistency tests | Combined wallet test folder run | Test setup should isolate default category names | 4 failures occur before wallet assertions because test tries to create `Food`/`Salary` categories colliding with seeded default categories | Not applicable to creation | Executed | `A category with this name already exists at this level.` | N/A | N/A | `test/features/wallets/wallet_balance_consistency_test.dart:55-56, 108-117, 154-158, 178-190, 410-414, 504-507` | Pre-existing test-fixture issue; not a wallet creation defect. Clean wallet suite 188/188 passes. |

---

## 6. Findings detail

### 6.1 Failed test records (9)

1. **2C-17 — Numeric parser overflow/wrap (highest impact).**  
   A user can paste an amount that passes form validation but is stored as a different value on a credit card, and an asset gets a misleading error. See Section 6.2 for the confirmed arithmetic wrap.
2. **2B-10 — Repository accepts names longer than 30 characters.**  
   The UI uses `Wallet.maxNameLength = 30` and both `maxLength` and `_save` validation, but `WalletRepository._prepareWallet` only checks empty after trimming. A caller using the repository directly (or any future non-UI entry point) can persist a 31+ character name. This is a data-integrity inconsistency and could cause UI overflow/layout issues elsewhere.
3. **2B-11 — SQLite accepts names longer than 30 characters.**  
   `wallets.name` only has `CHECK (length(trim(name)) > 0)`. There is no upper bound. Direct DB writes, migrations, backups/imports, or future code paths can bypass the UI limit.
4. **2B-13 and 2H-18 — SQLite accepts duplicate active wallet names / concurrent duplicate submissions.**  
   Uniqueness exists only in repository code and only inside the create/update transaction. There is no unique or partial unique index (`deleted_at IS NULL` and case-insensitive/trimmed comparison). This is defense-in-depth and concurrency/import risk; separate connections or processes could both pass the application check and insert duplicates.
5. **2F-12 — Repository accepts credit cards with zero credit limit.**  
   The UI explicitly rejects `<= 0` with "Enter a valid credit limit greater than zero". The repository only rejects values `< 0`, and an existing repository test creates a credit card with the default limit `0`, proving the mismatch.
6. **2F-13 — SQLite accepts credit cards with zero credit limit.**  
   The schema only checks `credit_limit >= 0`, regardless of type. A credit card with limit 0 and positive outstanding is representable, yielding 0% utilization by formula and over-limit true, which conflicts with the UI rule and can produce odd summaries.
7. **2G-07 — Repository accepts descriptions longer than 200 characters.**  
   Form caps at 200, but repository stores arbitrary length, and `Schema` has no length check.
8. **2G-08 — SQLite accepts descriptions longer than 200 characters.**  
   No `length(description) <= 200` CHECK. Unlike categories/other tables, wallet description integrity relies solely on the form.

These map to 9 failed records: **2B-10, 2B-11, 2B-13, 2C-17, 2F-12, 2F-13, 2G-07, 2G-08, 2H-18**. The `2C-20` display-precision observation is marked Needs clarification rather than Fail because no maximum supported amount is defined.

### 6.2 Confirmed incorrect behaviors

- **Overflow wraps before range validation** (`Amount:31-43`, `Form:346-355`, `Repo:725-728`).  
  The arithmetic probe confirmed that for `whole = 92233720368547758`, `factor = 100`, `fraction = 99`, Dart evaluates `whole * factor + 99` as `-9223372036854775717`. Applied to `parseAmountToMinorUnits`, a value near the signed 64-bit limit can become a small negative number. Because credit cards allow negative opening balances, the form and repository accept the wrapped result if the available-credit check remains in range. Example: USD input `9223372036854775807.00` produces `whole * 100 = -100` and stores `-100` minor units (`-$1.00`) on a credit card. On an asset wallet, the wrapped negative triggers the negative-asset error instead of "invalid/out of range", which is also incorrect feedback.
- **Negative-asset UI error message mismatch** (`Form:346-355`).  
  The parser is called with `allowNegative: _type.isLiability`, which is `false` for asset wallets. A typed `-100` returns `null` from the parser, so `_save` enters the `openingBalance == null` branch and shows `Enter a valid amount`. The next branch intended to show `Opening balance cannot be negative for this wallet type` cannot be reached for normal negative input (only via the overflow wrap path). The repository and DB still correctly reject negative asset opening.
- **Backend/UI validation mismatch for credit-card limit** (`Form:367-368` vs `Repo:729-735`, `Schema:56`).  
  UI blocks zero; repository/DB allow zero. Existing repository behavior therefore does not enforce an explicit product rule shown to users.
- **Length limits not enforced below the form** (`Model:81-82`, `Form:337-341` vs `Repo:709-746`, `Schema:43-64`).  
  Direct repository/DB callers can persist values the product UI treats as invalid.
- **No DB uniqueness enforcement** (`Schema:43-64, 986-1032` vs `Repo:748-761`).  
  The application-level duplicate check is present and works for normal sequential UI use, but the invariant is not guaranteed by storage.

### 6.3 Missing validations

| Missing validation | Where it should normally be enforced | Current impact |
|---|---|---|
| Max wallet-name length (30) | Repository and DB | Overlong names accepted via non-UI paths |
| Max description length (200) | Repository and DB | Overlong descriptions accepted via non-UI paths |
| Active wallet-name uniqueness | DB (partial unique index for active/deleted-null rows) | Duplicates possible via direct DB, imports, or concurrent connections |
| Credit-card `credit_limit > 0` | Repository and DB (type-conditional check) | Zero-limit card possible outside UI; confusing over-limit/utilization behavior |
| Exact decimal overflow/range check during parsing | Parser before multiplication/`toInt` | Wrapped amount can be accepted and persisted (confirmed) |
| Icon/color allow-list | Repository/DB (optional hardening) | Arbitrary strings can be stored via non-UI callers; UI only writes known values |
| Dirty-state guard on back/cancel | Form/UI (UX decision, not data integrity) | User can lose typed input without warning |
| Currency-switch precision handling | Form (UX decision) | Invalid text remains until Save; no FX conversion is implied |

### 6.4 Database-level protections present

- `id` must be a 36-character UUID-pattern string (`Schema:8-11, 44`).
- `name` must be non-empty after `trim` (`Schema:45`, executed schema test).
- `type` restricted to the 8 supported values (`Schema:46-49`).
- `opening_balance` must be non-negative for every type except `credit_card` (`Schema:50-51`, executed schema test).
- `currency_code` restricted to the 153 ISO 4217 codes shared with the picker (`Schema:15-19, 52`, executed schema test).
- `credit_limit` must be `>= 0` (`Schema:56`).
- `include_in_total` and `is_active` restricted to `0` or `1` (`Schema:57-59`).
- `created_at` and `updated_at` are required (`Schema:60-61`).
- `v_wallet_balances` derives asset/liability balances and available credit consistently with `FinanceMath` (`Schema:1038-1104`).
- Repository transactions ensure check + insert is atomic and failures roll back (`Repo:119-127`).
- Repository `safeInt` guards opening balance, credit limit, resulting balance, and available credit (`Repo:725-735, 198-211`; `Math:19-32`).

### 6.5 Potential calculation and edge-case problems

1. **Integer wrap in amount parser** (confirmed above) — highest priority.
2. **Display precision for very large stored integers:** `formatMinorUnits` converts `int` to `double` via division before `Currency.format`/`NumberFormat` (`Amount:47-50`). Stored values above about `2^53` can lose minor-unit precision in display. Backend allows up to 64-bit integer; no product cap was found.
3. **Zero-limit credit card via backend:** `creditCardUtilization` returns 0 for limit <= 0; `creditCardOverLimit` reports over-limit when outstanding > 0 (`Math:111-119, 159-166`). Combined with repository/DB acceptance of 0, bypassed cards can display 0% utilization while over-limit.
4. **Currency precision conversion edge case:** KWD `1.234` formats input via `minorUnitsToInput` as `1.234`; switching to USD (2 decimals) leaves `1.234` unparseable, and switching back may not repair it without retyping. Currency switching reinterprets numbers by text, not FX conversion (`Form:178-204`).
5. **Whitespace-only opening balance silently becomes 0** instead of showing an input error (`Form:343-345`). This is consistent with blank defaulting to 0 but is a UX edge case.
6. **Valid large negative/over-limit credit card balances are intentionally allowed** and covered by existing tests; they are not defects. The report distinguishes these from the parser overflow issue.
7. **Account totals/summary use BigInt accumulation and `safeInt`** (`wallet_summary.dart`), which protects aggregate arithmetic; creation inherits these protections.
8. **Main-thread/UI no validation for duplicate name before submit:** user only learns after save attempt; acceptable but could be improved. Repository transaction check prevents normal UI duplicates.
9. **Error mapping for currency field unreachable:** `_currencyError` exists but is not populated by `_save` failure handling; picker prevents invalid selection, so only bypassed repository calls see currency errors as general errors.
10. **Icon/color persistence not constrained** beyond UI picker; direct repository calls can store arbitrary strings, though they do not affect financial calculations.

---

## 7. Recommendations (not implemented; separate from existing behavior)

> These are recommendations only. They were **not** applied. Per repository rule `AGENTS.md`, if implemented before release, schema changes belong in `database_schema_v1.dart`; after release, a new schema version + migration is required. No schema/business/UI changes were made during this audit.

1. **Harden amount parsing**
   - Parse whole/fraction with `BigInt` (or check bounds before multiplication) and reject values that exceed SQLite's signed 64-bit range.
   - Return a distinct invalid/out-of-range result; ensure UI shows `Enter a valid amount` for out-of-range and `Opening balance cannot be negative for this wallet type` only for an actual negative input on asset wallets.
   - Add tests for values at and just over 64-bit max with 0/2/3-decimal currencies, including pasted credit-card inputs.

2. **Unify validation across UI, repository, and database**
   - Enforce name `1..30` and description `<= 200` in `WalletRepository._prepareWallet` too, using shared constants (`Wallet.maxNameLength`, `Wallet.maxDescriptionLength`).
   - Decide and enforce credit-card limit policy consistently: if `> 0` is required (as UI states), reject zero in repository and add a type-conditional DB CHECK (`type <> 'credit_card' OR credit_limit > 0`) or equivalent.
   - If zero-limit cards are intentionally valid, update UI/strings/tests accordingly; currently the two layers disagree.

3. **Add database-level uniqueness appropriate to active wallets**
   - A partial unique index on normalized active names (for example `lower(trim(name)) WHERE deleted_at IS NULL`) would protect imports, direct inserts, and concurrent connections. Confirm soft-delete reuse semantics before choosing index shape.
   - Add repository/DB tests for duplicate inserts and reuse after delete.

4. **Align asset negative opening error messaging**
   - Either parse with sign detection first to distinguish malformed input from negative asset input, or check negative text/sign separately so the dedicated negative message is used for typed negative numbers on assets.

5. **Clarify currency-switch behavior**
   - Decide whether switching currency should clear/reformat incompatible amount text, keep text and show an immediate field error, or convert values (FX conversion is currently not performed, and reinterpreting numeric text can be confusing).
   - Consider formatting `minorUnitsToInput` in a way that avoids precision-roundtrip failures (e.g., trim trailing zeros when switching to a lower-precision currency) or handle reparse by normalized minor units.

6. **Define supported amount range consistent with display/calculation**
   - If balances near int64 limits are not realistically supported, cap input to a safe upper bound below double precision loss and document that range; otherwise make formatting precision-safe for large integers.

7. **Optional UX improvements**
   - Add dirty-state confirmation when leaving a form with unsaved changes (or document current discard behavior).
   - Show duplicate-name feedback earlier if a fast local check is added, while retaining repository/DB enforcement.
   - Add wallet-form-specific tests for: all 7 asset types, empty/positive/over-limit credit-card creation through the form, exact 30/200 character boundaries, whitespace-only inputs, negative/overflow opening values, currency locking/prefill paths, rapid double-tap Save, duplicate error rendering, and DB direct-insert invariant checks.

8. **Separate unrelated test-fixture issue**
   - `wallet_balance_consistency_test.dart` has 4 setup failures caused by creating `Food`/`Salary` categories that collide with seeded defaults. This should be fixed in a separate test-maintenance task; it is not caused by wallet creation and does not affect the clean wallet suite's 188/188 pass result.

---

## 8. Matrix result counts

### 8.1 Records by section

| Section | Records |
|---|---:|
| 2A — Basic wallet creation | 11 |
| 2B — Wallet name validation | 16 |
| 2C — Opening balance validation | 20 |
| 2D — Currency validation | 15 |
| 2E — Wallet type validation | 17 |
| 2F — Credit card validation | 20 |
| 2G — Description validation | 11 |
| 2H — Submission and database behavior | 19 |
| **Total** | **129** |

### 8.2 Records by outcome

| Status | Count | Record IDs / notes |
|---|---:|---|
| Pass | 104 | Remaining passing records |
| Pass (existing behavior) | 4 | 2A-08, 2B-15, 2C-02, 2D-09 |
| Pass (inspection) | 1 | 2C-16 |
| Pass (rejection) with UX inconsistency | 1 | 2C-10 |
| Pass (unreachable normal UI) | 1 | 2D-14 |
| **Pass subtotal** | **111** | |
| Fail | 9 | 2B-10, 2B-11, 2B-13, 2C-17, 2F-12, 2F-13, 2G-07, 2G-08, 2H-18 |
| Needs clarification | 6 | 2B-14, 2C-20, 2D-10, 2D-13, 2D-15, 2F-20 |
| Not applicable | 2 | 2H-10, 2H-19 |
| Not Tested | 1 | 2H-17 |
| **Total** | **129** | |

### 8.3 Evidence types

| Evidence label | Count |
|---|---:|
| Executed | 33 |
| Executed + Code Inspection | 27 |
| Executed (comparison script) | 1 |
| Executed (repo test creates card with default 0) + Code Inspection | 1 |
| Code Inspection Only | 65 |
| Code Inspection Only + arithmetic probe (confirmed Dart 64-bit wrap) | 1 |
| Not Tested | 1 |
| **Total** | **129** |

---

## 9. Final audit conclusion

Wallet creation is functionally implemented end-to-end: normal UI entry points route to the form, defaults are sensible, common field validations block invalid input, repository validation and transaction rollback protect core invariants, SQLite enforces key structural constraints, and the clean wallet-related test suite passes completely (188/188) along with 21/21 safety lock tests.

The feature should **not** be considered fully hardened while the following remain open:

- confirmed numeric overflow/wrap in `parseAmountToMinorUnits` (can store a wrapped credit-card opening balance);
- missing repository/DB enforcement of name and description maximum lengths;
- missing DB-level uniqueness for active wallet names;
- credit-card zero-limit policy mismatch between UI and repository/DB;
- missing credit-card-positive-limit DB protection (related to the same policy mismatch).

These are documented here only; no fixes, schema changes, UI changes, or test-file additions were made.

*End of report.*
