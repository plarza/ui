#!/bin/bash
# Browser's running copy at 300%, today's left, better right.
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"; export ROW=+append
for l in light dark; do c() { ./crop.sh $C/browser-$1-$l.png $T/browser-today-$2-$l.png:$3 $T/browsernext-${5:-$2}-$l.png:${4:-$3}; }
c 1-bar page 0,740,402,134; c 2-grid grid 0,50,402,600; c 3-grid-bar grid 0,760,402,114 0,760,402,114 closed; c 4-address address 0,260,402,330 0,260,402,330 actions; c 5-typing typing 0,260,402,330 0,260,402,330 switch; c 6-history history 0,50,402,420
for s in page actions switch grid closed newtab start history typing address menu scrolled settings; do cp $T/browsernext-$s-$l.png $D/pictures/browser-$s-$l.png; done; done
for s in page actions grid history; do cp $T/browsernext-$s-light-large.png $D/checks/browser-$s-large-light.png; done
