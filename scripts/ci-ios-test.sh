#!/usr/bin/env bash
# Builds the iOS app and runs all tests on the newest available iPhone simulator.
# Requires macOS with Xcode and XcodeGen (brew install xcodegen).
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate

UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, re, sys
devices = json.load(sys.stdin)["devices"]
def version(runtime):
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)
phones = [(version(rt), d) for rt, ds in devices.items() if "iOS" in rt for d in ds if d["name"].startswith("iPhone")]
if not phones:
    sys.exit("No available iPhone simulator")
phones.sort(key=lambda p: p[0])
print(phones[-1][1]["udid"])
')
echo "Using simulator $UDID"

xcodebuild \
  -project NivCarMedia.xcodeproj \
  -scheme NivCarMedia \
  -destination "id=$UDID" \
  -resultBundlePath build/TestResults.xcresult \
  CODE_SIGNING_ALLOWED=NO \
  test
