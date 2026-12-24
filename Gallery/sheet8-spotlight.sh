#!/bin/bash
# Spotlight's sheets for round 8, what changed, today above new. Pictures come from spotlight.sh.
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/round8; T=$S/sheet8; mkdir -p $T $O/single; F=/System/Library/Fonts/SFNS.ttf; cd $S
for l in light dark; do [ $l = light ] && { bg='#E9E9EC'; fg='#1D1D1F'; } || { bg='#2A2A2E'; fg='#F2F2F7'; }; all=(); i=0
  for set in "define app settings" "clipboard half emoji"; do for v in -today next; do f=(); for n in $set; do f+=(shots2/spotlight$v-$n-$l.png); done; i=$((i+1))
    magick "${f[@]}" -resize 900x -bordercolor "$bg" -border 10 +append +repage $T/r.png
    magick \( -background "$bg" -fill "$fg" -font $F -pointsize 36 label:"$([ $v = next ] && echo New || echo Today)" -bordercolor "$bg" -border 16x10 +repage \) $T/r.png -background "$bg" -gravity west -append +repage $T/$l$i.png; all+=($T/$l$i.png); done; done
  magick "${all[@]}" -background "$bg" -gravity west -append +repage -alpha remove -alpha off -depth 8 $O/spotlight-$l.png && echo $O/spotlight-$l.png; done
for n in define app settings clipboard half emoji; do cp shots2/spotlightnext-$n-{light,dark}.png $O/single/; done
