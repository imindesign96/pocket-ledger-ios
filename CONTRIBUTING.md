# Contributing

Keep changes focused, buildable, and covered at the lowest useful test layer. Explain architectural tradeoffs in an ADR when a decision changes dependency direction, persistence, synchronization, security, or a public contract.

Before opening a pull request:

```bash
npm --prefix backend test
./scripts/run_ios_tests.sh
```

Never commit credentials, real receipts, personal financial data, signing files, or App Store Connect keys.
