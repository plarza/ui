#!/bin/bash
# Sheets from the shots: one per direction (light above dark), and all four together in light and in dark.
set -euo pipefail
S=~/aza/rebuild/.scratch/ui; O=~/aza/rebuild/design/directions; T=$S/sheet; F=$(cd "$(dirname "$0")" && pwd)/Fonts/Onest.ttf
mkdir -p "$O" "$T"
H=1311; GAP=64
fit() { # fit in out radius: to height H, corners rounded, a hairline round it
  magick "$1" -resize x$H "$T/a.png"; read -r w h < <(identify -format '%w %h\n' "$T/a.png")
  magick "$T/a.png" \( -size ${w}x$h xc:none -fill white -draw "roundrectangle 0,0,$((w-1)),$((h-1)),$3,$3" \) -alpha set -compose DstIn -composite \
    \( -size ${w}x$h xc:none -fill none -stroke '#80808066' -strokewidth 2 -draw "roundrectangle 1,1,$((w-2)),$((h-2)),$3,$3" \) -compose Over -composite +repage "$2"
}
row() { # row direction look out
  local l=()
  for s in chat mail coach stream; do fit "$S/shots/$1-$s-$2.png" "$T/$1-$s-$2.png" 92; l+=("$T/$1-$s-$2.png"); done
  if [ -f "$S/shots/$1-mac-$2.png" ]; then fit "$S/shots/$1-mac-$2.png" "$T/$1-mac-$2.png" 30; l+=("$T/$1-mac-$2.png"); fi
  local bg='#E9E9EC'; [ "$2" = dark ] && bg='#2A2A2E'
  magick "${l[@]}" -background none -gravity center -bordercolor none -border $((GAP/2))x$((GAP/2)) +append +repage -background "$bg" -alpha remove -alpha off -bordercolor "$bg" -border $((GAP/2)) "$3"
}
label() { magick -background "$2" -fill "$3" -font "$F" -pointsize 60 label:" $1" -gravity west -bordercolor "$2" -border 40x20 +repage "$T/label.png"; }
for d in ${1:-plane ledger folio stage}; do
  row "$d" light "$T/$d-light.png"; row "$d" dark "$T/$d-dark.png"
  magick "$T/$d-light.png" "$T/$d-dark.png" -append +repage "$O/$d.png"
done
[ -n "${1:-}" ] && exit
for look in light dark; do
  bg='#E9E9EC'; fg='#1D1D1F'; [ $look = dark ] && { bg='#2A2A2E'; fg='#F2F2F7'; }
  l=(); for d in plane ledger folio stage; do label "$(tr a-z A-Z <<<"${d:0:1}")${d:1}" $bg $fg; cp "$T/label.png" "$T/label-$d.png"; l+=("$T/label-$d.png" "$T/$d-$look.png"); done
  magick "${l[@]}" -background "$bg" -gravity west -append +repage -resize 50% -depth 8 "$O/all-$look.png"
done
ls -la "$O"
