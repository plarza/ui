#!/bin/bash
# Round 4: single pictures and sheets in design/round4/. Today above, new below; then the cases today's app has no picture of.
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/round4; T=$S/sheet4; mkdir -p $O/single $T; F=/System/Library/Fonts/SFNS.ttf
row() { # label look out files...
  local bg='#E9E9EC' fg='#1D1D1F'; [ $2 = dark ] && { bg='#2A2A2E'; fg='#F2F2F7'; }
  local label=$1 out=$3; shift 3; magick "$@" -resize x1311 -bordercolor "$bg" -border 14 +append +repage $T/r.png
  magick \( -background "$bg" -fill "$fg" -font $F -pointsize 44 label:"$label" -bordercolor "$bg" -border 20x16 +repage \) $T/r.png -background "$bg" -gravity west -append +repage $out; }
p() { echo $S/shots2/$1-$2-$3.png; }
sheet() { magick "$@" -background "$([[ $OUT = *dark* ]] && echo '#2A2A2E' || echo '#E9E9EC')" -gravity west -append +repage -alpha remove -alpha off -resize 60% -depth 8 $OUT; echo $OUT; }
for l in light dark; do
  row Today $l $T/1.png $(for s in home set rest lift run; do p coach-today $s $l; done)
  row New $l $T/2.png $(for s in home set rest lift run; do p coachnext $s $l; done)
  row "New: warm-up, 112.5 kg, typing, next set, leaving" $l $T/3.png $(for s in warm heavy typing set2 leave; do p coachnext $s $l; done)
  row "New: another day, and pages scrolled to their end" $l $T/4.png $(for s in day homeend runend; do p coachnext $s $l; done)
  OUT=$O/coach-$l.png; sheet $T/{1,2}.png; OUT=$O/coach-more-$l.png; sheet $T/{3,4}.png
  row Today $l $T/1.png $(for s in home album player lyrics queue; do p stream-today $s $l; done)
  row New $l $T/2.png $(for s in home album player lyrics queue; do p streamnext $s $l; done)
  row "New: album scrolled to its end, More, a song moved" $l $T/3.png $(for s in albumend more reordered; do p streamnext $s $l; done)
  OUT=$O/stream-$l.png; sheet $T/{1,2}.png; OUT=$O/stream-more-$l.png; sheet $T/3.png
  row Today $l $T/1.png $(p stream-today mac $l); row "New: lyrics" $l $T/2.png $(p streamnext maclyrics $l); row "New: queue" $l $T/3.png $(p streamnext macqueue $l)
  OUT=$O/stream-mac-$l.png; sheet $T/{1,2,3}.png
done 2> >(grep -v iCCP >&2)
row "Large accessibility text" light $T/1.png $(for s in home set typing rest lift; do echo $S/shots2/coachnext-$s-light-large.png; done); OUT=$O/coach-large-text.png; sheet $T/1.png
row "Large accessibility text" light $T/1.png $(for s in home album player lyrics queue; do echo $S/shots2/streamnext-$s-light-large.png; done); OUT=$O/stream-large-text.png; sheet $T/1.png
cp $S/shots2/{coachnext,streamnext}-*.png $O/single/; rm -f $O/single/*-pad-* $O/single/*-changed-* $O/single/streamnext-mac-*
