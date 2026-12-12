#!/usr/bin/env bash
# Builds the iOS app and runs all tests on the newest available simulator.
# Requires macOS with Xcode and XcodeGen (brew install xcodegen).
#
#   scripts/ci-ios-test.sh                      # newest iPhone simulator
#   SIMULATOR_FAMILY=iPad scripts/ci-ios-test.sh  # newest iPad simulator
set -euo pipefail
cd "$(dirname "$0")/.."

FAMILY="${SIMULATOR_FAMILY:-iPhone}"
RESULT_BUNDLE="build/TestResults-${FAMILY}.xcresult"

xcodegen generate

UDID=$(xcrun simctl list devices available -j | FAMILY="$FAMILY" python3 -c '
import json, os, re, sys
family = os.environ["FAMILY"]
devices = json.load(sys.stdin)["devices"]
def version(runtime):
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)
found = [(version(rt), d) for rt, ds in devices.items() if "iOS" in rt for d in ds if d["name"].startswith(family)]
if not found:
    sys.exit("No available " + family + " simulator")
found.sort(key=lambda p: p[0])
print(found[-1][1]["udid"])
')
echo "Using $FAMILY simulator $UDID"

# xcodebuild refuses to overwrite an existing result bundle from a previous run.
rm -rf "$RESULT_BUNDLE"

xcodebuild \
  -project NivCarMedia.xcodeproj \
  -scheme NivCarMedia \
  -destination "id=$UDID" \
  -resultBundlePath "$RESULT_BUNDLE" \
  CODE_SIGNING_ALLOWED=NO \
  test
