#!/bin/bash
# Stream's parts at 300%, today's left, better right.
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"
for l in light dark; do export ROW=+append; ./crop.sh $C/stream-1-small-player-$l.png $T/stream-today-home-$l.png:0,672,402,124 stream-home-$l:0,672,402,124
./crop.sh $C/stream-2-playing-row-$l.png $T/stream-today-album-$l.png:0,365,402,140 stream-album-$l:0,385,402,140
./crop.sh $C/stream-3-buttons-player-$l.png $T/stream-today-player-$l.png:0,590,402,284 stream-player-$l:0,590,402,284
./crop.sh $C/stream-4-buttons-lyrics-$l.png $T/stream-today-lyrics-$l.png:0,590,402,284 stream-lyrics-$l:0,590,402,284
./crop.sh $C/stream-5-buttons-queue-$l.png $T/stream-today-queue-$l.png:0,590,402,284 stream-queue-$l:0,590,402,284
ROW=-append ./crop.sh $C/stream-6-swipe-$l.png stream-swipe-$l:0,90,402,480; done
for l in light dark; do magick $D/pictures/stream-mac-$l.png -crop 2480x176+0+1528 +repage $C/stream-7-mac-bar-$l.png 2>/dev/null; done
