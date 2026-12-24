#!/bin/bash
# round2.sh build | shots <simulator> <design.screen,…> | today <simulator> <testStream|testCoach> | mac <design …>
# Building goes through build.sh; taking pictures only drives a built app, so it doesn't hold a lane.
cd "$(dirname "$0")"; S=~/aza/rebuild/.scratch/ui; mkdir -p $S/shots2; D=$S/dd
run() { xcrun simctl bootstatus "$1" -b >/dev/null; xcrun simctl status_bar "$1" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$3 TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $D -destination "id=$1" -only-testing:Shots/$2 -quiet 2>&1 | grep -E "error|failed" | head; }
case $1 in
build) xcodegen -q; exec ~/aza/rebuild/build.sh sh -c "xcodebuild -project Gallery.xcodeproj -scheme GalleryMac -derivedDataPath $D -destination 'platform=macOS,arch=arm64' -quiet build && xcodebuild -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $D -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -quiet build-for-testing";;
shots) run "$2" Shots/testRound2 "$3";;
today) xcrun simctl bootstatus "$2" -b >/dev/null; for a in $S/today/dd/Build/Products/Debug-iphonesimulator/Stream.app ~/aza/rebuild/bench/.work/out/coach/demo/Coach.app; do xcrun simctl install "$2" "$a"; done; if [ "$3" = testCoach ]; then for l in light dark; do xcrun simctl ui "$2" appearance $l; run "$2" Today/testCoach $l; done; else run "$2" "Today/$3"; fi;;
next) # the improved apps: next <simulator> <testStream|testCoach> [looks]
  xcrun simctl bootstatus "$2" -b >/dev/null; N=$S/next
  if [ "$3" = testStream ]; then xcrun simctl install "$2" $N/dd/Build/Products/Debug-iphonesimulator/Stream.app; else xcrun simctl install "$2" $N/dd-coach/Build/Products/Debug-iphonesimulator/Coach.app; fi
  for l in ${4:-light dark}; do xcrun simctl status_bar "$2" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
    TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$l TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $D -destination "id=$2" -only-testing:Shots/Next/$3 2>&1 | grep -E "^USE|error:|TEST .*(SUCC|FAIL)" | sort -u; done;;
mac) shift; A=$D/Build/Products/Debug/GalleryMac.app/Contents/MacOS/GalleryMac
  for d in "$@"; do for l in light dark; do "$A" -design $d -look $l > $S/mac.out 2>&1 & p=$!; for _ in $(seq 64); do n=$(awk '/^window/{print $2}' $S/mac.out); [ -n "$n" ] && break; sleep 0.125; done; sleep 1; screencapture -x -o -l "$n" $S/shots2/$d-mac-$l.png; kill $p; done; done;;
esac
