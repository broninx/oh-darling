#!/bin/bash
# bash run_all.sh script1.py script2.py ...   3 scripts at the same time. Shows only results.
export OD_OUT=${OD_OUT:-/mnt/project-files/assets_v5}
printf '%s\n' "$@" | xargs -P3 -I{} sh -c 'python3 {} > /tmp/$(basename {}).log 2>&1; grep -hE "NOT DELIVERED|Error|error:" /tmp/$(basename {}).log | cut -c1-600; echo "$(grep -c "^OD " /tmp/$(basename {}).log) built: {}"'
