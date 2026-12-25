#!/bin/bash
# AzaUI's own pages: light, dark, then large text.
S=~/aza/rebuild/.scratch/ui; U=C3191040-601F-42A3-9607-C6BE255EC3B0; cd ~/aza/ui/Gallery; ./round2.sh build 2>&1 | grep error: | sort -u
~/aza/rebuild/boot-sim.sh "AzaUI Design" >/dev/null; xcrun simctl uninstall $U network.aza.ui.gallery; xcrun simctl install $U $S/dd/Build/Products/Debug-iphonesimulator/Gallery.app; xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
go() { TEST_RUNNER_NAME=next TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$1 TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $S/dd -destination "id=$U" -only-testing:Shots/More/testGallery 2>&1 | grep -E "^USE|error:|TEST .*(SUCC|FAIL)" | sort -u; }
go light; go dark; TEST_RUNNER_TEXT=UICTContentSizeCategoryAccessibilityL go light
