#!/bin/bash
# Today's screen, then the new one, for each screen: sheets3.sh <app> <new prefix> "<screens>"   ->  design/round3/<app>-{light,dark}.png
set -euo pipefail
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/round3; T=$S/sheet3; F="SF-Pro-Display-Semibold"; mkdir -p "$O" "$T"; H=1311
F=/System/Library/Fonts/SFNS.ttf
fit() { magick "$1" -resize x$H "$T/a.png" 2>/dev/null; read -r w h < <(identify -format '%w %h\n' "$T/a.png" 2>/dev/null); magick "$T/a.png" \( -size ${w}x$h xc:none -fill white -draw "roundrectangle 0,0,$((w-1)),$((h-1)),$3,$3" \) -alpha set -compose DstIn -composite \( -size ${w}x$h xc:none -fill none -stroke '#80808066' -strokewidth 2 -draw "roundrectangle 1,1,$((w-2)),$((h-2)),$3,$3" \) -compose Over -composite +repage "$2"; }
for look in ${LOOKS:-light dark}; do
  bg='#E9E9EC' fg='#1D1D1F'; [ $look = dark ] && { bg='#2A2A2E'; fg='#F2F2F7'; }
  l=()
  for s in $3; do
    r=92; [ "$s" = mac ] && r=30
    for v in "$1-today" "$2"; do
      fit "$S/shots2/$v-$s-$look.png" "$T/p.png" $r
      name=New; [ "$v" = "$1-today" ] && name=Today
      magick -background "$bg" -fill "$fg" -font "$F" -pointsize 44 label:"$name" -bordercolor "$bg" -border 20x16 +repage "$T/l.png"
      magick "$T/l.png" "$T/p.png" -background "$bg" -gravity west -append +repage -bordercolor "$bg" -border 14x14 "$T/$v-$s-$look.png"; l+=("$T/$v-$s-$look.png")
    done
    magick -size 40x10 xc:"$bg" "$T/gap.png"; l+=("$T/gap.png")
  done
  out="$O/$1${4:+-$4}-$look.png"; magick "${l[@]}" -background "$bg" +append +repage -alpha remove -alpha off -bordercolor "$bg" -border 24x24 -resize 60% -depth 8 "$out"; echo "$out"
done
