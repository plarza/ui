#!/bin/bash
# Is the guard as good while measuring? prove.sh [another guard's dylib]. About 14 s. Nothing it starts can be active.
source "$(dirname "$0")/quiet.sh"; d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
clang -fobjc-arc -arch arm64 -framework AppKit -o "$d/prove" "$Q/prove.m" || exit 1
"$d/prove" seen; DYLD_INSERT_LIBRARIES=$QUIET "$d/prove" seen || { echo "the guard lets a window be seen"; exit 1; }; [ "$1" = seen ] && exit
run() { ( if [ -n "$3" ]; then export QUIET_MEASURE=1; fi; [ -n "$2" ] && export DYLD_INSERT_LIBRARIES=$2; "$d/prove" ${4:-9} >"$d/$1" 2>/dev/null; c=$?; echo "$1: $(cat "$d/$1"), exit $c" ) & }
# "none" is the same program without a guard: what any app wakes for by itself.
run always "$QUIET" "" 10; run measuring "$QUIET" 1 10; run none "" "" 10; [ -n "$1" ] && run other "$1" "" 13; wait
