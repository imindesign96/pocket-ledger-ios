# PocketLedger

[![CI](https://github.com/imindesign96/pocket-ledger-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/imindesign96/pocket-ledger-ios/actions/workflows/ci.yml)

![PocketLedger dashboard running on iOS Simulator](docs/images/pocket-ledger-dashboard.png)

PocketLedger is a production-shaped iOS portfolio project for learning offline-first data, receipt OCR, secure sync, StoreKit, widgets, Live Activities, App Intents, testing, and release automation.

The commit history is intentionally incremental. Each checkpoint should build, have a focused reason to exist, and be explainable in an interview.

## What is implemented

- Presentation–Domain–Data boundaries
- Testable expense repository abstraction
- Integer minor-unit money representation
- SwiftUI dashboard and sync-state presentation
- Unit tests for totals and repository replacement behavior
- SwiftData persistence with an offline mutation queue
- Manual expense entry that updates local state immediately
- In-memory SwiftData integration tests
- VisionKit document camera with a Simulator fallback receipt
- Vision OCR in Japanese, English, and Vietnamese
- Receipt parsing with confidence-aware human review
- Authenticated sync API with cursor pagination and idempotent mutation batches
- Optimistic concurrency with explicit conflict records
- Keychain-backed credentials and LocalAuthentication app lock
- StoreKit 2 entitlement verification, purchase, restore, and transaction observation
- App Group summary widget and ActivityKit shopping budget
- App Intent quick entry routed through the same offline repository
- Swift Charts category breakdown
- Unit, SwiftData integration, backend contract, and three critical E2E flows
- GitHub Actions, Bitrise, and fastlane TestFlight automation

## Architecture

The app follows Presentation–Domain–Data boundaries and treats SwiftData as the immediate offline source of truth. A coalescing mutation queue synchronizes with a versioned backend contract. See [Architecture](docs/architecture.md) and the ADRs in [docs/adr](docs/adr).

## Generate and run

```bash
brew install xcodegen
xcodegen generate
open PocketLedger.xcworkspace
```

Select the `PocketLedger` scheme and an iPhone simulator.

Start the backend before testing synchronization:

```bash
npm --prefix backend start
```

The Simulator uses `http://127.0.0.1:8090`, `demo-access-token`, and `demo-refresh-token`. The receipt scanner offers a deterministic sample because VisionKit's document camera requires a physical device.

## Verify

```bash
npm --prefix backend test
./scripts/run_ios_tests.sh
```

The E2E suite covers manual expense entry, receipt review before saving, and shopping-session state used by Live Activities.

## Honest limitations

The backend is an in-memory contract simulator, not a financial service. StoreKit and TestFlight require developer-owned App Store Connect configuration. Conflict records are preserved but the side-by-side resolution screen, background retry, full localization, and production token rotation remain explicit next steps.

Read the Vietnamese engineering write-up in [docs/technical-article-vi.md](docs/technical-article-vi.md).
