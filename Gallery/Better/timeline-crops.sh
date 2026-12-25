#!/bin/bash
# Timeline's parts at 300%, today's left, better right.
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"; export ROW=+append
for l in light dark; do ./crop.sh $C/timeline-1-day-$l.png $T/timeline-today-today-$l.png:0,370,402,504 timeline-day-$l:0,370,402,504
./crop.sh $C/timeline-2-calendar-$l.png $T/timeline-today-calendar-$l.png:0,370,402,504 timeline-calendar-$l:0,370,402,504
./crop.sh $C/timeline-3-week-$l.png $T/timeline-today-week-$l.png:0,370,402,504 timeline-week-$l:0,370,402,504
./crop.sh $C/timeline-4-replay-$l.png $T/timeline-today-replay-$l.png:0,540,402,334 timeline-replay-$l:0,540,402,334; done
