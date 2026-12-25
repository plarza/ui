#!/bin/bash
# crop.sh <out> <picture:x,y,w,h in points…>: the same parts at 300%, side by side. A picture is a file in pictures/ or a path.
P=~/aza/rebuild/design/better/pictures; o=$1; shift; f=(); n=0; t=$(mktemp -d)
for a in "$@"; do i=${a%:*}; IFS=, read x y w h <<<"${a##*:}"; [ -f "$i" ] || i=$P/$i.png; magick "$i" -crop $((w*3))x$((h*3))+$((x*3))+$((y*3)) +repage -bordercolor '#888' -border 3 $t/$n.png; f+=($t/$n.png); n=$((n+1)); done
magick "${f[@]}" -background '#888' ${ROW:--append} $o; rm -rf $t
