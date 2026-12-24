#!/bin/bash
# Spotlight's pictures, drawn off screen by a copy with its own name, data folder and settings. spot.sh today|next
S=~/aza/rebuild/.scratch/ui; cd $S/$1/spotlight || exit; sed -i '' 's/network\.aza\.spotlight</network.aza.spotlight.design</' release/Info.plist
[ -n "$SKIP" ] || l=$(SPOTLIGHT_SIGN_IDENTITY=- ~/aza/rebuild/build.sh ./build.sh 2>&1) || { grep -E "error|build.sh:" <<<"$l" | sort -u | head; exit 1; }
for look in light dark; do o=$S/spot/$1-$look; mkdir -p $o; mkdir -p $S/spot/home/Library; CFFIXED_USER_HOME=$S/spot/home build/Spotlight.app/Contents/MacOS/Spotlight --bench --review $o --look $look >/dev/null 2>$o/err.txt; for f in $o/*.png; do n=spotlight$([ $1 = today ] && echo -today || echo next)-$(basename $f .png)-$look.png; cp $f $S/shots2/$n; done; ls $o | wc -l; done
