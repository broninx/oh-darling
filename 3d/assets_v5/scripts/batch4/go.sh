#!/bin/bash
# go.sh script [ids]: build with 4 processes, one line for each problem
s=$1; shift; cd /home/user/v5/batch4; rm -f /tmp/$s.*.log
if [ $# = 0 ]; then for n in 0 1 2 3; do python3 $s.py $n/4 > /tmp/$s.$n.log 2>&1 & done; wait
else printf '%s\n' "$@" | xargs -P4 -I{} sh -c "python3 $s.py {} > /tmp/$s.{}.log 2>&1"; fi
grep -hE "NOT DEL|Error" /tmp/$s.*.log | cut -c1-420; echo "delivered: $(grep -h '^OD' /tmp/$s.*.log | grep -c '"errors": \[\]')"
