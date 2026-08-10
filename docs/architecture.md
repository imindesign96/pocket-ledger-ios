# Architecture

PocketLedger uses Presentation–Domain–Data boundaries around an offline-first data flow.

```mermaid
flowchart LR
    UI[SwiftUI] --> VM[View models]
    VM --> UC[Use cases]
    UC --> RP[Repository protocols]
    RP --> SD[SwiftData repository]
    SD --> Q[Mutation queue]
    Q --> SE[Sync engine]
    SE --> API[Versioned API]
    OCR[Vision OCR] --> PARSER[Receipt parser]
    PARSER --> UI
    SD --> GROUP[App Group snapshot]
    GROUP --> WIDGET[Widget]
```

## Dependency rules

- Presentation owns navigation and display state, not JSON or persistence details.
- Domain models use integer minor units for money and know nothing about SwiftData.
- Data maps between domain models, SwiftData records, and API DTOs.
- Platform adapters isolate Vision, LocalAuthentication, Keychain, StoreKit, ActivityKit, WidgetKit, and App Intents.
- The backend remains the source of truth for synchronized versions; SwiftData remains the source of truth for immediate offline UI.

## Sync state machine

```text
local edit → pending → accepted → synced
                     ↘ stale version → conflict
network failure keeps pending unchanged
```

Each expense has a server version. A mutation carries the version it edited. The server accepts it only when that base version still matches. Idempotency protects a batch retried after an ambiguous timeout.
