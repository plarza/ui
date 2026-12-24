#!/bin/bash
# round7/text-and-contrast.png: every app's first screen. Pictures come from testLook.
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/round7; T=$S/sheet7; F=/System/Library/Fonts/SFNS.ttf; i=0; all=()
for r in "light-xxxl:Largest standard text: Read, Chat, aza, Anzi, Browser, Mail, Timeline" "light-contrast:Increase Contrast, light" "dark-contrast:Increase Contrast, dark"; do f=(); for n in read chat aza anzi browser mail timeline; do f+=($S/shots2/${n}next-first-${r%%:*}.png); done; i=$((i+1))
  magick "${f[@]}" -resize x1100 -bordercolor '#E9E9EC' -border 12 +append +repage $T/r.png; magick \( -background '#E9E9EC' -fill '#1D1D1F' -font $F -pointsize 40 label:"${r#*:}" -bordercolor '#E9E9EC' -border 16x12 +repage \) $T/r.png -background '#E9E9EC' -gravity west -append +repage $T/l$i.png; all+=($T/l$i.png); done
magick "${all[@]}" -background '#E9E9EC' -gravity west -append +repage -alpha remove -alpha off -depth 8 $O/text-and-contrast.png && echo $O/text-and-contrast.png; cp $S/shots2/*next-first-*.png $O/single/
