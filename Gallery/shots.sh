#!/bin/sh
# shots.sh <simulator id> [names]   every phone screen into ~/aza/rebuild/.scratch/ui/shots; names filter, e.g. plane-chat,stage
#                                   TEST=testMotion takes frames of the workout's Done instead
cd "$(dirname "$0")" && xcodegen -q; S=~/aza/rebuild/.scratch/ui; mkdir -p $S/shots
xcrun simctl bootstatus "$1" -b >/dev/null
xcrun simctl status_bar "$1" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
TEST_RUNNER_SHOTS=$S/shots TEST_RUNNER_ONLY=$2 exec ~/aza/rebuild/build.sh xcodebuild test -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $S/dd -destination "id=$1" -only-testing:Shots/Shots/${TEST:-testScreens} -quiet
