#!/bin/bash
# chk.sh script.py ...   Fast checks of all assets in the scripts, in parallel.
cd /home/user/v5/batch2; printf '%s\n' "$@" | xargs -P4 -I{} sh -c 'CHECK=1 timeout 170 python3 {} > /tmp/chk_{}.log 2>&1; grep -hE "^ZF|NOT DELIVERED|Error" /tmp/chk_{}.log; echo "$(grep -c "^OD " /tmp/chk_{}.log) checked {}"'
