#!/usr/bin/env bash

set -euo pipefail

xcodegen generate
simulator_id="$(./scripts/select_simulator.sh)"
mkdir -p build
rm -rf build/LogicTests.xcresult build/UITests.xcresult

# GitHub runners may select a simulator that has not finished booting yet.
# Waiting here prevents tests from racing against Simulator startup.
if ! xcrun simctl boot "${simulator_id}" 2>/dev/null; then
  echo "Simulator is already booted."
fi
xcrun simctl bootstatus "${simulator_id}" -b

# Run hosted unit and integration tests in their own XCTest session. These
# targets launch PocketLedger as a host application while executing tests.
xcodebuild \
  -project PocketLedger.xcodeproj \
  -scheme PocketLedger \
  -destination "platform=iOS Simulator,id=${simulator_id}" \
  -resultBundlePath build/LogicTests.xcresult \
  -parallel-testing-enabled NO \
  -only-testing:PocketLedgerTests \
  -only-testing:PocketLedgerIntegrationTests \
  test \
  CODE_SIGNING_ALLOWED=NO

# Ensure the host app from integration tests is gone before UI tests launch it.
# Keeping UI tests in a fresh xcodebuild session avoids a stale app process on CI.
if ! xcrun simctl terminate "${simulator_id}" com.imindesign96.PocketLedger 2>/dev/null; then
  echo "PocketLedger is already stopped."
fi

xcodebuild \
  -project PocketLedger.xcodeproj \
  -scheme PocketLedger \
  -destination "platform=iOS Simulator,id=${simulator_id}" \
  -resultBundlePath build/UITests.xcresult \
  -parallel-testing-enabled NO \
  -only-testing:PocketLedgerUITests \
  test \
  CODE_SIGNING_ALLOWED=NO
