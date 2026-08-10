# ADR 0002: Use an offline mutation queue

## Status

Accepted.

## Decision

Write the user's change to SwiftData first and coalesce one pending mutation per expense. Replay queued mutations when synchronization is requested or connectivity returns.

## Why

The UI must remain usable without network access. Coalescing avoids sending every intermediate keystroke and prevents two stale mutations for the same expense from conflicting with each other.

## Consequences

Deletion requires a tombstone mutation. Conflicts require explicit UI instead of silently overwriting either version. Background retry and network reachability are future production steps.
