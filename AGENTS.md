# AGENTS.md — Architectural & Coding Standards

## 1. Project Overview
A local-first, offline-capable personal finance and investment management mobile application built with **Flutter** and **Drift (SQLite)**.

### Core Domain Invariants
1. **Strict Double-Entry Ledger:** Every money movement (inflow, outflow, account transfer, category reallocation, asset buy/sell, dividend) must be atomic and balanced.
2. **2D Money Tracking:** **Accounts** ("where cash lives") are strictly decoupled from **Categories** ("what cash is for" — infinite nested tree).
3. **Option A Asset Isolation:** Asset holdings and cost basis are scoped to the `(account_id, category_id, asset_id)` tuple.
4. **Offline-First & Local Security:** All UI reads hit local SQLite. Network calls are strictly background cache updaters for asset prices and FX rates.

---

## 2. Directory Structure & Layer Boundaries

Organize `lib/` using **Feature-First + Clean Architecture** layering:

    lib/
    ├── core/                        # Shared primitives, zero feature dependencies
    │   ├── database/                # Drift database definition, migrations, & DAOs
    │   ├── error/                   # Domain Failure types & Result<T> wrappers
    │   ├── network/                 # Connectivity listener & HTTP client abstractions
    │   ├── utils/                   # Precision money/decimal formatters & math helpers
    │   └── theme/                   # App design tokens, typography, & shared widgets
    ├── features/
    │   ├── ledger/                  # Double-entry transactions, deposits, transfers, splits
    │   ├── accounts/                # Wallets, bank accounts, broker cash accounts
    │   ├── categories/              # Infinite nested category tree & recursive rollups
    │   ├── investments/             # Assets, holdings (Option A), Buy/Sell/Dividend, P/L
    │   ├── market_sync/             # Pluggable PriceProvider & FxProvider background sync
    │   └── backup/                  # Encrypted SQLite export/import & CSV generation
    └── main.dart                    # Composition root & Dependency Injection setup

Inside **each feature folder**, enforce strict internal separation:

    features/<feature_name>/
    ├── domain/                      # PURE DART ONLY (Zero Flutter, Drift, or HTTP imports)
    │   ├── entities/                # Immutable business models
    │   ├── repositories/            # Abstract interfaces (contracts)
    │   └── usecases/                # Single-responsibility business actions & validations
    ├── data/                        # Implementation details
    │   ├── models/                  # DTOs / API response mappers
    │   ├── datasources/             # Drift DAO wrappers & external API clients
    │   └── repositories/            # Concrete repository implementations
    └── presentation/                # UI & State Management
        ├── providers/               # Riverpod Notifiers / Controllers (depends ONLY on domain)
        ├── screens/                 # Full-page routes
        └── widgets/                 # Feature-scoped reusable UI components

---

## 3. Dependency & Loose-Coupling Rules (NON-NEGOTIABLE)

1. **The Dependency Rule:**
   - `domain/` MUST NEVER import `package:flutter/...`, `package:drift/...`, `package:dio/...`, or anything from `data/` or `presentation/`.
   - `presentation/` MUST NEVER import `data/` or `core/database/` directly. UI controllers interact exclusively with `domain/usecases/` or `domain/repositories/`.
   - `data/` implements interfaces defined in `domain/repositories/`.
2. **Cross-Feature Communication:**
   - Features MUST NOT import another feature's `data/` or `presentation/` layers.
   - Cross-feature coordination (e.g., `investments` recording a cash deduction in `ledger`) must happen through `domain/repositories/` interfaces or coordinated in a `domain/usecases/` class.
3. **Pluggable External Providers (`market_sync`):**
   - Never hardcode Yahoo Finance, CoinGecko, or Frankfurter parsing inside UI or database logic.
   - Define `abstract interface class PriceProvider` and `abstract interface class FxProvider` in `features/market_sync/domain/repositories/`.
   - Register concrete providers (`YahooPriceProvider`, `CoinGeckoPriceProvider`, `ManualPriceProvider`) via dependency injection so providers can be swapped or mocked without touching business logic.
4. **State Management (`flutter_riverpod`):**
   - Use Riverpod providers for dependency injection and reactive state.
   - Expose Drift's reactive `Stream`s through repository interfaces so UI dashboards automatically recompute when a transaction commits.

---

## 4. Domain & Financial Data Rules

1. **Zero Floating-Point Math (`double` / `REAL` is BANNED for money & units):**
   - Store all currency amounts in SQLite as `INTEGER` in minor units (or scaled integers).
   - Store fractional asset quantities (crypto, mutual fund units) as `TEXT` in SQLite and compute using `package:decimal` in Dart.
   - Perform P/L, weighted-average cost basis, and FX conversions using `Decimal` arithmetic before rounding for display.
2. **Atomic Ledger Mutations:**
   - Every multi-row write (e.g., Deposit split across 3 categories, Account Transfer, Asset Buy/Sell updating both `ledger_entries` and `holdings`) MUST execute inside a single `db.transaction(() async { ... })` block. Partial writes are forbidden.
3. **Recursive Category Rollups:**
   - Keep recursive tree traversal (`WITH RECURSIVE`) encapsulated inside `CategoryDao` / `CategoryRepositoryImpl`. Never fetch the entire transaction table into Dart memory to compute folder totals.
4. **Offline-First Resilience:**
   - Network failures, rate limits (HTTP 429), or offline states in `market_sync` must fail silently in the background, preserve the last cached price in SQLite, and never block user input.

---

## 5. Testing & Code Quality Standards

- **Domain Unit Tests:** Every UseCase (especially Weighted Average Cost Basis on Buy/Sell, Realized vs. Unrealized P/L, and Split Deposit balancing) must have unit tests using mocked repositories.
- **Database Integration Tests:** Test Drift DAOs and recursive CTE queries using an in-memory SQLite database (`NativeDatabase.memory()`) to verify nested rollups and foreign-key constraints.
- **File Size & Focus:** Keep widgets modular (<200 lines). Extract form sections and ledger row tiles into dedicated widgets.
- **Error Handling:** Never swallow exceptions silently in ledger writes. Return typed `Result<Success, Failure>` objects from repositories so the presentation layer can display actionable feedback.