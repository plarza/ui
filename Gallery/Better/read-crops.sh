#!/bin/bash
# Read's running copy at 300%, today's left, better right.
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"; export ROW=+append
for l in light dark; do c() { ./crop.sh $C/read-$1-$l.png $T/read-today-$2-$l.png:$3 $T/readnext-$2-$l.png:${4:-$3}; }
c 1-library-top continue 0,50,402,420; c 2-library-foot library 0,640,402,234; c 3-controls-top controls 0,40,402,300; c 4-controls-foot controls 0,600,402,274; c 5-contents contents 0,380,402,494; c 6-search search 0,40,402,420
./crop.sh $C/read-7-word-$l.png $T/readnext-word-$l.png:0,220,402,300 $T/readnext-pace-$l.png:0,640,402,234
for s in library continue page controls contents bookmarks search word pace appearance profile; do cp $T/readnext-$s-$l.png $D/pictures/read-$s-$l.png; done; done
for s in library continue controls contents page; do cp $T/readnext-$s-light-large.png $D/checks/read-$s-large-light.png; done
for l in light dark; do ./crop.sh $C/read-0-page-$l.png $T/read-today-page-$l.png:0,40,402,834 $T/readnext-page-$l.png:0,40,402,834; done
