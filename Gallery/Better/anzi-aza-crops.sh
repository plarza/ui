#!/bin/bash
# Anzi's and aza's running copies at 300%, today's left, better right. anzi-aza-crops.sh anzi|aza
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"; export ROW=+append
for l in light dark; do c() { ./crop.sh $C/$a-$1-$l.png $T/$a-today-$2-$l.png:$3 $T/${a}next-$2-$l.png:$3; }; a=$1
if [ $a = anzi ]; then c 1-lesson next 0,60,402,814; c 2-wrong wrong 0,60,402,814; c 3-story story 0,60,402,640; c 4-words words 0,60,402,814; c 5-review review 0,60,402,814; c 6-cards cards 0,60,402,640; S="learn reply wrong next choice stories story words review cards profile"
else d=$l; b() { ./crop.sh $C/aza-$1-$l.png $T/aza-today-$2-dark.png:$3 $T/azanext-$2-$l.png:$3; }; b 1-home home 0,60,402,460; b 2-scan home 0,720,402,154; b 3-approve approve 0,60,402,814; b 4-pairing pairing 0,60,402,814; b 5-app app 0,60,402,640; b 6-device device 0,60,402,560; b 7-profile profile 0,60,402,400; S="home app approve device pairing profile"; fi
for s in $S; do cp $T/${a}next-$s-$l.png $D/pictures/$a-$s-$l.png; done; done
for s in $S; do cp $T/${1}next-$s-light-large.png $D/checks/$1-$s-large-light.png 2>/dev/null; done
