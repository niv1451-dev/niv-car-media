#!/usr/bin/env bash
# Takes real screenshots of the app on an iOS simulator, records the screen while
# it does, and zips the simulator build of the app. Changes nothing in the app.
# Requires macOS with Xcode and XcodeGen (brew install xcodegen).
#
#   scripts/ci-screenshots.sh                         # newest iPhone simulator
#   SIMULATOR_NAME="iPhone 17" SIMULATOR_OS=27.2 scripts/ci-screenshots.sh
#
# The tour itself is AppUITests/ScreenshotTour.swift. Output, in build/screenshots:
#   png/            one PNG per screen
#   video/          the screen recording (H.264 MP4, plays on Windows)
#   app/            NivCarMedia-simulator.zip, the simulator build of the app
#   info.txt        device, iOS, Xcode, app version and the git commit
set -euo pipefail
cd "$(dirname "$0")/.."

OS_WANTED="${SIMULATOR_OS:-}"
NAME_WANTED="${SIMULATOR_NAME:-}"
FAMILY="${SIMULATOR_FAMILY:-iPhone}"
case "$NAME_WANTED" in iPad*) FAMILY=iPad ;; esac

OUT="build/screenshots"
RESULT_BUNDLE="build/ScreenshotTour.xcresult"
DERIVED="build/DerivedData"
rm -rf "$OUT" "$RESULT_BUNDLE"
mkdir -p "$OUT/png" "$OUT/video" "$OUT/app"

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

# Hebrew for the whole simulator (home screen, system sheets), then restart it so
# every system process picks the language up. The tour also launches the app in
# Hebrew, so a failure here only leaves the system screens in English.
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
if xcrun simctl spawn "$UDID" defaults write "Apple Global Domain" AppleLanguages -array he \
  && xcrun simctl spawn "$UDID" defaults write "Apple Global Domain" AppleLocale -string he_IL; then
  xcrun simctl shutdown "$UDID"
  xcrun simctl boot "$UDID"
  xcrun simctl bootstatus "$UDID" -b
else
  echo "warning: could not set the simulator language; system screens may be in English"
fi

# Build first, so the recording does not include minutes of compiling.
xcodebuild \
  -project NivCarMedia.xcodeproj \
  -scheme NivCarMedia \
  -destination "id=$UDID" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  build-for-testing

VIDEO="$OUT/video/tour-${SIM_NAME// /}-iOS${SIM_OS}.mp4"
xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$VIDEO" &
REC_PID=$!
stop_recording() {
  if kill -0 "$REC_PID" 2>/dev/null; then
    kill -INT "$REC_PID"
    wait "$REC_PID" || true
  fi
}
trap stop_recording EXIT
sleep 3

# Parallel testing would clone the simulator, and the recording would show nothing.
TEST_RUNNER_NIV_SCREENSHOT_DIR="$PWD/$OUT/png" xcodebuild \
  -project NivCarMedia.xcodeproj \
  -scheme NivCarMedia \
  -destination "id=$UDID" \
  -derivedDataPath "$DERIVED" \
  -resultBundlePath "$RESULT_BUNDLE" \
  -only-testing:NivCarMediaUITests/ScreenshotTour \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO \
  test-without-building

sleep 2
stop_recording

APP_BUNDLE="$DERIVED/Build/Products/Debug-iphonesimulator/NivCarMedia.app"
ditto -c -k --keepParent "$APP_BUNDLE" "$OUT/app/NivCarMedia-simulator.zip"

{
  echo "device:      $SIM_NAME"
  echo "iOS:         $SIM_OS"
  echo "Xcode:       $(xcodebuild -version | tr '\n' ' ')"
  echo "app version: $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP_BUNDLE/Info.plist") ($(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$APP_BUNDLE/Info.plist"))"
  echo "commit:      ${GITHUB_SHA:-$(git rev-parse HEAD)}"
  echo "taken:       $(date -u '+%Y-%m-%d %H:%M UTC')"
} > "$OUT/info.txt"
cat "$OUT/info.txt"

COUNT=$(find "$OUT/png" -name '*.png' | wc -l | tr -d ' ')
echo "Screenshots: $COUNT"
ls -l "$OUT/png" "$OUT/video" "$OUT/app"
if [ "$COUNT" -lt 13 ]; then
  echo "error: expected 13 screenshots, found $COUNT" >&2
  exit 1
fi
