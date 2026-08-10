# TestFlight setup

The repository contains a `fastlane ios beta` lane and a Bitrise `testflight` workflow. A real upload intentionally requires credentials owned by the developer.

Required setup:

1. Create the app and widget identifiers in Apple Developer.
2. Enable App Groups and Live Activities capabilities.
3. Create the PocketLedger app record in App Store Connect.
4. Provide `APPLE_ID`, `APPLE_TEAM_ID`, App Store Connect API credentials, and signing assets through CI secrets.
5. Configure the StoreKit product `com.imindesign96.PocketLedger.premium.monthly`.
6. Run `bundle exec fastlane ios beta`.

Do not commit API keys, provisioning profiles, certificates, or session cookies.
