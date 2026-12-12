#!/usr/bin/env bash
# Builds the iOS app and runs all tests on an iOS simulator.
# Requires macOS with Xcode and XcodeGen (brew install xcodegen).
#
#   scripts/ci-ios-test.sh                      # newest iPhone simulator
#   SIMULATOR_FAMILY=iPad scripts/ci-ios-test.sh  # newest iPad simulator
#
# Optional, to pin the simulator (CI does this):
#   SIMULATOR_OS=27.2              only this iOS version ("27" means any 27.x)
#   SIMULATOR_NAME="iPhone 17"     only this exact device name
# The script fails if no available simulator matches, instead of silently
# running on another iOS version or device.
set -euo pipefail
cd "$(dirname "$0")/.."

FAMILY="${SIMULATOR_FAMILY:-iPhone}"
OS_WANTED="${SIMULATOR_OS:-}"
NAME_WANTED="${SIMULATOR_NAME:-}"
RESULT_BUNDLE="build/TestResults-${FAMILY}.xcresult"

xcodegen generate

SELECTED=$(xcrun simctl list devices available -j | FAMILY="$FAMILY" OS_WANTED="$OS_WANTED" NAME_WANTED="$NAME_WANTED" python3 -c '
import json, os, re, sys
family = os.environ["FAMILY"]
os_wanted = os.environ["OS_WANTED"]
name_wanted = os.environ["NAME_WANTED"]
want = tuple(int(p) for p in os_wanted.split(".")) if os_wanted else ()
devices = json.load(sys.stdin)["devices"]
def version(runtime):
    m = re.search(r"iOS-(\d+)-(\d+)", runtime)
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)
found = []
for runtime, entries in devices.items():
    if "iOS" not in runtime:
        continue
    v = version(runtime)
    if want and v[:len(want)] != want:
        continue
    for d in entries:
        if not d["name"].startswith(family):
            continue
        if name_wanted and d["name"] != name_wanted:
            continue
        found.append((v, d["name"], d["udid"]))
if not found:
    sys.exit("No available %s simulator (iOS %s, device %s)" % (family, os_wanted or "any", name_wanted or "any"))
found.sort(key=lambda p: p[0])
v, name, udid = found[-1]
print("%s\t%d.%d\t%s" % (udid, v[0], v[1], name))
')
IFS=$'\t' read -r UDID SIM_OS SIM_NAME <<< "$SELECTED"
echo "Using $SIM_NAME, iOS $SIM_OS ($UDID)"

# xcodebuild refuses to overwrite an existing result bundle from a previous run.
rm -rf "$RESULT_BUNDLE"

# A failed test runs once more before the job fails. Shared CI simulators sometimes
# fail outside the app (for example "Failed to terminate" between tests). Every
# retry stays visible in the log ("Test Case ... failed") and in the result bundle.
xcodebuild \
  -project NivCarMedia.xcodeproj \
  -scheme NivCarMedia \
  -destination "id=$UDID" \
  -derivedDataPath build/DerivedData \
  -resultBundlePath "$RESULT_BUNDLE" \
  -retry-tests-on-failure \
  -test-iterations 2 \
  CODE_SIGNING_ALLOWED=NO \
  test

# App Store Connect needs the privacy manifest inside the app bundle, not only in
# the source tree.
APP_BUNDLE="build/DerivedData/Build/Products/Debug-iphonesimulator/NivCarMedia.app"
if [ ! -f "$APP_BUNDLE/PrivacyInfo.xcprivacy" ]; then
  echo "error: PrivacyInfo.xcprivacy is missing from $APP_BUNDLE" >&2
  exit 1
fi
plutil -lint "$APP_BUNDLE/PrivacyInfo.xcprivacy"
echo "PrivacyInfo.xcprivacy is in the app bundle"

# Design 2 uses the bundled Frank Ruhl Libre font (SIL OFL 1.1). The font, its
# license and the UIAppFonts entry must all be in the built app.
for file in FrankRuhlLibre-Variable.ttf OFL.txt; do
  if [ ! -f "$APP_BUNDLE/$file" ]; then
    echo "error: $file is missing from $APP_BUNDLE" >&2
    exit 1
  fi
done
if ! plutil -extract UIAppFonts xml1 -o - "$APP_BUNDLE/Info.plist" | grep -q 'FrankRuhlLibre-Variable.ttf'; then
  echo "error: UIAppFonts is missing from the built Info.plist" >&2
  exit 1
fi
echo "Frank Ruhl Libre, its license and UIAppFonts are in the app bundle"
