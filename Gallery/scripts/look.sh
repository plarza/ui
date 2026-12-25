#!/bin/bash
# Every app's first screen at the largest standard text size, then with Increase Contrast in both looks.
S=~/aza/rebuild/.scratch/ui; U=C3191040-601F-42A3-9607-C6BE255EC3B0; cd ~/aza/ui/Gallery; ./round2.sh build 2>&1 | grep error: | sort -u
~/aza/rebuild/boot-sim.sh "AzaUI Design" >/dev/null; for a in timeline:Timeline mail:Mail read:Read anzi:Anzi browser:Browser app:Aza; do xcrun simctl install $U $S/next/dd-${a%%:*}/Build/Products/Debug-iphonesimulator/${a##*:}.app; done
xcrun simctl uninstall $U network.aza.id; xcrun simctl install $U $S/next/dd-app/Build/Products/Debug-iphonesimulator/Aza.app; rm -f $S/node.db*
$S/bin/aza-node --url http://127.0.0.1:18101 --listen 127.0.0.1:18101 --db $S/node.db >$S/node.log 2>&1 & n=$!
pkill -x mail-showcase; (cd $S/next/mail/tests && exec $S/bin/mail-showcase --ignored --nocapture >$S/mailserver.log 2>&1) & sleep 8
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
go() { TEST_RUNNER_NAME=next TEST_RUNNER_SHOTS=$S/shots2 TEST_RUNNER_LIST=$1 TEST_RUNNER_LIBRARY=$S xcodebuild test-without-building -project Gallery.xcodeproj -scheme Gallery -derivedDataPath $S/dd -destination "id=$U" -only-testing:Shots/More/testLook 2>&1 | grep -E "error:|TEST .*(SUCC|FAIL)" | sort -u; }
TEST_RUNNER_TEXT=UICTContentSizeCategoryXXXL TEST_RUNNER_SUFFIX=-xxxl go light
xcrun simctl ui $U increase_contrast enabled; for l in light dark; do TEST_RUNNER_SUFFIX=-contrast go $l; done; xcrun simctl ui $U increase_contrast disabled
kill $n; pkill -x mail-showcase; true
