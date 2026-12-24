#!/bin/bash
# The Mac window in each direction, captured by its window number: opened behind everything, never activated.
S=~/aza/rebuild/.scratch/ui; A=$S/dd/Build/Products/Debug/GalleryMac.app/Contents/MacOS/GalleryMac; mkdir -p $S/shots
for d in ${1:-plane ledger folio stage}; do for l in light dark; do
  "$A" -direction $d -look $l > $S/mac.out 2>&1 & p=$!
  for _ in $(seq 64); do n=$(awk '/^window/{print $2}' $S/mac.out); [ -n "$n" ] && break; sleep 0.125; done
  sleep 1; screencapture -x -o -l "$n" $S/shots/$d-mac-$l.png; kill $p
done; done
