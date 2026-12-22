#!/bin/bash
cd "$(dirname "$0")/../.."
for a in "first 0.25" "first 0.55" "first 0.85" "long 0.35" "long 0.7"; do timeout 100 lune run tools/sim/balance.luau $a > /tmp/bal_"${a// /_}".txt 2>&1 & done; wait
cat /tmp/bal_first_*; for f in /tmp/bal_long_*; do cat $f; done
