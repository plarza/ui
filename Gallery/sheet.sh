#!/bin/bash
# sheet.sh <out folder in design/> <app> "<today screens>" "<new screens>" "<more screens>" "<large screens>"  : <app>-{light,dark}.png, -more-, -large-text
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/$1; a=$2; T=$S/sheet5; mkdir -p $O/single $T; F=/System/Library/Fonts/SFNS.ttf
bg() { [ $1 = dark ] && echo '#2A2A2E' || echo '#E9E9EC'; }
row() { local l=$2 out=$3 lab=$1; shift 3; for f in "$@"; do [ -f "$f" ] || { echo "MISSING $f"; exit 1; }; done
  magick "$@" -resize x1311 -bordercolor "$(bg $l)" -border 14 +append +repage $T/r.png
  magick \( -background "$(bg $l)" -fill "$([ $l = dark ] && echo '#F2F2F7' || echo '#1D1D1F')" -font $F -pointsize 44 label:"$lab" -bordercolor "$(bg $l)" -border 20x16 +repage \) $T/r.png -background "$(bg $l)" -gravity west -append +repage $out; }
sheet() { local out=$1 l=$2; shift 2; magick "$@" -background "$(bg $l)" -gravity west -append +repage -alpha remove -alpha off -resize 60% -depth 8 $out && echo $out; }
p() { local n=$1 l=$2 e=$3; shift 3; for s in "$@"; do echo $S/shots2/$n-$s-$l$e.png; done; }
for l in light dark; do row Today $l $T/1.png $(p $a-today $l "" $3); row New $l $T/2.png $(p ${a}next $l "" $4); sheet $O/$a-$l.png $l $T/1.png $T/2.png
  [ -n "$5" ] && { row "New: more" $l $T/3.png $(p ${a}next $l "" $5); sheet $O/$a-more-$l.png $l $T/3.png; }; done
[ -n "$6" ] && { row "Large accessibility text" light $T/1.png $(p ${a}next light -large $6); sheet $O/$a-large-text.png light $T/1.png; }
cp $S/shots2/${a}next-*.png $O/single/
