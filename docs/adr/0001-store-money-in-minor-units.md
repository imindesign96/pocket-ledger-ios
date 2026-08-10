# ADR 0001: Store money in integer minor units

## Status

Accepted.

## Decision

Persist and synchronize amounts as integer minor units (`amountMinor`). Formatting converts that value using the currency exponent at the UI boundary.

## Why

Binary floating-point is not appropriate for money. `Decimal` is useful for calculations, but an integer API contract is easier to compare, hash for idempotency, persist, and test. JPY currently uses an exponent of zero; currencies such as USD use two decimal places.

## Consequences

Currency metadata must be present, and conversion code must not assume every currency uses two decimals.
