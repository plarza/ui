#!/bin/bash
S=~/aza/rebuild/.scratch/ui; cd $S; ./spot.sh next; cd next/spotlight; CFFIXED_USER_HOME=$S/spot/home timeout 120 build/Spotlight.app/Contents/MacOS/Spotlight --bench --drive $S/spot/drive 2>&1 | grep -E "^(USE|NOTE)"
