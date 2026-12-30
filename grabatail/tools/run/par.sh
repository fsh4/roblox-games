#!/bin/bash
export SP=${SP:-/tmp/gatwork}; mkdir -p $SP/r $SP/v40
cd "$(dirname "$0")/../.."
T(){ n=$1; shift; f=$SP/r/$n"$(echo "$*"|tr ' ' _)".txt; timeout 115 lune run tools/sim/$n.luau "$@" > $f 2>&1; echo "$n $* -> $(tail -1 $f)"; }
export -f T
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'T {}'
