#!/bin/bash
# two.sh App… : build the new one, then today's and the new one in both looks, then the new one at large text.
S=~/aza/rebuild/.scratch/ui; cd ~/aza/ui; for a in "$@"; do l=$(tr A-Z a-z <<<$a); [ $a = Aza ] && l=app; e=$(./Gallery/next.sh $l 2>&1 | grep -E "error:|build.sh:" | sort -u); [ -n "$e" ] && ! grep -q "exit code 0" <<<"$e" && { echo "$a: $e"; exit 1; }; done
(cd Gallery; ./round2.sh build 2>&1 | grep error: | sort -u)
for a in "$@"; do [ -n "$SKIP" ] || { echo "== $a today"; $S/more.sh $a today "light dark" | grep -v works; }; echo "== $a next"; $S/more.sh $a next "light dark"; echo "== $a large"; $S/more.sh $a next light large; done
