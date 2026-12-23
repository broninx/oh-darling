#!/bin/bash
# go.sh id ...   One process for each asset, 4 at a time.
cd /home/user/v5/batch2
for i in "$@"; do f=$(grep -lE "(Asset|SKIP)\(\"$i\"" s*.py | head -1); echo "$i $f"; done | xargs -P4 -L1 sh -c 'ONLY=$0 timeout 170 python3 $1 > /tmp/b2_$0.log 2>&1; grep -hE "NOT DELIVERED|Error" /tmp/b2_$0.log | cut -c1-400; grep -q "^OD " /tmp/b2_$0.log || echo "NO BUILD $0"'
