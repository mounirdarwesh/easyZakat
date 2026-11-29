# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Instructions

- After building or changing something, run `flutter analyze` (it should report no issues).
- Commit messages in this repo use a bracketed tag: `[Feature]`, `[Fix]`, `[Refactor]`, `[Docs]`, `[Config]`, `[Localization]`, e.g. `[Fix] Show year labels in chart X-axis`.

## Overview

easyZakat is an offline-first Flutter app (Android, iOS, Windows, macOS, Linux) for tracking Zakat (2.5%) on income and wealth. Every income category and wealth asset has its own hawl (lunar year, 354 days by default, user-configurable). UI is localized in English and Arabic (RTL).

## Commands

```bash
flutter pub get                 # required before analyze/test on a fresh checkout
flutter analyze                 # lint (flutter_lints)
flutter test                    # all tests
flutter test test/widget_test.dart            # single file
flutter test --plain-name "paid lasts only"   # single test by name
flutter run -d windows          # or -d <device-id>
flutter gen-l10n                # regenerate localizations after editing .arb files
flutter build apk --release
flutter build windows --release
```

- There is no code generation step for providers: Riverpod providers are written by hand, and `build_runner` / `riverpod_generator` are not dependencies.
- Tests that touch the database use `test/test_database.dart`: a temporary database file opened through `DatabaseHelper.withPath` with the FFI factory. `test/migration_test.dart` seeds old schema versions and upgrades them; add a case there for every new schema version.
- In widget tests, database work only runs inside `tester.runAsync` (see `test/widget_test.dart` and `test/payment_flow_test.dart`).

## Architecture

Layers, top to bottom: `screens/` + `widgets/` → `providers/` (Riverpod) → `data/repositories/` → `data/database/database_helper.dart` (SQLite). `services/` holds pure calculation and export logic.

### Database (`lib/data/database/database_helper.dart`)

- `DatabaseHelper` holds all SQL for every table. `DatabaseHelper()` is the app-wide instance (file `zakat_tracker.db` in the app documents directory, FFI factory on desktop); `DatabaseHelper.withPath` is for tests.
- **Schema version is 7** (`DatabaseHelper.schemaVersion`). To change the schema: bump it, update `_createTables` (fresh installs), and add an `if (oldVersion < N)` step in `_upgradeTables`. Both paths must end in the same schema.
- Tables: `income_entries`, `income_history`, `wealth_entries`, `wealth_history`, `zakat_cycles`, `zakat_payments`, `settings` (single row, `id = 1`).
- Migration history: v2 wealth tables, v3 `auto_transfer_income_to_bank`, v4 `language_code`, v5 income redesigned from one-time entries to monthly categories, v6 rebuilds `income_history` and removes orphaned history rows, v7 adds zakat cycles and payments.
- Foreign keys are enforced (`PRAGMA foreign_keys = ON` in `onConfigure`), so deleting an entry deletes its history. `zakat_cycles` points at either entry table through `owner_type` + `owner_id` and has no foreign key, so `deleteEntry` / `deleteWealthEntry` delete the cycles themselves. Migrations run with them on: SQLite rewrites foreign keys that point at a table when it is renamed, so create child tables only after the parent has its final name.
- Multi-step writes go through `DatabaseHelper.transaction`. Every helper method takes an optional `txn`; inside a transaction pass it to every call, because a call without it waits on the transaction and deadlocks.
- Dates are stored as ISO 8601 strings, enums as `Currency.code` / enum names, booleans as 0/1.

### Income model: monthly categories, not individual entries

`IncomeEntry` is misleadingly named: since v5 it is a **monthly category** with an accumulating `currentBalance`. Each deposit is an `IncomeHistory` row (which carries the `EntryType`: salary, gift, ...).

- `EntriesRepository.addIncomeToMonth` looks up the category by `monthNumber` only (1-12, no year). If it holds money, the deposit is added and the hawl date is unchanged. If it is new, or was emptied by a transfer, the hawl starts at the deposit date.
- A history record with a negative amount is a transfer out to a bank account (`transferOut`).
- `monthName` is stored in English in the database; the UI shows `l10n.monthName(entry.monthNumber)`.

### Wealth model

`WealthEntry` is an asset with a current balance. `WealthRepository.updateBalance` writes a `WealthHistory` row (previous and new balance) and recalculates zakat. The entry's creation is not recorded in history.

### Zakat cycles, status and payment

- A **zakat cycle** (`ZakatCycle`, table `zakat_cycles`) is the zakat owed for one hawl of one income category or wealth asset. Its `zakatDue` is frozen from the balance on the hawl date; later deposits or balance changes count for the next hawl. `ZakatPayment` rows record what was paid towards it.
- `ZakatCyclesRepository` holds all cycle logic for both kinds of entry:
  - `rollForward` turns every hawl date that has been reached into a cycle (balance rebuilt from history) and moves the entry's `hawlDate` to the next anniversary: **previous hawl date plus `hawlDays`**, never the payment date. Both notifiers call it before loading their list.
  - `pay` applies an amount to the oldest unsettled cycle first and carries over; overpayment throws `ZakatPaymentException`. With no unsettled cycle it pays early: it creates the coming hawl's cycle from today's balance.
  - `deletePayment` reopens the cycle.
- So on an entry, `hawlDate` is always the **next** anniversary and `zakatAmount` is only an estimate (2.5% of the current balance). What is actually owed is `outstandingZakat`, from `cycles`.
- Entries carry their cycles: the repositories fill `cycles` in `getAllEntries` / `getEntry`; it is not a column. `DatabaseHelper.getAllEntries` returns entries without cycles.
- Status has one implementation, `ZakatCalculator.calculateStatus`, used through the `ZakatTrackable` mixin (`getStatus(now, reminderDays: ...)`). First match wins: unsettled cycle with payments → `partiallyPaid`; unsettled cycle → `due`; next hawl inside the reminder window → `soon`; a settled cycle exists → `paid`; else `notDue`. An entry with no balance does not become due, but a passed hawl stays owed.
- A cycle counts as settled when payments are within `ZakatCycle.tolerance` (0.01) of the amount due.
- `paid_at` on the entry tables is no longer read; `lastPaidAt` comes from the cycles.
- `reminderDays` comes from settings: repositories read it from the database, widgets from `reminderDaysProvider`.
- With the `autoTransferIncomeToBank` setting on, a payment that settles everything owed for an income category opens `transfer_income_dialog.dart`; `EntriesNotifier.transferToBank` empties the category and adds the amount to the chosen bank account in one transaction.

### State management (`lib/providers/`)

- `entriesNotifierProvider` and `wealthNotifierProvider` (`StateNotifier<AsyncValue<List<...>>>`) are the source of truth for the lists and the only place mutations should go through. Every mutation ends with `_refresh()` / `reload()`, which reloads the list and invalidates the derived providers (summaries, history and `zakatPaymentsProvider`). A new mutation must do the same.
- Summaries are `ZakatSummary` objects (`lib/data/models/zakat_summary.dart`); `combinedSummaryProvider` returns a `CombinedSummary` with `income`, `wealth` and `combined`.
- Settings are a `FutureProvider`; after writing through `SettingsRepository`, screens call `ref.invalidate(settingsProvider)`. `main.dart` watches it to set the app locale, so the whole `MaterialApp` rebuilds on a settings change.
- `chart_data_providers.dart` feeds the statistics tab. `BalanceCalculatorService` loads `income_history` and `wealth_history` once and reconstructs month-end net worth in memory; the providers watch both notifiers to refresh.

### UI

`HomeScreen` is the shell: a `PageView` with three tabs (Income, Wealth, Statistics) and a `NavigationBar`. It owns the app bar (CSV export, settings) and the FAB, which change by tab index. Adding income is a bottom sheet (`AddMonthlyIncomeDialog`); adding a wealth asset is a pushed screen.

### Localization

- Source strings: `lib/l10n/app_en.arb` (template) and `lib/l10n/app_ar.arb`. Config in `l10n.yaml`.
- The generated `app_localizations*.dart` files are committed in `lib/l10n/`. Add every key to both `.arb` files, then run `flutter gen-l10n` (also runs on build).
- Use `AppLocalizations.of(context)!` for user-facing text. For month names, statuses and types use the helpers in `lib/l10n/l10n_extensions.dart` (`monthName`, `statusLabel`, `entryTypeLabel`, `wealthTypeLabel`), not the English `label` fields in `enums.dart`; those remain for CSV export. `add_edit_wealth_screen.dart` and the history note written by `markAsPaidWithTransfer` still contain English-only text.
- Language is chosen in settings (`language_code`), not taken from the device.

## Things that exist but are not wired up

- `flutter_local_notifications` is a dependency with no usage in `lib/`.
- `useHijriCalendar` is persisted and toggleable but changes nothing.
- Nisab helpers in `ZakatCalculator` are not called; zakat is always 2.5% of the balance.
- Currencies (EUR default, USD, GBP, SAR) are never converted; totals sum raw amounts across currencies.

## Platform notes

- Android needs core library desugaring, already configured in `android/app/build.gradle.kts` (`isCoreLibraryDesugaringEnabled = true`, `desugar_jdk_libs:2.0.4`).
- `doc/` holds planning notes. `doc/ROADMAP.md` is the current plan (Phases 0 and 1 are done; next is Phase 2, reminders).
