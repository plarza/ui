#!/bin/bash
. ~/aza/ui/Gallery/scripts/quiet/quiet.sh
S=~/aza/rebuild/.scratch/ui; cd $S; bash ./spot.sh next || exit 1; cd next/spotlight; quiet build/Spotlight.app
DYLD_INSERT_LIBRARIES="$QUIET" CFFIXED_USER_HOME=$S/spot/home build/Spotlight.app/Contents/MacOS/Spotlight --bench --drive $S/spot/drive >$S/spot/drive.txt 2>&1 & quiet_check $!; wait $! || echo "ended with $?"
grep -E "^(USE|NOTE|quiet)" $S/spot/drive.txt
