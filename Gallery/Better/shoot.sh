#!/bin/bash
# shoot.sh <screen…>: build, then each sketch in light and dark, into design/better/pictures.
S=~/aza/rebuild/.scratch/ui; U=C3191040-601F-42A3-9607-C6BE255EC3B0; O=~/aza/rebuild/design/better/pictures; mkdir -p $O; cd "$(dirname "$0")"
# One shoot at a time: two would photograph each other's screens.
[ -n "$LOCKED" ] || LOCKED=1 exec lockf -k -t 1800 $S/.shoot.lock bash ./shoot.sh "$@"
xcodegen -q
~/aza/rebuild/build.sh xcodebuild -project Better.xcodeproj -scheme Better -derivedDataPath $S/dd-better -destination 'generic/platform=iOS Simulator' ARCHS=arm64 -quiet build 2>&1 | grep error: | sort -u | cut -c1-300 | tee /dev/stderr | grep -q . && exit 1
~/aza/rebuild/boot-sim.sh "AzaUI Design" >/dev/null; xcrun simctl install $U $S/dd-better/Build/Products/Debug-iphonesimulator/Better.app || exit 1
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
for l in ${LOOKS:-light dark}; do xcrun simctl ui $U appearance $l; for s in "$@"; do xcrun simctl terminate $U network.aza.ui.better 2>/dev/null; SIMCTL_CHILD_ART=$S xcrun simctl launch $U network.aza.ui.better -screen $s $ARGS >/dev/null; sleep ${WAIT:-3}; xcrun simctl io $U screenshot $O/$s${SUFFIX}-$l.png >/dev/null 2>&1; done; done
true # left booted
