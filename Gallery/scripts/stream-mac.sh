#!/bin/bash
. ~/aza/ui/Gallery/scripts/quiet/quiet.sh
export LC_ALL=C; # Today's Mac Stream on the invented library, opened behind everything and captured by window number (the repo's own way).
S=~/aza/rebuild/.scratch/ui; A=$(realpath $S/today/dd/Build/Products/Debug/Stream.app); T=$(getconf DARWIN_USER_TEMP_DIR)links-done
id() { python3 -c "import json,sys,urllib.parse;print(urllib.parse.quote(json.load(open('$S/ids.json'))[sys.argv[1]],safe=''))" "$1"; }
quiet "$A"
for l in light dark; do
  [ -f "$T" ] && mv "$T" "$S/links-done.old"
  open -g -n --env DYLD_INSERT_LIBRARIES="$QUIET" --env SAMPLE_ACCOUNT=1 "$A" --args -musicFolder $S/Music -uiTesting YES -signInAnswered YES -appearance $l -url "network-aza-stream://play?id=$(id 'Night Ferry')&track=Low%20Tide" -url "network-aza-stream://seek?ms=108000" -url "network-aza-stream://open?id=$(id 'Night Ferry')"
  for _ in 1 2 3 4 5 6 7 8; do pid=$(pgrep -n -f "$A/Contents/MacOS/Stream") && break; sleep 0.0625; done; quiet_check "$pid"
  for _ in $(seq 128); do [ -f "$T" ] && break; sleep 0.25; done
  pid=$(pgrep -n -f "$A/Contents/MacOS/Stream")
  w=$(swift -e "import CoreGraphics
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int) == $pid && (w[kCGWindowLayer as String] as? Int) == 0 { if let b = w[kCGWindowBounds as String] as? [String: Any], let h = b[\"Height\"] as? Double, h > 200, (w[kCGWindowIsOnscreen as String] as? Bool) == true { print(w[kCGWindowNumber as String]!); break } }")
  screencapture -x -o -l$w $S/shots2/stream-today-mac-$l.png; kill $pid; sleep 1
done
