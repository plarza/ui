#!/bin/bash
# Round 8, one app at a time and only what changed: sheet8.sh <app> "<today>" "<new>" "<more>" "<large>"
O=~/aza/rebuild/design/round8; S=~/aza/rebuild/.scratch/ui/shots2; keep=$(mktemp -d); mkdir -p $O/single; mv $O/single/* $keep/ 2>/dev/null
./sheet.sh round8 "$@" || { mv $keep/* $O/single/; exit 1; }
rm -f $O/single/*; mv $keep/* $O/single/ 2>/dev/null; rmdir $keep
for l in light dark; do for s in $3 $4; do cp $S/${1}next-$s-$l.png $O/single/; done; done; for s in $5; do cp $S/${1}next-$s-light-large.png $O/single/; done
