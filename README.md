# PocketLedger

PocketLedger is a production-shaped iOS portfolio project for learning offline-first data, receipt OCR, secure sync, StoreKit, widgets, Live Activities, App Intents, testing, and release automation.

The commit history is intentionally incremental. Each checkpoint should build, have a focused reason to exist, and be explainable in an interview.

## Current checkpoint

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

## Generate and run

```bash
brew install xcodegen
xcodegen generate
open PocketLedger.xcworkspace
```

Select the `PocketLedger` scheme and an iPhone simulator.
