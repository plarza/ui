#!/bin/bash
# Round 2 sheets: today's app first, then the designs, the same screens under each other. sheets2.sh <app> <out name> "<designs>" "<screens>" ["mac"]
set -euo pipefail
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/round2; T=$S/sheet2; F=$(cd "$(dirname "$0")" && pwd)/Fonts/Onest.ttf; mkdir -p "$O" "$T"
app=$1; H=1311
fit() { magick "$1" -resize x$H "$T/a.png" 2>/dev/null; read -r w h < <(identify -format '%w %h\n' "$T/a.png"); magick "$T/a.png" \( -size ${w}x$h xc:none -fill white -draw "roundrectangle 0,0,$((w-1)),$((h-1)),$3,$3" \) -alpha set -compose DstIn -composite \( -size ${w}x$h xc:none -fill none -stroke '#80808066' -strokewidth 2 -draw "roundrectangle 1,1,$((w-2)),$((h-2)),$3,$3" \) -compose Over -composite +repage "$2"; }
name() { case $1 in today) echo Today;; *) echo "$(tr a-z A-Z <<<"${1:0:1}")${1:1}";; esac; }
file() { [ "$1" = today ] && echo "$S/shots2/$app-today-$2-$3.png" || echo "$S/shots2/$1-$2-$3.png"; }
row() { # design look out
  local l=() bg='#E9E9EC' fg='#1D1D1F'; [ "$2" = dark ] && { bg='#2A2A2E'; fg='#F2F2F7'; }
  for s in $screens; do local f; f=$(file "$1" "$s" "$2"); if [ -f "$f" ]; then fit "$f" "$T/$1-$s-$2.png" 92; else magick -size 603x$H xc:none "$T/$1-$s-$2.png"; fi; l+=("$T/$1-$s-$2.png"); done
  if [ -n "$mac" ]; then f=$(file "$1" mac "$2"); [ -f "$f" ] && { fit "$f" "$T/$1-mac-$2.png" 30; l+=("$T/$1-mac-$2.png"); }; fi
  magick "${l[@]}" -background none -bordercolor none -border 28x20 +append +repage -background "$bg" -alpha remove -alpha off "$T/r.png"
  magick -background "$bg" -fill "$fg" -font "$F" -pointsize 64 label:"$(name "$1")" -bordercolor "$bg" -border 40x26 +repage "$T/l.png"
  magick "$T/l.png" "$T/r.png" -background "$bg" -gravity west -append +repage "$3"
}
out=$2; screens=$4; mac=${5:-}
for look in light dark; do
  a=(); for d in today $3; do row "$d" $look "$T/$out-$d-$look.png"; a+=("$T/$out-$d-$look.png"); done
  bg='#E9E9EC'; [ $look = dark ] && bg='#2A2A2E'
  magick "${a[@]}" -background "$bg" -gravity west -append +repage -resize 50% -depth 8 "$O/$out-$look.png"
done
# One sheet per design: today above it, light and dark, at full size.
for d in $3; do magick \( "$T/$out-today-light.png" "$T/$out-$d-light.png" -background '#E9E9EC' -gravity west -append \) \( "$T/$out-today-dark.png" "$T/$out-$d-dark.png" -background '#2A2A2E' -gravity west -append \) -append +repage -depth 8 "$O/$out-$d.png"; done
ls -la "$O"
