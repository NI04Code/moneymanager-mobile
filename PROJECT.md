# MoneyManager Mobile — Project Overview & Architecture

`moneymanager_mobile` is a local-first, offline-capable personal finance and investment management mobile application built with **Flutter**, **Riverpod**, and **Drift (SQLite + optional SQLCipher encryption)**.

---

## 1. Core Philosophy & Domain Model

### 2D Money Tracking ("Where Money Is" vs. "What Money Is For")
Traditional finance apps mix accounts and budgets together. This project strictly separates them:

1. **Accounts (`accounts` table):** Physical or digital cash containers (e.g., Bank BCA, GoPay, Stockbit RDN, Moomoo Cash, Cash Wallet), each locked to its native ISO currency (`IDR`, `USD`, `SGD`, etc.) once financial entries exist.
2. **Categories (`categories` table):** An infinite nested purpose tree modeled as an adjacency list (`parent_id`).
   - Root categories (`parent_id IS NULL`) define `category_type`: `'expense'`, `'savings'`, or `'investment'`.
   - Child categories inherit their ancestor's `category_type` (enforced by SQLite triggers and `CategoryRepositoryImpl`) and support unlimited nesting (e.g., `Investments > US Portfolio > Moomoo > Tech ETFs`).
   - Selecting any folder aggregates cash, invested cost basis, current market value, unrealized P/L, realized P/L, and dividends across the entire descendant subtree using SQLite `WITH RECURSIVE` CTEs.

### Strict Double-Entry Money Movement Ledger
Every financial event writes one `transactions` header and balanced `ledger_entries` legs linking **both** `account_id` and `category_id` inside a single atomic SQLite transaction (`db.transaction`):

1. **Deposit (Inflow):** External cash enters one Account and splits across one or more Categories (supporting saved Payday Split templates allocated in integer basis points via Hamilton's largest-remainder method).
2. **Withdrawal (Outflow):** Cash leaves the ecosystem from one or more `(account_id, category_id)` buckets.
3. **Account Transfer:** Moves cash from `from_account_id` to `to_account_id` while keeping `category_id` unchanged (zero-sum for same-currency transfers; explicit amounts + optional fee for cross-currency transfers).
4. **Category Reallocation:** Moves cash between two categories inside the same `account_id` (strictly zero-sum; account total stays unchanged).
5. **Asset Buy:** Debits cash + fee from `(account_id, category_id)` and adds units + cost basis 1:1 to `(account_id, category_id, asset_id)`.
6. **Asset Sell:** Debits held units using weighted-average cost basis (zero rounding residue on full exit), locks in `realized_pl_minor`, and credits net proceeds back to `(account_id, category_id)`.
7. **Dividend / Yield:** Credits net yield to `(account_id, category_id)` and increments `total_dividends_minor` without inflating asset cost basis.
8. **Balance Adjustment (Reconciliation):** Computes `actual - current` for `(account_id, category_id)` and posts a single compensating `adjustment` entry.

### Option A Asset Isolation & Exact Decimal Math
- **Option A Isolation:** Holdings in `asset_lots_or_positions` have `UNIQUE(account_id, category_id, asset_id)`, keeping identical tickers (e.g., `BBCA.JK` in Stockbit vs. BCA Sekuritas) separate at the holding level while parent categories aggregate both.
- **Zero Floating-Point Math (`double` / `REAL` Banned):**
  - Monetary totals (`amount_minor`, `total_cost_basis_minor`, `realized_pl_minor`, `fee_minor`) are stored as SQLite `INTEGER` minor units mapped by `CurrencySpec`.
  - Fractional asset quantities (`units_held`, `units`), prices (`last_price`, `unit_price`), and FX multipliers (`rate`, `fx_rate_to_base`) are stored as `TEXT` via `DecimalTextConverter` and calculated using `package:decimal` and `package:rational` in `DecimalMath`.

---

## 2. Offline-First Market & FX Sync Engine

- **Local Cache First:** Dashboards and category rollups always read directly from SQLite (`assets.last_price` and `fx_rates`). The app works 100% offline.
- **Pluggable Providers (`features/market_sync/`):**
  - `HybridStockPriceProvider`: Chains official stock endpoints (`FinnhubPriceProvider`, `TwelveDataPriceProvider`, `EodhdPriceProvider`) with `YahooPriceProvider` fallback according to the asset's configured `market` (`idx`, `us`, `global`, etc.).
  - `CoinGeckoPriceProvider`: Batches cryptocurrency quotes via `/api/v3/simple/price`.
  - `FrankfurterFxProvider`: Fetches FX conversion rates via `api.frankfurter.app/latest`.
  - `ManualPriceProvider`: Skipped during auto-sync for mutual funds, deposito, gold, and manual overrides; updated atomically via **Batch Price / NAV Update** or asset editing.
- **Resilience:** `PriceSyncService` listens to `ConnectivityMonitor` (`connectivity_plus`), refreshes only stale (>15 min) non-manual entries when online, and uses `RateLimitBackoffExecutor` (exponential backoff + jitter + HTTP 429 cooldown) so network errors never clear cached prices or block user input.

---

## 3. Security, Encryption & Backups

- **On-Device SQLCipher Database Encryption:** `openPersistentConnection()` in `lib/core/database/database_connection.dart` obtains a per-device 256-bit key from `LocalDatabaseKeyService` (`flutter_secure_storage` in Android Keystore / iOS Keychain), transparently migrates legacy plaintext SQLite files once, and applies `PRAGMA key` (`cipher_compatibility = 4`).
- **Biometric / Device Passcode App Lock:** `AppLockGate` (`local_auth`) locks access on launch and background resume when enabled in Settings.
- **Google Drive Zero-Knowledge Cloud Backup:** `CloudBackupCoordinator` encrypts snapshots locally using a 24-character AES-256 recovery key (`SecureCloudBackupKeyStore`) before uploading `movest_latest_backup.db` to Google Drive's private `appDataFolder`, with Daily/Weekly/Wi-Fi-only auto-sync and a restore-or-start-fresh prompt on cleared/new devices.
- **Local Backup & Exports:** `BackupDao` exports and verifies AES-256 encrypted `.db` snapshots, `.csv`, and `.json` files via system file pickers.

---

## 4. Architecture & Directory Map

The codebase enforces **Feature-First Clean Architecture** (see `AGENTS.md` for non-negotiable layer rules):

```text
lib/
├── core/
│   ├── config/          # EnvConfig (.env & --dart-define runtime resolution)
│   ├── database/        # Drift AppDatabase, tables, migrations, key service, DAOs
│   ├── di/              # Pure-domain Riverpod provider contracts
│   ├── error/           # Sealed Failure types & Result<S, F>
│   ├── network/         # ConnectivityMonitor & RateLimitBackoffExecutor
│   ├── security/        # Biometric / device passcode AppLockService
│   ├── theme/           # Material 3 light/dark tokens & shared widgets (AppLockGate)
│   └── utils/           # CurrencySpec, DecimalMath, FxRateTable, MoneyFormatter, IdGenerator
├── features/
│   ├── accounts/        # Cash containers, subtypes (bank/e-wallet/credit card/etc.), & balances
│   ├── analytics/       # Segregated daily & investment analytics
│   ├── auto_capture/    # Android NotificationListener, 1-tap Paste/Share parser, & mapping rules
│   ├── backup/          # Encrypted .db/.csv/.json exports & Google Drive cloud backup
│   ├── categories/      # Infinite category tree & WITH RECURSIVE rollups
│   ├── investments/     # Asset registry, Option A holdings, trade history
│   ├── ledger/          # Double-entry transactions, split templates, dashboard, lazy HomeShell
│   ├── market_sync/     # PriceProvider, FxProvider, PriceSyncService, batch NAV editor
│   ├── recurring/       # Recurring workflows, trusted clock, notifications & WorkManager runner
│   └── settings/        # Preferences, App Lock, Market API keys, and backup controls
└── main.dart            # Composition root wiring concrete data implementations into Riverpod
```

- `domain/` contains pure Dart only (zero `flutter`, `drift`, `dio`, `data/`, or `presentation/` imports).
- `presentation/` interacts exclusively with `domain/` interfaces via `lib/core/di/domain_providers.dart`.
- `data/` implements domain contracts using Drift DAOs and HTTP clients.
