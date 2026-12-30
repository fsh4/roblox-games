#!/bin/bash
# ship.sh "message" ["trailer lines"]: stage this game, look for keys, commit, push the current branch
cd "$(dirname "$0")/../.." || exit 1
[ -n "$1" ] || { echo "message needed"; exit 1; }
git add . || exit 1
if [ -s "$RBX_KEY_FILE" ] && git grep --cached -q -F "$(head -c 12 "$RBX_KEY_FILE")"; then echo "LEAK: key file"; exit 2; fi
if git diff --cached -U0 | grep -E '^\+' | grep -vE 'sha(256|512)' | grep -qE '[A-Za-z0-9+/]{300,}|_\|WARNING:-DO-NOT-SHARE'; then echo "LEAK? long secret-like text, look at the diff"; exit 2; fi
git commit -q -m "$1${2:+

$2}" || exit 3
git push -q -u origin HEAD && git log --oneline -1
