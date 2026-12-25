#!/bin/bash
# AzaUI's own pages on the Mac: a window behind everything that can't take the keyboard, captured by its number.
. ~/aza/ui/Gallery/scripts/quiet/quiet.sh
S=~/aza/rebuild/.scratch/ui; cd ~/aza/ui/Gallery; xcodegen -q
~/aza/rebuild/build.sh xcodebuild -project Gallery.xcodeproj -scheme GalleryMac -derivedDataPath $S/dd-lib -destination 'platform=macOS,arch=arm64' -quiet build 2>&1 | grep error: | sort -u
A=$S/dd-lib/Build/Products/Debug/GalleryMac.app; quiet "$A"; ME='Mira Osei|mira.example|9557a8a81f0c44d2b7e19a3c5d6e7f80'
shoot() { local n=$1; shift; for l in light dark; do
  open -g -n --env DYLD_INSERT_LIBRARIES="$QUIET" "${E[@]}" "$A" --args -appearance $l "$@"
  for _ in $(seq 16); do pid=$(pgrep -n -f "$A/Contents/MacOS/GalleryMac") && break; sleep 0.0625; done; quiet_check "$pid"; sleep 2.5
  w=$(swift -e "import CoreGraphics
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int) == $pid && (w[kCGWindowLayer as String] as? Int) == 0 { if let b = w[kCGWindowBounds as String] as? [String: Any], let h = b[\"Height\"] as? Double, h > 200 { print(w[kCGWindowNumber as String]!); break } }")
  [ -n "$w" ] && screencapture -x -o -l$w $S/shots2/gallerymac-$n-$l.png || echo "no window $n $l"; kill $pid; sleep 0.5; done; }
E=(--env SAMPLE_ACCOUNT="$ME"); shoot form -signInAnswered YES; shoot parts -signInAnswered YES -screen parts
E=(--env X=1); shoot signedout -signInAnswered YES; shoot signin -signInAnswered NO
E=(--env SAMPLE_STATE=asking); shoot qr -signInAnswered NO; E=(--env SAMPLE_STATE=confirming); shoot confirm -signInAnswered NO
