#!/bin/bash
# The Mac sketch, behind everything and never able to take the keyboard.
. ~/aza/ui/Gallery/scripts/quiet/quiet.sh
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/better/pictures; cd "$(dirname "$0")"; xcodegen -q
~/aza/rebuild/build.sh xcodebuild -project Better.xcodeproj -scheme BetterMac -derivedDataPath $S/dd-better -destination 'platform=macOS,arch=arm64' -quiet build 2>&1 | grep error: | sort -u | cut -c1-250 | tee /dev/stderr | grep -q . && exit 1
A=$S/dd-better/Build/Products/Debug/BetterMac.app; quiet "$A"
for l in light dark; do open -g -n --env DYLD_INSERT_LIBRARIES="$QUIET" --env ART=$S "$A" --args -look $l; for _ in $(seq 16); do pid=$(pgrep -n -f "$A/Contents/MacOS/BetterMac") && break; sleep 0.0625; done; quiet_check "$pid"; sleep 3
  w=$(swift -e "import CoreGraphics
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int) == $pid && (w[kCGWindowLayer as String] as? Int) == 0 { if let b = w[kCGWindowBounds as String] as? [String: Any], let h = b[\"Height\"] as? Double, h > 200 { print(w[kCGWindowNumber as String]!); break } }")
  [ -n "$w" ] && screencapture -x -o -l$w $O/stream-mac-$l.png || echo "no window"; kill $pid; sleep 0.5; done
