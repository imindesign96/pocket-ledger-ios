#!/usr/bin/env bash

set -euo pipefail

xcodegen generate
simulator_id="$(./scripts/select_simulator.sh)"
mkdir -p build
rm -rf build/TestResults.xcresult

xcodebuild \
  -project PocketLedger.xcodeproj \
  -scheme PocketLedger \
  -destination "platform=iOS Simulator,id=${simulator_id}" \
  -resultBundlePath build/TestResults.xcresult \
  -parallel-testing-enabled NO \
  test \
  CODE_SIGNING_ALLOWED=NO
