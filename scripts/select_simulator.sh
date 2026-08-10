#!/usr/bin/env bash

set -euo pipefail

xcrun simctl list devices available -j | ruby -rjson -e '
  devices = JSON.parse(STDIN.read).fetch("devices").values.flatten
  iphone = devices.find { |device| device["isAvailable"] && device["name"].start_with?("iPhone") }
  abort("No available iPhone simulator found") unless iphone
  puts iphone.fetch("udid")
'
