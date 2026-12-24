#!/bin/bash
# Round 6: every Coach and Stream screen, today above new, and all the cases the round 4 review asked for.
R=round6; ./sheet.sh $R coach "home set rest lift run" "home set rest lift run" "warm changed typing heavy set2 leave ending kinds tempo" "home set changed typing rest lift run runend" || exit 1
./sheet.sh $R stream "home album player lyrics queue" "home album player lyrics queue" "still reordered albumend library artist search playlist longtitle" "home album albumend player lyrics queue" || exit 1
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/$R; T=$S/sheet6; mkdir -p $T; F=/System/Library/Fonts/SFNS.ttf
row() { local out=$1 lab=$2 h=$3; shift 3; for f in "$@"; do [ -f "$S/shots2/$f.png" ] || { echo "MISSING $f"; exit 1; }; done
  local a=(); for f in "$@"; do a+=("$S/shots2/$f.png"); done; magick "${a[@]}" -resize x$h -bordercolor '#E9E9EC' -border 14 +append +repage $T/r.png
  magick \( -background '#E9E9EC' -fill '#1D1D1F' -font $F -pointsize 44 label:"$lab" -bordercolor '#E9E9EC' -border 20x16 +repage \) $T/r.png -background '#E9E9EC' -gravity west -append +repage $T/$out.png; }
out() { local o=$1; shift; local a=(); for i in "$@"; do a+=($T/$i.png); done; magick "${a[@]}" -background '#E9E9EC' -gravity west -append +repage -alpha remove -alpha off -resize 60% -depth 8 $O/$o.png && echo $O/$o.png; }
row a "Coach: per side, bodyweight, the end of a full workout, Activities" 1311 coachnext-{perside,bodyweight,finished,activities}-light coachnext-{perside,bodyweight,finished,activities}-dark
row b "Coach: after ending early, and pages scrolled to their end" 1311 coachnext-ended-light coachnext-homeend-light coachnext-runend-light coachnext-homeend-dark coachnext-runend-dark
row c "Largest standard text" 1311 coachnext-{home,set}-light-xxxl streamnext-{album,player}-light-xxxl
row d "Increase Contrast" 1311 coachnext-{home,set}-light-contrast streamnext-{album,player}-light-contrast coachnext-{home,set}-dark-contrast streamnext-{album,player}-dark-contrast
out coach-cases a b; out text-and-contrast c d
for l in light dark; do row 1 "Today" 1000 stream-today-mac-$l; row 2 "New: no panel, lyrics" 1000 streamnext-macplain-$l streamnext-maclyrics-$l; row 3 "New: queue, narrow" 1000 streamnext-macqueue-$l streamnext-macnarrow-$l; row 4 "New: enlarged with Command +" 1000 streamnext-maczoomed-$l; out stream-mac-$l 1 2 3 4; done
rm -f $O/single/*-pad-* $O/single/streamnext-more-*
