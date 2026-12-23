#!/bin/bash
# bots play long runs in every world at the same time: tools/sim/long.sh [seconds]
cd "$(dirname "$0")/../.." || exit 1
T=${1:-180}
i=0
for job in "1 $T 0.6" "2 $T 0.6" "3 $T 0.7" "4 $T 0.6" "5 $T 0.7" "6 $T 0.6" "1 $T 0.3" "2 $T 0.8 phone"; do
  i=$((i+1)); lune run tools/sim/long.luau $job > build/long$i.txt 2>&1 &
done
wait
for n in $(seq 1 $i); do head -c 2400 build/long$n.txt; done
